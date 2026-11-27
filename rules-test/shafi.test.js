const fs = require('fs');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, deleteDoc } = require('firebase/firestore');

let env;

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: 'shafi-test',
    firestore: {
      rules: fs.readFileSync('../firestore.rules', 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

afterAll(() => env.cleanup());
beforeEach(() => env.clearFirestore());

async function seed() {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users/doc1'), { role: 'doctor', isVerified: false });
    await setDoc(doc(db, 'users/pat1'), { role: 'patient' });
    await setDoc(doc(db, 'users/pat2'), { role: 'patient' });
    await setDoc(doc(db, 'medical_profiles/pat2'), { bloodType: 'A+' });
    await setDoc(doc(db, 'records/r1'), { patientId: 'pat1', doctorId: 'doc1' });
  });
}

test('مريض مينفعش يقرا medical profile مريض تاني', async () => {
  await seed();
  const db = env.authenticatedContext('pat1').firestore();
  await assertFails(getDoc(doc(db, 'medical_profiles/pat2')));
});

test('دكتور غير verified مينفعش يقرا medical profiles', async () => {
  await seed();
  const db = env.authenticatedContext('doc1').firestore();
  await assertFails(getDoc(doc(db, 'medical_profiles/pat2')));
});

test('مريض مينفعش يمسح record كتبها دكتور', async () => {
  await seed();
  const db = env.authenticatedContext('pat1').firestore();
  await assertFails(deleteDoc(doc(db, 'records/r1')));
});