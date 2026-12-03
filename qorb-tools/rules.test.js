'use strict';

/**
 * Firestore rules tests for Qorb.
 *
 * IMPORTANT: I wrote these WITHOUT seeing your firestore.rules. Collection and
 * field names below are assumptions – edit the CONFIG block to match yours.
 * A failing test means one of two things: a real hole in the rules, or a wrong
 * assumption here. Read each failure before deciding which.
 */

const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  addDoc,
  collection,
} = require('firebase/firestore');

// ───────────────────────────── CONFIG ─────────────────────────────
const RULES_PATH = process.env.RULES_PATH || path.join(__dirname, '..', 'firestore.rules');
const C = {
  users: 'users', // patients AND doctors (distinguished by `role`)
  appointments: 'appointments',
  subscriptions: 'subscriptions',
  audit: 'audit_logs',
  orgs: 'organizations',
};
// ──────────────────────────────────────────────────────────────────

const ok = (p) => assertSucceeds(p);
const no = (p) => assertFails(p);

let env;

const as = (uid, claims) => env.authenticatedContext(uid, claims || {}).firestore();
const anon = () => env.unauthenticatedContext().firestore();
const superAdmin = () => as('adminUid', { admin: true });
const staff = (role) => as(`staff_${role}`, { staffRole: role });

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-qorb-rules',
    firestore: { rules: fs.readFileSync(RULES_PATH, 'utf8') },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, C.users, 'patientA'), { role: 'patient', name: 'Patient A', isActive: true });
    await setDoc(doc(db, C.users, 'patientB'), { role: 'patient', name: 'Patient B', isActive: true });
    await setDoc(doc(db, C.users, 'doctor1'), {
      role: 'doctor',
      name: 'Dr One',
      isApproved: false,
      isActive: false,
      applicationStatus: 'pending',
    });
    await setDoc(doc(db, C.appointments, 'aptA'), { patientId: 'patientA', doctorId: 'doctor1' });
    await setDoc(doc(db, C.appointments, 'aptB'), { patientId: 'patientB', doctorId: 'doctor1' });
    await setDoc(doc(db, C.subscriptions, 'sub1'), { doctorId: 'doctor1', status: 'pending' });
    await setDoc(doc(db, C.audit, 'log1'), { adminUid: 'adminUid', action: 'APPROVE_DOCTOR' });
    await setDoc(doc(db, C.orgs, 'org1'), { name: 'Org One', isApproved: false });
  });
});

describe('not signed in', () => {
  it('cannot read user profiles', () => no(getDoc(doc(anon(), C.users, 'patientA'))));
  it('cannot read appointments', () => no(getDoc(doc(anon(), C.appointments, 'aptA'))));
  it('cannot read subscriptions', () => no(getDoc(doc(anon(), C.subscriptions, 'sub1'))));
  it('cannot read the audit log', () => no(getDoc(doc(anon(), C.audit, 'log1'))));
  it('cannot write anything', () => no(setDoc(doc(anon(), C.users, 'evil'), { role: 'patient' })));
});

describe('normal app users', () => {
  it('patient reads own profile', () => ok(getDoc(doc(as('patientA'), C.users, 'patientA'))));
  it("patient CANNOT read another patient's profile", () =>
    no(getDoc(doc(as('patientA'), C.users, 'patientB'))));
  it("patient CANNOT read another patient's appointment", () =>
    no(getDoc(doc(as('patientA'), C.appointments, 'aptB'))));
  it('patient CANNOT list the whole users collection', () =>
    no(getDocs(collection(as('patientA'), C.users))));
  it('patient CANNOT make themselves admin through the profile doc', () =>
    no(updateDoc(doc(as('patientA'), C.users, 'patientA'), { role: 'admin', admin: true })));
  it('patient CANNOT change another profile', () =>
    no(updateDoc(doc(as('patientA'), C.users, 'patientB'), { name: 'hacked' })));
  it('patient CANNOT read the audit log', () => no(getDoc(doc(as('patientA'), C.audit, 'log1'))));
  it('patient CANNOT activate a subscription', () =>
    no(updateDoc(doc(as('patientA'), C.subscriptions, 'sub1'), { status: 'active' })));

  it('doctor CANNOT approve themselves', () =>
    no(
      updateDoc(doc(as('doctor1'), C.users, 'doctor1'), {
        isApproved: true,
        isActive: true,
        applicationStatus: 'approved',
      })
    ));
  it('doctor CANNOT activate their own subscription', () =>
    no(updateDoc(doc(as('doctor1'), C.subscriptions, 'sub1'), { status: 'active' })));
  it('doctor CANNOT write to the audit log', () =>
    no(addDoc(collection(as('doctor1'), C.audit), { adminUid: 'doctor1', action: 'X' })));
});

describe('super admin (claim admin: true)', () => {
  it('reads any user', () => ok(getDoc(doc(superAdmin(), C.users, 'patientA'))));
  it('approves a doctor', () =>
    ok(
      updateDoc(doc(superAdmin(), C.users, 'doctor1'), {
        applicationStatus: 'approved',
        isApproved: true,
        isActive: true,
      })
    ));
  it('writes an audit entry with their OWN uid', () =>
    ok(addDoc(collection(superAdmin(), C.audit), { adminUid: 'adminUid', action: 'APPROVE_DOCTOR' })));
  it('CANNOT forge an audit entry for another admin', () =>
    no(addDoc(collection(superAdmin(), C.audit), { adminUid: 'someoneElse', action: 'APPROVE_DOCTOR' })));
  it('CANNOT edit an audit entry', () =>
    no(updateDoc(doc(superAdmin(), C.audit, 'log1'), { action: 'NOTHING' })));
  it('CANNOT delete an audit entry', () => no(deleteDoc(doc(superAdmin(), C.audit, 'log1'))));
  it('reads the audit log', () => ok(getDoc(doc(superAdmin(), C.audit, 'log1'))));
});

describe('claim edge cases', () => {
  it("admin: 'true' (string) is NOT admin", () =>
    no(updateDoc(doc(as('x', { admin: 'true' }), C.users, 'doctor1'), { isApproved: true })));
  it('admin: false is NOT admin', () =>
    no(updateDoc(doc(as('x', { admin: false }), C.users, 'doctor1'), { isApproved: true })));
  it('unknown staffRole gets nothing', () =>
    no(getDoc(doc(as('x', { staffRole: 'hacker' }), C.users, 'patientA'))));
});

describe('staff: sales', () => {
  it('reads doctors', () => ok(getDoc(doc(staff('sales'), C.users, 'doctor1'))));
  it('reads organizations', () => ok(getDoc(doc(staff('sales'), C.orgs, 'org1'))));
  it('CANNOT read patients', () => no(getDoc(doc(staff('sales'), C.users, 'patientA'))));
  it('CANNOT approve a doctor', () =>
    no(updateDoc(doc(staff('sales'), C.users, 'doctor1'), { isApproved: true, isActive: true })));
  it('CANNOT touch subscriptions', () =>
    no(updateDoc(doc(staff('sales'), C.subscriptions, 'sub1'), { status: 'active' })));
  it('CANNOT read the audit log', () => no(getDoc(doc(staff('sales'), C.audit, 'log1'))));
});

describe('staff: support', () => {
  it('reads patients', () => ok(getDoc(doc(staff('support'), C.users, 'patientA'))));
  it('reads appointments', () => ok(getDoc(doc(staff('support'), C.appointments, 'aptA'))));
  it('reads subscriptions', () => ok(getDoc(doc(staff('support'), C.subscriptions, 'sub1'))));
  it('CANNOT write subscriptions', () =>
    no(updateDoc(doc(staff('support'), C.subscriptions, 'sub1'), { status: 'active' })));
  it('CANNOT approve a doctor', () =>
    no(updateDoc(doc(staff('support'), C.users, 'doctor1'), { isApproved: true })));
  it('CANNOT delete a patient', () => no(deleteDoc(doc(staff('support'), C.users, 'patientA'))));
});

describe('staff: finance', () => {
  it('reads subscriptions', () => ok(getDoc(doc(staff('finance'), C.subscriptions, 'sub1'))));
  it('activates a subscription', () =>
    ok(updateDoc(doc(staff('finance'), C.subscriptions, 'sub1'), { status: 'active' })));
  it('CANNOT read patients', () => no(getDoc(doc(staff('finance'), C.users, 'patientA'))));
  it('CANNOT approve a doctor', () =>
    no(updateDoc(doc(staff('finance'), C.users, 'doctor1'), { isApproved: true })));
  it('CANNOT delete a patient', () => no(deleteDoc(doc(staff('finance'), C.users, 'patientA'))));
});

describe('super-admin-only actions stay super-admin-only', () => {
  for (const role of ['sales', 'support', 'finance']) {
    it(`${role} CANNOT suspend a doctor`, () =>
      no(updateDoc(doc(staff(role), C.users, 'doctor1'), { applicationStatus: 'suspended', isActive: false })));
    it(`${role} CANNOT approve an organization`, () =>
      no(updateDoc(doc(staff(role), C.orgs, 'org1'), { isApproved: true })));
  }
});

// TODO (needs your actual rules to write meaningfully):
//  • a suspended doctor (isActive:false) cannot create/update appointments or prescriptions
//  • double-booking lock: two transactions on the same slot, only one succeeds
//  • assistant linked to doctor X cannot read doctor Y's patients
//  • org doctors cannot read other orgs' data
