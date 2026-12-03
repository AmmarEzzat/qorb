#!/usr/bin/env node
'use strict';

/**
 * Qorb – secure admin / staff provisioning.
 *
 * Run it ONLY from your own machine. The password is typed into the terminal
 * (hidden), is never stored in a file, and never appears in the app code.
 *
 *   node create-admin.js --email you@yourdomain.com                 # new super admin
 *   node create-admin.js --email a@b.com --role finance             # new staff (sales|support|finance)
 *   node create-admin.js --email a@b.com --role support --allow-existing
 *   node create-admin.js --email a@b.com --revoke                   # remove all dashboard access
 *   node create-admin.js --email a@b.com --revoke --disable         # ...and disable the login too
 *   node create-admin.js --email you@yourdomain.com --project shafy-7ed42
 *
 * Credentials (pick ONE, no key file in the repo):
 *   A) gcloud auth application-default login      (recommended, no key file at all)
 *   B) set GOOGLE_APPLICATION_CREDENTIALS to a service-account JSON kept OUTSIDE
 *      the project folder; delete the key from the Firebase console after use.
 */

const admin = require('firebase-admin');
const readline = require('readline');

const STAFF_ROLES = ['sales', 'support', 'finance'];
const DEFAULT_PROJECT = 'shafy-7ed42';
const MIN_PASSWORD_LENGTH = 12;

function parseArgs(argv) {
  const out = { flags: new Set() };
  for (let i = 2; i < argv.length; i++) {
    const a = argv[i];
    if (!a.startsWith('--')) continue;
    const key = a.slice(2);
    if (['email', 'role', 'project'].includes(key)) out[key] = argv[++i];
    else out.flags.add(key);
  }
  return out;
}

function fail(message) {
  console.error(`\n✗ ${message}\n`);
  process.exit(1);
}

function ask(question) {
  return new Promise((resolve) => {
    const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
    rl.question(question, (answer) => {
      rl.close();
      resolve(answer.trim());
    });
  });
}

function askHidden(question) {
  return new Promise((resolve) => {
    const rl = readline.createInterface({
      input: process.stdin,
      output: process.stdout,
      terminal: true,
    });
    rl.stdoutMuted = false;
    rl._writeToOutput = function (s) {
      if (!rl.stdoutMuted || s === '\r\n' || s === '\n') rl.output.write(s);
      else rl.output.write('*');
    };
    rl.question(question, (answer) => {
      rl.close();
      resolve(answer);
    });
    rl.stdoutMuted = true;
  });
}

function checkPassword(pw) {
  if (pw.length < MIN_PASSWORD_LENGTH) {
    return `Password must be at least ${MIN_PASSWORD_LENGTH} characters.`;
  }
  const classes = [/[a-z]/, /[A-Z]/, /\d/, /[^A-Za-z0-9]/].filter((r) => r.test(pw)).length;
  if (classes < 3) {
    return 'Use at least 3 of: lowercase, uppercase, digits, symbols.';
  }
  if (/password|admin|qorb|123456/i.test(pw)) {
    return 'Password contains a guessable word.';
  }
  return null;
}

async function main() {
  const args = parseArgs(process.argv);
  const email = (args.email || '').trim().toLowerCase();
  const role = args.role;
  const revoke = args.flags.has('revoke');
  const allowExisting = args.flags.has('allow-existing');
  const project = args.project || process.env.GCLOUD_PROJECT || DEFAULT_PROJECT;

  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
    fail('Pass a valid --email.');
  }
  if (role && !STAFF_ROLES.includes(role)) {
    fail(`--role must be one of: ${STAFF_ROLES.join(', ')} (omit it for a super admin).`);
  }

  admin.initializeApp({ projectId: project });
  const auth = admin.auth();

  let user = null;
  try {
    user = await auth.getUserByEmail(email);
  } catch (e) {
    if (e.code !== 'auth/user-not-found') throw e;
  }

  // ───────────── revoke ─────────────
  if (revoke) {
    if (!user) fail(`No user with email ${email} in project ${project}.`);
    console.log(`Project: ${project}\nUser:    ${email} (${user.uid})`);
    console.log('Current claims:', JSON.stringify(user.customClaims || {}));
    if ((await ask('Type YES to remove ALL dashboard access: ')) !== 'YES') fail('Cancelled.');
    await auth.setCustomUserClaims(user.uid, null);
    await auth.revokeRefreshTokens(user.uid);
    if (args.flags.has('disable')) await auth.updateUser(user.uid, { disabled: true });
    console.log('\n✓ Access removed. An already-issued ID token can stay valid for up to 1 hour.');
    return;
  }

  // ───────────── create / grant ─────────────
  const claims = role ? { staffRole: role } : { admin: true };
  const label = role ? `staff (${role})` : 'SUPER ADMIN';

  if (user && !allowExisting) {
    fail(
      `${email} already exists. It may be a doctor/patient account from the app.\n` +
        '  Dashboard accounts should be separate. Use another email, or pass --allow-existing\n' +
        '  if you are sure.'
    );
  }

  console.log(`Project: ${project}\nEmail:   ${email}\nAccess:  ${label}`);
  if (user) console.log('Existing user – password will NOT be changed.');
  if ((await ask('Type YES to continue: ')) !== 'YES') fail('Cancelled.');

  if (!user) {
    let password;
    for (;;) {
      password = await askHidden('New password: ');
      const problem = checkPassword(password);
      if (problem) {
        console.log(`  ${problem}`);
        continue;
      }
      const again = await askHidden('Repeat password: ');
      if (again !== password) {
        console.log('  Passwords do not match.');
        continue;
      }
      break;
    }
    user = await auth.createUser({
      email,
      password,
      emailVerified: true,
      displayName: role ? `Qorb staff (${role})` : 'Qorb admin',
    });
    password = null;
  }

  const previous = user.customClaims || {};
  await auth.setCustomUserClaims(user.uid, claims); // replaces all previous claims
  await auth.revokeRefreshTokens(user.uid);

  console.log(`\n✓ Done: ${email} (${user.uid})`);
  console.log('  previous claims:', JSON.stringify(previous));
  console.log('  new claims:     ', JSON.stringify(claims));
  console.log('  Sign out and sign in again in the dashboard so the new token is issued.');
}

main().catch((e) => {
  console.error('\n✗ Failed:', e.message || e);
  process.exit(1);
});
