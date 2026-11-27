/**
 * Qorb / Shafy: Firestore rules tests
 *
 * Setup (once), from the project root:
 *   mkdir tests && cp firestore.rules.test.js tests/ && cd tests
 *   npm init -y
 *   npm i -D mocha firebase @firebase/rules-unit-testing
 *
 * Run (from the project root, where firebase.json lives):
 *   firebase emulators:exec --only firestore "cd tests && npx mocha firestore.rules.test.js --timeout 20000"
 *
 * The file expects ../firestore.rules and the Firestore emulator on 127.0.0.1:8080
 * (the port already in your firebase.json).
 */
const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  doc, getDoc, setDoc, updateDoc, deleteDoc, collection, query, where,
  getDocs, writeBatch, Timestamp, deleteField, arrayUnion, documentId,
} = require('firebase/firestore');

let env;
const DAY = 86400000;
const future = () => Timestamp.fromMillis(Date.now() + 30 * DAY);
const past = () => Timestamp.fromMillis(Date.now() - 2 * DAY);

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'qorb-rules-test',
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});
after(async () => env.cleanup());

const seed = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));
const as = (uid, claims = {}) =>
  env.authenticatedContext(uid, { email: `${uid}@t.com`, ...claims }).firestore();
const anon = () => env.unauthenticatedContext().firestore();

// ───────────────────────────── fixtures ─────────────────────────────
const base = {
  isDeleted: false, isApproved: false, isActive: true,
  subscriptionActive: false, applicationStatus: 'pending',
};
const patient = (n, extra = {}) =>
  ({ ...base, name: n, email: `${n}@t.com`, role: 'patient', profileCompleted: true, ...extra });
const doctor = (n, extra = {}) => ({
  ...base, name: n, email: `${n}@t.com`, role: 'doctor', profileCompleted: true,
  isApproved: true, subscriptionActive: true, applicationStatus: 'approved',
  subscriptionEndDate: future(), ...extra,
});
const PERMS = { viewAppointments: true, manageAppointments: false, manageWaitingList: true };

const apt = (extra = {}) => ({
  doctorId: 'd1', doctorName: 'd1', patientId: 'p1', patientName: 'p1',
  patientPhone: '0100', date: '2026-12-01', time: '10:00', status: 'pending',
  isForSelf: true, notes: '', createdAt: Timestamp.now(), ...extra,
});
const SLOT = '2026-12-01_10-00';

beforeEach(async () => {
  await env.clearFirestore();
  await seed(async (db) => {
    await setDoc(doc(db, 'users', 'p1'), patient('p1'));
    await setDoc(doc(db, 'users', 'p2'), patient('p2'));
    await setDoc(doc(db, 'users', 'd1'), doctor('d1'));
    await setDoc(doc(db, 'users', 'd2'), doctor('d2', {          // subscription ended
      subscriptionActive: false, applicationStatus: 'expired', subscriptionEndDate: past(),
    }));
    await setDoc(doc(db, 'users', 'd3'), doctor('d3'));          // another active doctor
    await setDoc(doc(db, 'users', 'n1'), { ...base, name: 'n1', email: 'n1@t.com', role: '', profileCompleted: false });
    await setDoc(doc(db, 'users', 'a1'), { ...base, name: 'a1', email: 'a1@t.com', role: '', profileCompleted: false });
    await setDoc(doc(db, 'users', 'o1'), { ...base, name: 'o1', email: 'o1@t.com', role: 'organization_admin', organizationId: 'org1' });
    await setDoc(doc(db, 'users', 'o2'), { ...base, name: 'o2', email: 'o2@t.com', role: 'organization_admin', organizationId: 'org2' });
    await setDoc(doc(db, 'organizations', 'org1'), {
      name: 'Org1', adminUid: 'o1', isApproved: true, isActive: true, isDeleted: false,
      subscriptionActive: true, subscriptionEndDate: future(), applicationStatus: 'approved',
    });
    await setDoc(doc(db, 'organizations', 'org2'), {
      name: 'Org2', adminUid: 'o2', isApproved: true, isActive: true, isDeleted: false,
      subscriptionActive: true, subscriptionEndDate: future(), applicationStatus: 'approved',
    });
  });
});

// ═════════════════════════════ admin & config ═════════════════════════════
describe('admin & system config', () => {
  it('anonymous users get nothing', async () => {
    await assertFails(getDoc(doc(anon(), 'system_config', 'payments')));
    await assertFails(getDoc(doc(anon(), 'users', 'd1')));
  });
  it('any signed-in user can read system_config, nobody but admin can write it', async () => {
    await seed((db) => setDoc(doc(db, 'system_config', 'payments'), { accountNumber: '0100' }));
    await assertSucceeds(getDoc(doc(as('p1'), 'system_config', 'payments')));
    await assertFails(setDoc(doc(as('p1'), 'system_config', 'payments'), { accountNumber: 'x' }));
    await assertFails(setDoc(doc(as('d1'), 'system_config', 'payments'), { accountNumber: 'x' }));
    await assertSucceeds(setDoc(doc(as('boss', { admin: true }), 'system_config', 'payments'), { accountNumber: 'y' }));
  });
  it('subscriptions and auditLogs are admin-only', async () => {
    await seed((db) => setDoc(doc(db, 'subscriptions', 's1'), { targetId: 'd1' }));
    await assertFails(getDoc(doc(as('d1'), 'subscriptions', 's1')));
    await assertFails(setDoc(doc(as('d1'), 'auditLogs', 'x'), { a: 1 }));
    await assertSucceeds(getDoc(doc(as('boss', { admin: true }), 'subscriptions', 's1')));
    await assertSucceeds(setDoc(doc(as('boss', { admin: true }), 'auditLogs', 'x'), { a: 1 }));
  });
  it('admin can approve a doctor and activate a subscription (dashboard flow)', async () => {
    const adm = as('boss', { admin: true });
    await assertSucceeds(updateDoc(doc(adm, 'users', 'n1'), {
      isApproved: true, subscriptionActive: true, subscriptionEndDate: future(), applicationStatus: 'approved',
    }));
  });
  it('a user can not fake the admin claim through a profile field', async () => {
    await assertFails(setDoc(doc(as('p1'), 'users', 'p1'), { admin: true, role: 'admin' }, { merge: true }));
    await assertFails(setDoc(doc(as('p1'), 'system_config', 'x'), { a: 1 }));
  });
});

// ═══════════════════════════════ users ════════════════════════════════════
describe('users: registration, role, privilege escalation', () => {
  const profile = (extra = {}) => ({
    name: 'New', email: 'newbie@t.com', role: '', profileCompleted: false,
    createdAt: Timestamp.now(), isDeleted: false, isApproved: false,
    isActive: true, subscriptionActive: false, applicationStatus: 'pending', ...extra,
  });

  it('registration creates a clean profile', async () => {
    await assertSucceeds(setDoc(doc(as('newbie'), 'users', 'newbie'), profile(), { merge: true }));
  });
  it('registration can not pre-approve / pre-activate / pick a role / add extra keys', async () => {
    const db = as('newbie');
    await assertFails(setDoc(doc(db, 'users', 'newbie'), profile({ isApproved: true })));
    await assertFails(setDoc(doc(db, 'users', 'newbie'), profile({ subscriptionActive: true })));
    await assertFails(setDoc(doc(db, 'users', 'newbie'), profile({ role: 'doctor' })));
    await assertFails(setDoc(doc(db, 'users', 'newbie'), profile({ organizationId: 'org1' })));
    await assertFails(setDoc(doc(db, 'users', 'newbie'), profile({ email: 'someone-else@t.com' })));
  });
  it('can not create a profile for another uid', async () => {
    await assertFails(setDoc(doc(as('newbie'), 'users', 'victim'), profile()));
  });

  it('a new user picks a role once', async () => {
    await assertSucceeds(setDoc(doc(as('n1'), 'users', 'n1'), { role: 'doctor' }, { merge: true }));
    await assertFails(setDoc(doc(as('n1'), 'users', 'n1'), { role: 'patient' }, { merge: true }));
  });
  it('role can only be patient / doctor / organization_admin', async () => {
    await assertFails(setDoc(doc(as('n1'), 'users', 'n1'), { role: 'admin' }, { merge: true }));
    await assertFails(setDoc(doc(as('n1'), 'users', 'n1'), { role: 'super_admin' }, { merge: true }));
    await assertFails(setDoc(doc(as('n1'), 'users', 'n1'), { role: 'assistant' }, { merge: true }));
  });

  it('a user can not approve himself or touch subscription / org / rating fields', async () => {
    const db = as('n1');
    await setDoc(doc(db, 'users', 'n1'), { role: 'doctor' }, { merge: true });
    for (const patch of [
      { isApproved: true }, { isVerified: true }, { subscriptionActive: true },
      { subscriptionEndDate: future() }, { applicationStatus: 'approved' },
      { isActive: false }, { organizationId: 'org1' }, { rating: 5 },
      { ratingCount: 100 }, { permissions: { manageAppointments: true } },
      { linkedDoctorId: 'd1' }, { email: 'other@t.com' },
    ]) {
      await assertFails(updateDoc(doc(db, 'users', 'n1'), patch));
    }
  });
  it('a user can edit his own ordinary profile fields', async () => {
    await assertSucceeds(updateDoc(doc(as('d1'), 'users', 'd1'), {
      name: 'Dr New', phone: '0100', clinicAddress: 'Cairo', consultationPrice: 200,
      summary: 'hi', fcmToken: 'tok', listedInDoctorSearch: true,
    }));
  });
  it("a user can not edit someone else's profile", async () => {
    await assertFails(updateDoc(doc(as('p1'), 'users', 'p2'), { name: 'hacked' }));
    await assertFails(updateDoc(doc(as('d1'), 'users', 'p1'), { name: 'hacked' }));
  });
  it('nobody (non-admin) can delete a user doc', async () => {
    await assertFails(deleteDoc(doc(as('p1'), 'users', 'p1')));
  });

  it('self soft-delete: must deactivate the account', async () => {
    await assertSucceeds(updateDoc(doc(as('p1'), 'users', 'p1'), {
      isDeleted: true, deletionReason: 'bye', isActive: false,
      subscriptionActive: false, applicationStatus: 'deleted',
    }));
    await assertFails(updateDoc(doc(as('p2'), 'users', 'p2'), { isDeleted: true, isActive: true }));
  });
});

describe('users: who can read whom', () => {
  it('everyone signed-in can search doctors', async () => {
    const q = query(collection(as('p1'), 'users'), where('role', '==', 'doctor'));
    await assertSucceeds(getDocs(q));
    await assertSucceeds(getDoc(doc(as('p1'), 'users', 'd1')));
  });
  it('patients can NOT list or read other patients', async () => {
    await assertFails(getDocs(query(collection(as('p1'), 'users'), where('role', '==', 'patient'))));
    await assertFails(getDoc(doc(as('p1'), 'users', 'p2')));
  });
  it('a patient can read his own doc', async () => {
    await assertSucceeds(getDoc(doc(as('p1'), 'users', 'p1')));
  });
  it('an approved doctor can search patients, an expired one can not', async () => {
    await assertSucceeds(getDocs(query(collection(as('d1'), 'users'), where('role', '==', 'patient'))));
    await assertSucceeds(getDoc(doc(as('d1'), 'users', 'p1')));
    await assertFails(getDocs(query(collection(as('d2'), 'users'), where('role', '==', 'patient'))));
    await assertFails(getDoc(doc(as('d2'), 'users', 'p1')));
  });
  it('lookup by email is NOT possible (no user enumeration)', async () => {
    await assertFails(getDocs(query(collection(as('d1'), 'users'), where('email', '==', 'p1@t.com'))));
    await assertFails(getDocs(query(collection(as('o1'), 'users'), where('email', '==', 'p1@t.com'))));
  });
  it('an expired doctor can still read his own doc (to see the review screen)', async () => {
    await assertSucceeds(getDoc(doc(as('d2'), 'users', 'd2')));
  });
  it('family members: owner + doctors with access only', async () => {
    await seed((db) => setDoc(doc(db, 'users', 'p1', 'family_members', 'f1'), { name: 'kid' }));
    await assertSucceeds(getDoc(doc(as('p1'), 'users', 'p1', 'family_members', 'f1')));
    await assertSucceeds(getDoc(doc(as('d1'), 'users', 'p1', 'family_members', 'f1')));
    await assertFails(getDoc(doc(as('p2'), 'users', 'p1', 'family_members', 'f1')));
    await assertFails(getDoc(doc(as('d2'), 'users', 'p1', 'family_members', 'f1')));
  });
  it('medical profile: owner and doctors with access', async () => {
    await seed((db) => setDoc(doc(db, 'medical_profiles', 'p1'), { patientId: 'p1', bloodType: 'A+' }));
    await assertSucceeds(getDoc(doc(as('p1'), 'medical_profiles', 'p1')));
    await assertSucceeds(getDoc(doc(as('d1'), 'medical_profiles', 'p1')));
    await assertFails(getDoc(doc(as('p2'), 'medical_profiles', 'p1')));
    await assertFails(getDoc(doc(as('d2'), 'medical_profiles', 'p1')));
    await assertFails(setDoc(doc(as('p2'), 'medical_profiles', 'p1'), { bloodType: 'O+' }));
  });
});

// ═══════════════════════════ subscription gate ════════════════════════════
describe('subscription enforcement', () => {
  it('a doctor with a future end date works even if status says expired (renewed from dashboard)', async () => {
    await seed((db) => setDoc(doc(db, 'users', 'd2'), doctor('d2', { applicationStatus: 'expired' })));
    await assertSucceeds(getDocs(query(collection(as('d2'), 'users'), where('role', '==', 'patient'))));
  });
  it('a future end date alone does not open access for an UNAPPROVED doctor', async () => {
    await seed((db) => setDoc(doc(db, 'users', 'd5'), doctor('d5', { isApproved: false, applicationStatus: 'pending' })));
    await assertFails(getDocs(query(collection(as('d5'), 'users'), where('role', '==', 'patient'))));
  });
  it('an unapproved doctor has no access', async () => {
    await seed((db) => setDoc(doc(db, 'users', 'd4'), doctor('d4', { isApproved: false, applicationStatus: 'pending', subscriptionEndDate: null })));
    await assertFails(getDocs(query(collection(as('d4'), 'users'), where('role', '==', 'patient'))));
  });
  it('an organization doctor follows the organization subscription', async () => {
    await seed(async (db) => {
      await setDoc(doc(db, 'users', 'od1'), { ...doctor('od1'), isApproved: false, subscriptionActive: false, subscriptionEndDate: null, organizationId: 'org1' });
      await setDoc(doc(db, 'organizations', 'org3'), { name: 'Org3', adminUid: 'x', isActive: true, isApproved: true, subscriptionActive: false, subscriptionEndDate: past(), applicationStatus: 'expired' });
      await setDoc(doc(db, 'users', 'od2'), { ...doctor('od2'), organizationId: 'org3' });
    });
    await assertSucceeds(getDocs(query(collection(as('od1'), 'users'), where('role', '==', 'patient'))));
    await assertFails(getDocs(query(collection(as('od2'), 'users'), where('role', '==', 'patient'))));
  });
});

// ═════════════════════════════ prescriptions ══════════════════════════════
describe('records (prescriptions)', () => {
  const rec = (extra = {}) => ({
    patientId: 'p1', doctorId: 'd1', doctorName: 'd1', diagnosis: 'flu',
    medicines: [], status: 'pending', date: Timestamp.now(), createdAt: Timestamp.now(), ...extra,
  });

  it('an active doctor writes a prescription; an expired one can not', async () => {
    await assertSucceeds(setDoc(doc(as('d1'), 'records', 'r1'), rec()));
    await assertFails(setDoc(doc(as('d2'), 'records', 'r2'), rec({ doctorId: 'd2' })));
  });
  it("a doctor can not write a prescription in another doctor's name", async () => {
    await assertFails(setDoc(doc(as('d1'), 'records', 'r3'), rec({ doctorId: 'd3' })));
  });
  it('a patient can not forge a prescription from a doctor', async () => {
    await assertFails(setDoc(doc(as('p1'), 'records', 'r4'), rec()));
  });
  it('read: owner patient + owner doctor only', async () => {
    await seed((db) => setDoc(doc(db, 'records', 'r1'), rec()));
    await assertSucceeds(getDoc(doc(as('p1'), 'records', 'r1')));
    await assertSucceeds(getDoc(doc(as('d1'), 'records', 'r1')));
    await assertFails(getDoc(doc(as('p2'), 'records', 'r1')));
    await assertFails(getDoc(doc(as('d3'), 'records', 'r1')));
    await assertSucceeds(getDocs(query(collection(as('p1'), 'records'), where('patientId', '==', 'p1'))));
    await assertFails(getDocs(query(collection(as('p2'), 'records'), where('patientId', '==', 'p1'))));
    await assertSucceeds(getDocs(query(collection(as('d1'), 'records'), where('doctorId', '==', 'd1'))));
  });
  it('sharing: the patient adds the doctor to sharedWith, then that doctor can read', async () => {
    await seed((db) => setDoc(doc(db, 'records', 'r1'), rec()));
    await assertFails(getDoc(doc(as('d3'), 'records', 'r1')));
    await assertSucceeds(updateDoc(doc(as('p1'), 'records', 'r1'), { sharedWith: arrayUnion('d3') }));
    await assertSucceeds(getDoc(doc(as('d3'), 'records', 'r1')));
  });
  it('a patient can hide a record but not edit its medical content', async () => {
    await seed((db) => setDoc(doc(db, 'records', 'r1'), rec()));
    await assertSucceeds(updateDoc(doc(as('p1'), 'records', 'r1'), { deletedByPatient: true }));
    await assertFails(updateDoc(doc(as('p1'), 'records', 'r1'), { diagnosis: 'healthy' }));
    await assertFails(updateDoc(doc(as('p1'), 'records', 'r1'), { medicines: [{ name: 'x' }] }));
  });
  it('a patient can attach lab / scan result files to his own record, a stranger can not', async () => {
    await seed((db) => setDoc(doc(db, 'records', 'r1'), rec()));
    await assertSucceeds(updateDoc(doc(as('p1'), 'records', 'r1'), { testResultUrls: arrayUnion('https://x/y.jpg') }));
    await assertSucceeds(updateDoc(doc(as('p1'), 'records', 'r1'), { scanResultUrls: arrayUnion('https://x/z.jpg') }));
    await assertFails(updateDoc(doc(as('p2'), 'records', 'r1'), { testResultUrls: arrayUnion('https://x/y.jpg') }));
  });
  it('shared_prescriptions: patient shares only his own record, target doctor marks it seen', async () => {
    await seed((db) => setDoc(doc(db, 'records', 'r1'), rec()));
    const shared = { recordId: 'r1', patientId: 'p1', fromPatientId: 'p1', toDoctorId: 'd3', status: 'pending', sharedAt: Timestamp.now() };
    await assertSucceeds(setDoc(doc(as('p1'), 'shared_prescriptions', 's1'), shared));
    await assertFails(setDoc(doc(as('p2'), 'shared_prescriptions', 's2'), { ...shared, patientId: 'p2', fromPatientId: 'p2' }));
    await assertSucceeds(updateDoc(doc(as('d3'), 'shared_prescriptions', 's1'), { status: 'seen' }));
    await assertFails(updateDoc(doc(as('d3'), 'shared_prescriptions', 's1'), { toDoctorId: 'd1' }));
    await assertFails(getDoc(doc(as('d1'), 'shared_prescriptions', 's1')));
  });
  it("visit notes are the doctor's private notes", async () => {
    const note = { doctorId: 'd1', patientId: 'p1', note: 'x', date: Timestamp.now() };
    await assertSucceeds(setDoc(doc(as('d1'), 'visit_notes', 'n1'), note));
    await assertFails(getDoc(doc(as('p1'), 'visit_notes', 'n1')));
    await assertFails(setDoc(doc(as('d3'), 'visit_notes', 'n2'), note));
  });
});

// ═══════════════════════════ health data ═══════════════════════════════════
describe('patient health data', () => {
  it('vital signs: patient writes his own, others can not; doctors can read', async () => {
    await assertSucceeds(setDoc(doc(as('p1'), 'vital_signs', 'v1'), { patientId: 'p1', type: 'sugar', value: '90', date: Timestamp.now() }));
    await assertFails(setDoc(doc(as('p2'), 'vital_signs', 'v2'), { patientId: 'p1', type: 'sugar', value: '1', date: Timestamp.now() }));
    await assertSucceeds(getDocs(query(collection(as('d1'), 'vital_signs'), where('patientId', '==', 'p1'))));
    await assertFails(getDocs(query(collection(as('p2'), 'vital_signs'), where('patientId', '==', 'p1'))));
    await assertFails(getDocs(query(collection(as('d2'), 'vital_signs'), where('patientId', '==', 'p1'))));
  });
  it('diabetic charts: doctor creates for a patient, patient reads, stranger can not', async () => {
    const chart = { patientId: 'p1', doctorId: 'd1', createdAt: Timestamp.now() };
    await assertSucceeds(setDoc(doc(as('d1'), 'diabetic_charts', 'c1'), chart));
    await assertSucceeds(getDoc(doc(as('p1'), 'diabetic_charts', 'c1')));
    await assertFails(getDoc(doc(as('p2'), 'diabetic_charts', 'c1')));
    await assertSucceeds(updateDoc(doc(as('p1'), 'diabetic_charts', 'c1'), { deletedByPatient: true }));
    await assertFails(updateDoc(doc(as('p1'), 'diabetic_charts', 'c1'), { patientId: 'p2' }));
  });
  it('reminders and medication adherence are private to the patient', async () => {
    await assertSucceeds(setDoc(doc(as('p1'), 'reminders', 'r1'), { patientId: 'p1', medicineName: 'x' }));
    await assertFails(getDoc(doc(as('p2'), 'reminders', 'r1')));
    await assertFails(getDoc(doc(as('d1'), 'reminders', 'r1')));
    await assertSucceeds(setDoc(doc(as('p1'), 'medication_adherence', 'm1'), { patientId: 'p1', recordId: 'r' }));
    await assertFails(setDoc(doc(as('p2'), 'medication_adherence', 'm2'), { patientId: 'p1' }));
  });
});

// ═══════════════════════════ booking & queue ═══════════════════════════════
describe('appointments', () => {
  const slotDoc = (pid = 'p1') => ({ patientId: pid, status: 'booked', createdAt: Timestamp.now() });

  it('a patient books: slot lock + appointment in one batch', async () => {
    const db = as('p1');
    const b = writeBatch(db);
    b.set(doc(db, 'doctors', 'd1', 'booked_slots', SLOT), slotDoc());
    b.set(doc(collection(db, 'appointments'), 'a1'), apt());
    await assertSucceeds(b.commit());
  });
  it('the same slot can not be booked twice (double-booking guard)', async () => {
    await seed((db) => setDoc(doc(db, 'doctors', 'd1', 'booked_slots', SLOT), slotDoc('p2')));
    const db = as('p1');
    const b = writeBatch(db);
    b.set(doc(db, 'doctors', 'd1', 'booked_slots', SLOT), slotDoc());
    b.set(doc(collection(db, 'appointments'), 'a1'), apt());
    await assertFails(b.commit());
  });
  it('an appointment without its slot lock is rejected', async () => {
    await assertFails(setDoc(doc(as('p1'), 'appointments', 'a1'), apt()));
  });
  it('a patient can not book in another patient\'s name or as confirmed', async () => {
    const db = as('p1');
    let b = writeBatch(db);
    b.set(doc(db, 'doctors', 'd1', 'booked_slots', SLOT), slotDoc());
    b.set(doc(db, 'appointments', 'a1'), apt({ patientId: 'p2' }));
    await assertFails(b.commit());
    b = writeBatch(db);
    b.set(doc(db, 'doctors', 'd1', 'booked_slots', SLOT), slotDoc());
    b.set(doc(db, 'appointments', 'a2'), apt({ status: 'confirmed' }));
    await assertFails(b.commit());
  });
  it('a patient can not attach the appointment to someone else\'s organization', async () => {
    const db = as('p1');
    const b = writeBatch(db);
    b.set(doc(db, 'doctors', 'd1', 'booked_slots', SLOT), slotDoc());
    b.set(doc(db, 'appointments', 'a1'), apt({ organizationId: 'org2' }));
    await assertFails(b.commit());
  });
  it('an organization doctor can carry his real organizationId', async () => {
    await seed((db) => setDoc(doc(db, 'users', 'od1'), { ...doctor('od1'), organizationId: 'org1' }));
    const db = as('p1');
    const b = writeBatch(db);
    b.set(doc(db, 'doctors', 'od1', 'booked_slots', SLOT), slotDoc());
    b.set(doc(db, 'appointments', 'a1'), apt({ doctorId: 'od1', organizationId: 'org1' }));
    await assertSucceeds(b.commit());
  });

  it("a patient sees a doctor's schedule, taken slots and prices, but not other patients' appointments", async () => {
    await seed(async (db) => {
      await setDoc(doc(db, 'doctors', 'd1', 'schedule', 'Monday'), { isWorking: true, startTime: '09:00', endTime: '17:00', appointmentDuration: 30 });
      await setDoc(doc(db, 'doctors', 'd1', 'booked_slots', SLOT), { patientId: 'p2', status: 'booked' });
      await setDoc(doc(db, 'doctorClinicAssignments', 'asg1'), { doctorId: 'd1', organizationId: 'org1', clinicId: 'c1', status: 'accepted', consultationFee: 200 });
      await setDoc(doc(db, 'appointments', 'ax'), apt({ patientId: 'p2' }));
    });
    const db = as('p1');
    await assertSucceeds(getDoc(doc(db, 'doctors', 'd1', 'schedule', 'Monday')));
    await assertSucceeds(getDocs(query(
      collection(db, 'doctors', 'd1', 'booked_slots'),
      where(documentId(), '>=', '2026-12-01_'),
      where(documentId(), '<', '2026-12-01_\uf8ff'),
    )));
    await assertSucceeds(getDoc(doc(db, 'users', 'd1')));    // consultationPrice lives on the doctor profile
    await assertSucceeds(getDocs(query(collection(db, 'doctorClinicAssignments'), where('clinicId', '==', 'c1'), where('status', '==', 'accepted'))));
    await assertFails(getDocs(query(collection(db, 'appointments'), where('doctorId', '==', 'd1'), where('date', '==', '2026-12-01'))));
  });

  describe('after booking', () => {
    beforeEach(async () => {
      await seed(async (db) => {
        await setDoc(doc(db, 'appointments', 'a1'), apt());
        await setDoc(doc(db, 'appointments', 'ao'), apt({ doctorId: 'od1', organizationId: 'org1' }));
        await setDoc(doc(db, 'users', 'od1'), { ...doctor('od1'), organizationId: 'org1' });
      });
    });
    it('only the participants read it', async () => {
      await assertSucceeds(getDoc(doc(as('p1'), 'appointments', 'a1')));
      await assertSucceeds(getDoc(doc(as('d1'), 'appointments', 'a1')));
      await assertFails(getDoc(doc(as('p2'), 'appointments', 'a1')));
      await assertFails(getDoc(doc(as('d3'), 'appointments', 'a1')));
      await assertFails(getDocs(query(collection(as('p2'), 'appointments'), where('patientId', '==', 'p1'))));
      await assertSucceeds(getDocs(query(collection(as('p1'), 'appointments'), where('patientId', '==', 'p1'))));
    });
    it('the doctor confirms; the patient can cancel but not confirm', async () => {
      await assertSucceeds(updateDoc(doc(as('d1'), 'appointments', 'a1'), { status: 'confirmed' }));
      await assertFails(updateDoc(doc(as('p1'), 'appointments', 'a1'), { status: 'confirmed' }));
      await assertSucceeds(updateDoc(doc(as('p1'), 'appointments', 'a1'), { status: 'cancelled' }));
    });
    it('nobody can re-assign an appointment to another doctor / patient', async () => {
      await assertFails(updateDoc(doc(as('d1'), 'appointments', 'a1'), { doctorId: 'd3' }));
      await assertFails(updateDoc(doc(as('p1'), 'appointments', 'a1'), { patientId: 'p2' }));
    });
    it('organization admin reads the org appointments and can hide them from reports', async () => {
      await assertSucceeds(getDocs(query(collection(as('o1'), 'appointments'), where('organizationId', '==', 'org1'))));
      await assertFails(getDocs(query(collection(as('o2'), 'appointments'), where('organizationId', '==', 'org1'))));
      await assertSucceeds(updateDoc(doc(as('o1'), 'appointments', 'ao'), { hiddenFromOrg: true }));
      await assertFails(updateDoc(doc(as('o1'), 'appointments', 'ao'), { status: 'cancelled' }));
      await assertFails(updateDoc(doc(as('o2'), 'appointments', 'ao'), { hiddenFromOrg: true }));
    });
    it('the doctor releases the slot lock; strangers can not', async () => {
      await seed((db) => setDoc(doc(db, 'doctors', 'd1', 'booked_slots', SLOT), { patientId: 'p1', status: 'booked' }));
      await assertFails(deleteDoc(doc(as('p2'), 'doctors', 'd1', 'booked_slots', SLOT)));
      await assertFails(deleteDoc(doc(as('d3'), 'doctors', 'd1', 'booked_slots', SLOT)));
      await assertSucceeds(deleteDoc(doc(as('d1'), 'doctors', 'd1', 'booked_slots', SLOT)));
    });
  });

  it('schedule: only the doctor writes it, any signed-in user reads it', async () => {
    await assertSucceeds(setDoc(doc(as('d1'), 'doctors', 'd1', 'schedule', 'Monday'), { isWorking: true }));
    await assertFails(setDoc(doc(as('d3'), 'doctors', 'd1', 'schedule', 'Monday'), { isWorking: false }));
    await assertFails(setDoc(doc(as('p1'), 'doctors', 'd1', 'schedule', 'Monday'), { isWorking: false }));
    await assertSucceeds(getDoc(doc(as('p1'), 'doctors', 'd1', 'schedule', 'Monday')));
  });
});

// ═══════════════════════════════ assistants ════════════════════════════════
describe('assistants', () => {
  const inv = (extra = {}) => ({
    doctorId: 'd1', doctorName: 'd1', assistantName: 'A', assistantEmail: 'a1@t.com',
    assistantPhone: '010', permissions: PERMS, status: 'pending', createdAt: Timestamp.now(), ...extra,
  });

  it('only a doctor with access can invite', async () => {
    await assertSucceeds(setDoc(doc(as('d1'), 'invitations', 'i1'), inv()));
    await assertFails(setDoc(doc(as('d2'), 'invitations', 'i2'), inv({ doctorId: 'd2' })));
    await assertFails(setDoc(doc(as('d3'), 'invitations', 'i3'), inv()));            // wrong doctorId
    await assertFails(setDoc(doc(as('p1'), 'invitations', 'i4'), inv({ doctorId: 'p1' })));
  });
  it('the invited person accepts: user update then invitation update', async () => {
    await seed((db) => setDoc(doc(db, 'invitations', 'i1'), inv()));
    const db = as('a1');
    await assertSucceeds(setDoc(doc(db, 'users', 'a1'), {
      role: 'assistant', linkedDoctorId: 'd1', linkedDoctorName: 'd1',
      permissions: PERMS, invitationId: 'i1',
    }, { merge: true }));
    await assertSucceeds(updateDoc(doc(db, 'invitations', 'i1'), { status: 'accepted', assistantUid: 'a1' }));
  });
  it('someone else (other email) can not accept it', async () => {
    await seed((db) => setDoc(doc(db, 'invitations', 'i1'), inv()));
    await assertFails(setDoc(doc(as('n1'), 'users', 'n1'), {
      role: 'assistant', linkedDoctorId: 'd1', linkedDoctorName: 'd1',
      permissions: PERMS, invitationId: 'i1',
    }, { merge: true }));
    await assertFails(updateDoc(doc(as('n1'), 'invitations', 'i1'), { status: 'accepted', assistantUid: 'n1' }));
  });
  it('permissions can not be inflated while accepting', async () => {
    await seed((db) => setDoc(doc(db, 'invitations', 'i1'), inv()));
    await assertFails(setDoc(doc(as('a1'), 'users', 'a1'), {
      role: 'assistant', linkedDoctorId: 'd1', linkedDoctorName: 'd1',
      permissions: { ...PERMS, manageAppointments: true }, invitationId: 'i1',
    }, { merge: true }));
  });
  it('a patient / doctor account can not turn itself into an assistant', async () => {
    await seed((db) => setDoc(doc(db, 'invitations', 'i1'), inv({ assistantEmail: 'p1@t.com' })));
    await assertFails(setDoc(doc(as('p1'), 'users', 'p1'), {
      role: 'assistant', linkedDoctorId: 'd1', linkedDoctorName: 'd1',
      permissions: PERMS, invitationId: 'i1',
    }, { merge: true }));
  });
  it('an already-accepted invitation can not be reused', async () => {
    await seed((db) => setDoc(doc(db, 'invitations', 'i1'), inv({ status: 'accepted', assistantUid: 'zzz' })));
    await assertFails(setDoc(doc(as('a1'), 'users', 'a1'), {
      role: 'assistant', linkedDoctorId: 'd1', linkedDoctorName: 'd1',
      permissions: PERMS, invitationId: 'i1',
    }, { merge: true }));
  });

  describe('linked assistant', () => {
    beforeEach(async () => {
      await seed(async (db) => {
        await setDoc(doc(db, 'users', 'as1'), {
          ...base, name: 'as1', email: 'as1@t.com', role: 'assistant',
          linkedDoctorId: 'd1', linkedDoctorName: 'd1', permissions: PERMS, invitationId: 'i1',
        });
        await setDoc(doc(db, 'appointments', 'a1'), apt());
        await setDoc(doc(db, 'appointments', 'a9'), apt({ doctorId: 'd3' }));
      });
    });
    it("reads only the linked doctor's appointments", async () => {
      await assertSucceeds(getDocs(query(collection(as('as1'), 'appointments'), where('doctorId', '==', 'd1'))));
      await assertFails(getDocs(query(collection(as('as1'), 'appointments'), where('doctorId', '==', 'd3'))));
    });
    it('manages the queue and syncs appointment status (manageWaitingList), only for the linked doctor', async () => {
      const q = { doctorId: 'd1', date: '2026-12-01', status: 'waiting', orderNumber: 1 };
      await assertSucceeds(setDoc(doc(as('as1'), 'queue', 'q1'), q));
      await assertSucceeds(updateDoc(doc(as('as1'), 'queue', 'q1'), { status: 'done' }));
      await assertFails(setDoc(doc(as('as1'), 'queue', 'q2'), { ...q, doctorId: 'd3' }));
      await assertSucceeds(updateDoc(doc(as('as1'), 'appointments', 'a1'), { status: 'completed' }));   // allowed via manageWaitingList
      await assertFails(updateDoc(doc(as('as1'), 'appointments', 'a9'), { status: 'completed' }));
    });
    it('can not read patients\' vitals once the doctor subscription ends', async () => {
      await seed((db) => setDoc(doc(db, 'users', 'd1'), doctor('d1', { subscriptionActive: false, applicationStatus: 'expired', subscriptionEndDate: past() })));
      await assertFails(getDocs(query(collection(as('as1'), 'vital_signs'), where('patientId', '==', 'p1'))));
    });
    it('an assistant with view-only permission can read the queue but not change it', async () => {
      await seed(async (db) => {
        await setDoc(doc(db, 'users', 'as2'), {
          ...base, name: 'as2', email: 'as2@t.com', role: 'assistant', linkedDoctorId: 'd1',
          linkedDoctorName: 'd1', permissions: { viewAppointments: true, manageAppointments: false, manageWaitingList: false },
        });
        await setDoc(doc(db, 'queue', 'q9'), { doctorId: 'd1', date: '2026-12-01', status: 'waiting', orderNumber: 1 });
      });
      await assertSucceeds(getDocs(query(collection(as('as2'), 'queue'), where('doctorId', '==', 'd1'), where('date', '==', '2026-12-01'))));
      await assertFails(updateDoc(doc(as('as2'), 'queue', 'q9'), { status: 'done' }));
    });
    it('the doctor edits permissions and ends the link; nobody else can', async () => {
      await assertSucceeds(updateDoc(doc(as('d1'), 'users', 'as1'), { permissions: { ...PERMS, manageAppointments: true } }));
      await assertFails(updateDoc(doc(as('d1'), 'users', 'as1'), { permissions: { admin: true } }));
      await assertFails(updateDoc(doc(as('d3'), 'users', 'as1'), { permissions: PERMS }));
      await assertFails(updateDoc(doc(as('as1'), 'users', 'as1'), { permissions: { manageAppointments: true } }));
      await assertSucceeds(updateDoc(doc(as('d1'), 'users', 'as1'), {
        role: 'terminated', linkedDoctorId: deleteField(), linkedDoctorName: deleteField(), permissions: deleteField(),
      }));
    });
    it('doctor can update assignedClinicIds for assistant, assistant or another doctor can not', async () => {
      await assertSucceeds(updateDoc(doc(as('d1'), 'users', 'as1'), { assignedClinicIds: ['c1', 'c2'] }));
      await assertFails(updateDoc(doc(as('d3'), 'users', 'as1'), { assignedClinicIds: ['c1'] }));
      await assertFails(updateDoc(doc(as('as1'), 'users', 'as1'), { assignedClinicIds: ['c1', 'c2', 'c3'] }));
    });
    it('assistant can not alter assignedClinicIds when accepting invitation', async () => {
      await seed((db) => setDoc(doc(db, 'invitations', 'i20'), inv({ assignedClinicIds: ['c1'] })));
      await assertFails(setDoc(doc(as('a1'), 'users', 'a1'), {
        role: 'assistant', linkedDoctorId: 'd1', linkedDoctorName: 'd1',
        permissions: PERMS, assignedClinicIds: ['c1', 'c2'], invitationId: 'i20',
      }, { merge: true }));
    });
    it('a doctor can query his assistants via invitations', async () => {
      await seed((db) => setDoc(doc(db, 'invitations', 'i1'), inv({ status: 'accepted', assistantUid: 'as1' })));
      await assertSucceeds(getDocs(query(collection(as('d1'), 'invitations'), where('doctorId', '==', 'd1'))));
      await assertFails(getDocs(query(collection(as('d3'), 'invitations'), where('doctorId', '==', 'd1'))));
    });
  });
});

// ═════════════════════════════ organizations ═══════════════════════════════
describe('organizations', () => {
  it('a new organization admin creates a clean org then links his account', async () => {
    await seed((db) => setDoc(doc(db, 'users', 'n2'), { ...base, name: 'n2', email: 'n2@t.com', role: 'organization_admin', profileCompleted: false }));
    const db = as('n2');
    await assertSucceeds(setDoc(doc(db, 'organizations', 'orgN'), {
      name: 'N', adminUid: 'n2', isApproved: false, isActive: true, subscriptionActive: false,
      subscriptionEndDate: null, applicationStatus: 'pending', isDeleted: false,
    }));
    await assertSucceeds(setDoc(doc(db, 'users', 'n2'), { organizationId: 'orgN', phone: '010', profileCompleted: true }, { merge: true }));
  });
  it('an organization can not be created pre-approved / pre-paid / for another admin', async () => {
    await seed((db) => setDoc(doc(db, 'users', 'n2'), { ...base, name: 'n2', email: 'n2@t.com', role: 'organization_admin' }));
    const db = as('n2');
    const org = { name: 'N', adminUid: 'n2', isApproved: false, isActive: true, subscriptionActive: false, subscriptionEndDate: null, applicationStatus: 'pending', isDeleted: false };
    await assertFails(setDoc(doc(db, 'organizations', 'x1'), { ...org, subscriptionActive: true }));
    await assertFails(setDoc(doc(db, 'organizations', 'x2'), { ...org, isApproved: true }));
    await assertFails(setDoc(doc(db, 'organizations', 'x3'), { ...org, subscriptionEndDate: future() }));
    await assertFails(setDoc(doc(db, 'organizations', 'x4'), { ...org, adminUid: 'o1' }));
    await assertFails(setDoc(doc(as('p1'), 'organizations', 'x5'), { ...org, adminUid: 'p1' }));   // not an org admin
  });
  it('an admin can not link his account to somebody else\'s organization', async () => {
    await seed((db) => setDoc(doc(db, 'users', 'n2'), { ...base, name: 'n2', email: 'n2@t.com', role: 'organization_admin' }));
    await assertFails(setDoc(doc(as('n2'), 'users', 'n2'), { organizationId: 'org1' }, { merge: true }));
  });
  it('the org admin edits ordinary org fields but not approval / subscription', async () => {
    await assertSucceeds(updateDoc(doc(as('o1'), 'organizations', 'org1'), { address: 'Cairo', selectedPlanName: 'Pro', subscriptionRequestStatus: 'pending' }));
    for (const patch of [{ isApproved: false }, { subscriptionActive: false }, { subscriptionEndDate: future() }, { applicationStatus: 'x' }, { adminUid: 'p1' }, { isActive: false }]) {
      await assertFails(updateDoc(doc(as('o1'), 'organizations', 'org1'), patch));
    }
    await assertFails(updateDoc(doc(as('o2'), 'organizations', 'org1'), { address: 'x' }));
    await assertFails(deleteDoc(doc(as('o1'), 'organizations', 'org1')));
  });
  it('branches & clinics: only the owning org admin', async () => {
    await assertSucceeds(setDoc(doc(as('o1'), 'branches', 'b1'), { organizationId: 'org1', name: 'B' }));
    await assertFails(setDoc(doc(as('o2'), 'branches', 'b2'), { organizationId: 'org1', name: 'B' }));
    await assertFails(setDoc(doc(as('p1'), 'branches', 'b3'), { organizationId: 'org1', name: 'B' }));
    await assertSucceeds(setDoc(doc(as('o1'), 'clinics', 'c1'), { organizationId: 'org1', branchId: 'b1', specialtyName: 'x' }));
    await assertSucceeds(getDoc(doc(as('p1'), 'clinics', 'c1')));
    await assertFails(updateDoc(doc(as('o2'), 'clinics', 'c1'), { specialtyName: 'y' }));
    await assertFails(updateDoc(doc(as('o1'), 'clinics', 'c1'), { organizationId: 'org2' }));
  });

  describe('doctor invitation flow', () => {
    const orgInv = (extra = {}) => ({
      organizationId: 'org1', organizationName: 'Org1', branchId: 'b1', branchName: 'B',
      clinicId: 'c1', clinicName: 'C', targetEmail: 'nd@t.com', status: 'pending',
      invitedBy: 'o1', createdAt: Timestamp.now(), ...extra,
    });
    beforeEach(() => seed((db) => setDoc(doc(db, 'users', 'nd'), { ...base, name: 'nd', email: 'nd@t.com', role: '', profileCompleted: false })));

    it('the org admin invites; other admins can not', async () => {
      await assertSucceeds(setDoc(doc(as('o1'), 'organizationInvitations', 'oi1'), orgInv()));
      await assertFails(setDoc(doc(as('o2'), 'organizationInvitations', 'oi2'), orgInv()));
      await assertFails(setDoc(doc(as('o1'), 'organizationInvitations', 'oi3'), orgInv({ invitedBy: 'p1' })));
    });
    it('the invited doctor accepts (assignment, invitation, then profile)', async () => {
      await seed((db) => setDoc(doc(db, 'organizationInvitations', 'oi1'), orgInv()));
      const db = as('nd');
      await assertSucceeds(setDoc(doc(db, 'doctorClinicAssignments', 'asg1'), {
        doctorId: 'nd', doctorName: 'nd', clinicId: 'c1', clinicName: 'C', branchId: 'b1', branchName: 'B',
        organizationId: 'org1', status: 'accepted', isActive: true, orgInvitationId: 'oi1',
      }));
      await assertSucceeds(updateDoc(doc(db, 'organizationInvitations', 'oi1'), { status: 'accepted', targetUid: 'nd' }));
      await assertSucceeds(setDoc(doc(db, 'users', 'nd'), {
        role: 'doctor', profileCompleted: true, specialization: 'x', licenseNumber: '1',
        organizationId: 'org1', listedInDoctorSearch: false, orgInvitationId: 'oi1',
      }, { merge: true }));
    });
    it('another account can not use the invitation', async () => {
      await seed((db) => setDoc(doc(db, 'organizationInvitations', 'oi1'), orgInv()));
      await assertFails(setDoc(doc(as('n1'), 'users', 'n1'), {
        role: 'doctor', profileCompleted: true, specialization: 'x', licenseNumber: '1',
        organizationId: 'org1', listedInDoctorSearch: false, orgInvitationId: 'oi1',
      }, { merge: true }));
      await assertFails(setDoc(doc(as('n1'), 'doctorClinicAssignments', 'asg2'), {
        doctorId: 'n1', organizationId: 'org1', clinicId: 'c1', branchId: 'b1', status: 'accepted', orgInvitationId: 'oi1',
      }));
    });
    it('the invitation can not be used to join a different organization', async () => {
      await seed((db) => setDoc(doc(db, 'organizationInvitations', 'oi1'), orgInv()));
      await assertFails(setDoc(doc(as('nd'), 'users', 'nd'), {
        role: 'doctor', profileCompleted: true, specialization: 'x', licenseNumber: '1',
        organizationId: 'org2', listedInDoctorSearch: false, orgInvitationId: 'oi1',
      }, { merge: true }));
    });
    it('a withdrawn (terminated) invitation can not be accepted', async () => {
      await seed((db) => setDoc(doc(db, 'organizationInvitations', 'oi1'), orgInv({ status: 'terminated' })));
      await assertFails(setDoc(doc(as('nd'), 'users', 'nd'), {
        role: 'doctor', profileCompleted: true, specialization: 'x', licenseNumber: '1',
        organizationId: 'org1', listedInDoctorSearch: false, orgInvitationId: 'oi1',
      }, { merge: true }));
    });
    it('invitation reads: invitee by email, org admin by org', async () => {
      await seed((db) => setDoc(doc(db, 'organizationInvitations', 'oi1'), orgInv()));
      await assertSucceeds(getDocs(query(collection(as('nd'), 'organizationInvitations'), where('targetEmail', '==', 'nd@t.com'), where('status', '==', 'pending'))));
      await assertSucceeds(getDocs(query(collection(as('o1'), 'organizationInvitations'), where('organizationId', '==', 'org1'))));
      await assertFails(getDocs(query(collection(as('o2'), 'organizationInvitations'), where('organizationId', '==', 'org1'))));
      await assertFails(getDocs(query(collection(as('p1'), 'organizationInvitations'), where('targetEmail', '==', 'nd@t.com'))));
    });
    it('the org admin can withdraw a pending invitation', async () => {
      await seed((db) => setDoc(doc(db, 'organizationInvitations', 'oi1'), orgInv()));
      await assertSucceeds(updateDoc(doc(as('o1'), 'organizationInvitations', 'oi1'), { status: 'terminated' }));
      await assertFails(updateDoc(doc(as('o2'), 'organizationInvitations', 'oi1'), { status: 'terminated' }));
    });
  });

  describe('org doctors', () => {
    beforeEach(() => seed(async (db) => {
      await setDoc(doc(db, 'users', 'od1'), { ...doctor('od1'), organizationId: 'org1' });
      await setDoc(doc(db, 'doctorClinicAssignments', 'asg1'), { doctorId: 'od1', organizationId: 'org1', clinicId: 'c1', status: 'accepted' });
    }));
    it('the org admin removes a doctor; another admin can not', async () => {
      await assertFails(updateDoc(doc(as('o2'), 'users', 'od1'), { role: 'terminated', organizationId: deleteField() }));
      await assertSucceeds(updateDoc(doc(as('o1'), 'users', 'od1'), { role: 'terminated', organizationId: deleteField() }));
      await assertSucceeds(deleteDoc(doc(as('o1'), 'doctorClinicAssignments', 'asg1')));
    });
    it('the org admin can not edit other fields of a doctor (e.g. approve him)', async () => {
      await assertFails(updateDoc(doc(as('o1'), 'users', 'od1'), { isApproved: true }));
      await assertFails(updateDoc(doc(as('o1'), 'users', 'od1'), { role: 'terminated' }));   // must also drop organizationId
    });
    it('assignments are public to read; only the doctor edits his own schedule/fees', async () => {
      await assertSucceeds(getDocs(query(collection(as('p1'), 'doctorClinicAssignments'), where('clinicId', '==', 'c1'), where('status', '==', 'accepted'))));
      await assertSucceeds(updateDoc(doc(as('od1'), 'doctorClinicAssignments', 'asg1'), { consultationFee: 300 }));
      await assertFails(updateDoc(doc(as('od1'), 'doctorClinicAssignments', 'asg1'), { organizationId: 'org2' }));
      await assertFails(updateDoc(doc(as('d1'), 'doctorClinicAssignments', 'asg1'), { consultationFee: 1 }));
    });
    // If this one fails, give invitations an organizationId field and query by it.
    it('the org admin can see the assistant of one of his doctors (clinics screen query)', async () => {
      await seed((db) => setDoc(doc(db, 'invitations', 'i9'), { doctorId: 'od1', status: 'accepted', assistantEmail: 'x@t.com', assistantName: 'X', permissions: PERMS }));
      await assertSucceeds(getDocs(query(collection(as('o1'), 'invitations'), where('doctorId', '==', 'od1'), where('status', '==', 'accepted'))));
      await assertFails(getDocs(query(collection(as('o2'), 'invitations'), where('doctorId', '==', 'od1'), where('status', '==', 'accepted'))));
    });
    it('clinic daily stats: org members write, org admin reads', async () => {
      const ref = (u) => doc(as(u), 'clinicDailyStats', 'c1_2026-12-01');
      const stats = { clinicId: 'c1', branchId: 'b1', organizationId: 'org1', date: '2026-12-01', appointmentsCount: 1 };
      await assertSucceeds(setDoc(ref('od1'), stats));
      await assertSucceeds(getDoc(ref('o1')));
      await assertFails(getDoc(ref('o2')));
      await assertFails(setDoc(ref('d1'), { ...stats, appointmentsCount: 99 }));   // independent doctor, not in org1
    });
  });
});

// ═══════════════════════════════ ratings ════════════════════════════════════
describe('ratings', () => {
  it('a patient rates a doctor and moves the aggregate by one step', async () => {
    const db = as('p1');
    await assertSucceeds(setDoc(doc(db, 'ratings', 'd1_p1'), { doctorId: 'd1', patientId: 'p1', rating: 4, createdAt: Timestamp.now() }));
    await assertSucceeds(updateDoc(doc(db, 'users', 'd1'), { rating: 4, ratingCount: 1 }));
  });
  it('rating aggregate can not jump, go above 5, or change without a rating doc', async () => {
    const db = as('p1');
    await assertFails(updateDoc(doc(db, 'users', 'd1'), { rating: 5, ratingCount: 1 }));          // no rating doc yet
    await setDoc(doc(db, 'ratings', 'd1_p1'), { doctorId: 'd1', patientId: 'p1', rating: 5, createdAt: Timestamp.now() });
    await assertFails(updateDoc(doc(db, 'users', 'd1'), { rating: 5, ratingCount: 50 }));
    await assertFails(updateDoc(doc(db, 'users', 'd1'), { rating: 9, ratingCount: 1 }));
  });
  it('rating doc: own id pattern, 1..5, own patientId', async () => {
    const db = as('p1');
    await assertFails(setDoc(doc(db, 'ratings', 'd1_p2'), { doctorId: 'd1', patientId: 'p1', rating: 5 }));
    await assertFails(setDoc(doc(db, 'ratings', 'd1_p1'), { doctorId: 'd1', patientId: 'p1', rating: 6 }));
    await assertFails(setDoc(doc(as('p2'), 'ratings', 'd1_p1'), { doctorId: 'd1', patientId: 'p2', rating: 5 }));
    await assertFails(setDoc(doc(as('d3'), 'ratings', 'd1_d3'), { doctorId: 'd1', patientId: 'd3', rating: 5 }));   // doctors do not rate
  });
});

// ═════════════════════ staff accounts (sales / support / finance) ═══════════
describe('staff accounts', () => {
  const staff = (role) => as(`staff_${role}`, { staffRole: role });
  const doctorsQ = (db) => query(collection(db, 'users'), where('role', 'in', ['doctor', 'Doctor', 'DOCTOR']));
  const patientsQ = (db) => query(collection(db, 'users'), where('role', '==', 'patient'));

  beforeEach(() => seed(async (db) => {
    await setDoc(doc(db, 'users', 'nd1'), doctor('nd1', {
      isApproved: false, subscriptionActive: false, subscriptionEndDate: null, applicationStatus: 'pending',
    }));
    await setDoc(doc(db, 'subscriptions', 's1'), { targetId: 'd1', status: 'active' });
    await setDoc(doc(db, 'records', 'r1'), { patientId: 'p1', doctorId: 'd1' });
    await setDoc(doc(db, 'medical_profiles', 'p1'), { patientId: 'p1', bloodType: 'A+' });
    await setDoc(doc(db, 'appointments', 'a1'), apt());
    await setDoc(doc(db, 'organizations', 'orgNew'), { name: 'New', adminUid: 'o9', isApproved: false, isActive: true, isDeleted: false, subscriptionActive: false, applicationStatus: 'pending' });
  }));

  it('an unknown or missing staffRole gets nothing', async () => {
    await assertFails(getDocs(doctorsQ(as('x1', { staffRole: 'hacker' }))));
    await assertFails(getDocs(patientsQ(as('x2'))));
    await assertFails(getDocs(collection(as('x3', { staffRole: 'finance ' }), 'subscriptions')));
  });

  it('sales: sees doctors, moves an application along, can NOT approve or touch subscriptions', async () => {
    const db = staff('sales');
    await assertSucceeds(getDocs(doctorsQ(db)));
    await assertFails(getDocs(patientsQ(db)));
    await assertSucceeds(updateDoc(doc(db, 'users', 'nd1'), { applicationStatus: 'contacted', rejectionReason: 'x' }));
    await assertSucceeds(updateDoc(doc(db, 'organizations', 'orgNew'), { applicationStatus: 'negotiating' }));
    await assertFails(updateDoc(doc(db, 'organizations', 'org1'), { rejectionReason: 'x' }));   // org1 is approved: sales may not touch it
    await assertFails(updateDoc(doc(db, 'users', 'nd1'), { applicationStatus: 'approved' }));
    await assertFails(updateDoc(doc(db, 'users', 'nd1'), { isApproved: true }));
    await assertFails(updateDoc(doc(db, 'users', 'nd1'), { subscriptionActive: true }));
    await assertFails(updateDoc(doc(db, 'users', 'd1'), { applicationStatus: 'contacted' }));   // already approved
    await assertFails(getDocs(collection(db, 'subscriptions')));
  });

  it('support: reads doctors, patients and appointments, writes nothing', async () => {
    const db = staff('support');
    await assertSucceeds(getDocs(doctorsQ(db)));
    await assertSucceeds(getDocs(patientsQ(db)));
    await assertSucceeds(getDocs(collection(db, 'appointments')));
    await assertSucceeds(getDocs(collection(db, 'subscriptions')));
    await assertFails(updateDoc(doc(db, 'users', 'nd1'), { applicationStatus: 'contacted' }));
    await assertFails(updateDoc(doc(db, 'users', 'p1'), { name: 'x' }));
    await assertFails(deleteDoc(doc(db, 'users', 'p1')));
  });

  it('finance: reads / writes subscriptions, can not approve; a subscription alone does not open an unapproved account', async () => {
    const db = staff('finance');
    await assertSucceeds(getDocs(collection(db, 'subscriptions')));
    await assertSucceeds(setDoc(doc(db, 'subscriptions', 's2'), { targetId: 'nd1', status: 'active' }));
    await assertSucceeds(updateDoc(doc(db, 'users', 'nd1'), { subscriptionActive: true, subscriptionEndDate: future() }));
    await assertSucceeds(updateDoc(doc(db, 'organizations', 'org1'), { subscriptionActive: true, subscriptionEndDate: future() }));
    await assertSucceeds(updateDoc(doc(db, 'users', 'd1'), { subscriptionActive: false, applicationStatus: 'expired', subscriptionEndDate: past() }));
    await assertFails(updateDoc(doc(db, 'users', 'nd1'), { isApproved: true }));
    await assertFails(updateDoc(doc(db, 'users', 'nd1'), { applicationStatus: 'approved' }));
    await assertFails(updateDoc(doc(db, 'users', 'nd1'), { role: 'patient' }));
    await assertFails(getDocs(patientsQ(db)));
    await assertFails(getDocs(query(collection(as('nd1'), 'users'), where('role', '==', 'patient'))));
  });

  it('nobody on staff can read medical data', async () => {
    for (const role of ['sales', 'support', 'finance']) {
      const db = staff(role);
      await assertFails(getDoc(doc(db, 'records', 'r1')));
      await assertFails(getDoc(doc(db, 'medical_profiles', 'p1')));
      await assertFails(getDocs(query(collection(db, 'vital_signs'), where('patientId', '==', 'p1'))));
      await assertFails(getDocs(query(collection(db, 'diabetic_charts'), where('patientId', '==', 'p1'))));
      await assertFails(getDocs(query(collection(db, 'queue'), where('doctorId', '==', 'd1'))));
    }
  });

  it('staff log to auditLogs only as themselves; only the super admin reads the log', async () => {
    const db = staff('sales');
    await assertSucceeds(setDoc(doc(db, 'auditLogs', 'l1'), { adminUid: 'staff_sales', action: 'X' }));
    await assertFails(setDoc(doc(db, 'auditLogs', 'l2'), { adminUid: 'someone-else', action: 'X' }));
    await assertFails(getDoc(doc(db, 'auditLogs', 'l1')));
    await assertFails(setDoc(doc(as('p1'), 'auditLogs', 'l3'), { adminUid: 'p1', action: 'X' }));
    await assertSucceeds(getDoc(doc(as('boss', { admin: true }), 'auditLogs', 'l1')));
  });

  it('staff can not change platform config, pricing or delete anything', async () => {
    for (const role of ['sales', 'support', 'finance']) {
      const db = staff(role);
      await assertFails(setDoc(doc(db, 'system_config', 'payments'), { accountNumber: 'x' }));
      await assertFails(deleteDoc(doc(db, 'users', 'nd1')));
      await assertFails(deleteDoc(doc(db, 'subscriptions', 's1')));
    }
  });

  it('a staffRole claim does not make a normal app account an admin', async () => {
    await assertFails(updateDoc(doc(as('p1', { staffRole: 'finance' }), 'users', 'p1'), { isApproved: true }));
  });
});

// ═════════════════════════ deleted-account archive ══════════════════════════
describe('deleted_accounts archive', () => {
  it('written for your own email only, never readable by users', async () => {
    const db = as('p1');
    await assertSucceeds(setDoc(doc(db, 'deleted_accounts', 'p1@t.com'), { previousUid: 'p1', email: 'p1@t.com', deletionReason: 'x' }, { merge: true }));
    await assertFails(setDoc(doc(db, 'deleted_accounts', 'someone@t.com'), { previousUid: 'p1' }));
    await assertFails(getDoc(doc(db, 'deleted_accounts', 'p1@t.com')));
  });
});
