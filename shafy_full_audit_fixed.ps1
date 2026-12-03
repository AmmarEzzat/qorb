# SHAFY ONE-FILE AUDIT RUNNER
# Run from PowerShell. This file performs local Flutter checks and an optional,
# bounded, READ-ONLY Firestore smoke test. It does not change production data.
param(
    [string]$ProjectPath = "D:\projects\shafy",
    [switch]$SkipBuild,
    [switch]$SkipK6
)

$ErrorActionPreference = "Continue"
if (-not (Test-Path $ProjectPath)) {
    Write-Error "Project folder not found: $ProjectPath"
    exit 2
}

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$logPath = Join-Path $ProjectPath "shafy_full_audit_$timestamp.log"
$results = [System.Collections.Generic.List[object]]::new()
Start-Transcript -Path $logPath -Force | Out-Null

function Add-Result {
    param([string]$Name,[string]$Status,[int]$ExitCode=0,[string]$Details="")
    $script:results.Add([pscustomobject]@{
        Check=$Name; Status=$Status; ExitCode=$ExitCode; Details=$Details
    })
}

function Run-Command {
    param([string]$Name,[string]$Command,[string[]]$Arguments,[string]$Directory)
    Write-Host "`n========== $Name ==========" -ForegroundColor Cyan
    Push-Location $Directory
    try {
        & $Command @Arguments 2>&1
        $code = $LASTEXITCODE
        if ($null -eq $code) { $code = 0 }
        if ($code -eq 0) {
            Add-Result $Name "PASS" $code
            Write-Host "PASS" -ForegroundColor Green
        } else {
            Add-Result $Name "FAIL" $code "See transcript log."
            Write-Host "FAIL (exit code $code)" -ForegroundColor Red
        }
    } catch {
        Add-Result $Name "ERROR" 1 $_.Exception.Message
        Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    } finally { Pop-Location }
}

Write-Host "======================================================" -ForegroundColor Green
Write-Host " SHAFY ONE-FILE AUDIT" -ForegroundColor Green
Write-Host " Project: $ProjectPath"
Write-Host " Log:     $logPath"
Write-Host " Safety:  no production writes/deletes; k6 is read-only and bounded."
Write-Host "======================================================" -ForegroundColor Green

foreach ($tool in @("flutter","dart","node","npm","firebase","k6")) {
    if (Get-Command $tool -ErrorAction SilentlyContinue) {
        Add-Result "Tool available: $tool" "PASS"
    } else {
        Add-Result "Tool available: $tool" "WARN" 0 "Not installed or not on PATH."
    }
}

Run-Command "Flutter version" "flutter" @("--version") $ProjectPath
Run-Command "Dart version" "dart" @("--version") $ProjectPath
Run-Command "Flutter static analysis" "flutter" @("analyze") $ProjectPath
Run-Command "Existing Flutter tests" "flutter" @("test") $ProjectPath

if (-not $SkipBuild) {
    Run-Command "Android release APK build" "flutter" @("build","apk","--release") $ProjectPath
} else {
    Add-Result "Android release APK build" "SKIP" 0 "Skipped by parameter."
}

# Run existing Firestore Rules tests against the local Emulator only, if configured.
$rulesDir = Join-Path $ProjectPath "rules-test"
$rulesPackage = Join-Path $rulesDir "package.json"
$rulesConfig = Join-Path $rulesDir "firebase.json"
if ((Test-Path $rulesPackage) -and (Test-Path $rulesConfig) `
    -and (Get-Command "npm" -ErrorAction SilentlyContinue) `
    -and (Get-Command "firebase" -ErrorAction SilentlyContinue)) {
    $pkg = $null
    try { $pkg = Get-Content $rulesPackage -Raw | ConvertFrom-Json } catch {}
    if ($pkg -and $pkg.scripts -and $pkg.scripts.test) {
        Run-Command "Firestore Rules tests on local Emulator" "firebase" @(
            "emulators:exec","--only","firestore","npm test -- --runInBand"
        ) $rulesDir
    } else {
        Add-Result "Firestore Rules tests" "SKIP" 0 "No npm test script in rules-test/package.json."
    }
} else {
    Add-Result "Firestore Rules tests" "SKIP" 0 "Emulator config, npm, or Firebase CLI missing; production rules were not tested."
}

# Embedded k6 script: authenticated, read-only smoke test; no fixture writes.
if ($SkipK6) {
    Add-Result "Firestore k6 smoke test" "SKIP" 0 "Skipped by parameter."
} elseif (-not (Get-Command "k6" -ErrorAction SilentlyContinue)) {
    Add-Result "Firestore k6 smoke test" "SKIP" 0 "k6 not found on PATH."
} elseif (-not $env:FIREBASE_API_KEY -or -not $env:TEST_PASSWORD) {
    Add-Result "Firestore k6 smoke test" "SKIP" 0 "Set FIREBASE_API_KEY and TEST_PASSWORD environment variables first."
} else {
    $vus = 10
    if ($env:VUS) {
        try { $vus = [Math]::Max(1,[Math]::Min([int]$env:VUS,20)) } catch { $vus = 10 }
    }

    $k6Source = @'
import http from 'k6/http';
import { check } from 'k6';
import { Counter, Rate, Trend } from 'k6/metrics';
import exec from 'k6/execution';

const VUS = Math.max(1, Math.min(Number(__ENV.VUS || 10), 20));
const API_KEY = __ENV.FIREBASE_API_KEY;
const PASSWORD = __ENV.TEST_PASSWORD;
const PROJECT = 'shafy-7ed42';
const DOCS = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const SIGN_IN = `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${API_KEY}`;

export const options = {
  scenarios: { bounded_read_only: { executor: 'per-vu-iterations', vus: VUS, iterations: 1, maxDuration: '60s' } },
  thresholds: { firestore_duration: ['p(95)<1000'] },
};

const successCount = new Counter('firestore_success_count');
const deniedCount = new Counter('firestore_401_403_count');
const quotaCount = new Counter('firestore_429_count');
const failureCount = new Counter('firestore_other_failure_count');
const successRate = new Rate('firestore_success_rate');
const duration = new Trend('firestore_duration', true);

const accounts = [
  { email: 'ammar@gmail.com', role: 'patient' },
  { email: 'marzt088@gmail.com', role: 'doctor' },
  { email: 'karma@gmail.com', role: 'institutional_doctor' },
  { email: 'mareo@gmail.com', role: 'assistant' },
  { email: 'omelmasreyen@gmail.com', role: 'organization_admin' },
];

export function setup() {
  if (!API_KEY || !PASSWORD) throw new Error('FIREBASE_API_KEY and TEST_PASSWORD are required.');
  const sessions = {};
  for (const account of accounts) {
    const response = http.post(SIGN_IN, JSON.stringify({
      email: account.email, password: PASSWORD, returnSecureToken: true
    }), { headers: { 'Content-Type': 'application/json' }, timeout: '15s' });
    if (response.status !== 200) {
      throw new Error(`Authentication failed for role=${account.role}, HTTP ${response.status}; no load started.`);
    }
    const data = JSON.parse(response.body);
    if (!data.idToken || !data.localId) throw new Error(`Missing token for ${account.role}.`);
    sessions[account.role] = { token: data.idToken, uid: data.localId };
  }
  console.log(`Authenticated ${accounts.length} test accounts; running ${VUS} VUs, one iteration each.`);
  return sessions;
}

function read(url, session, label) {
  const response = http.get(url, {
    headers: { Authorization: `Bearer ${session.token}` },
    timeout: '15s',
    tags: { name: label },
  });
  const ok = response.status >= 200 && response.status < 300;
  duration.add(response.timings.duration);
  successRate.add(ok);
  if (ok) successCount.add(1);
  else if (response.status === 401 || response.status === 403) deniedCount.add(1);
  else if (response.status === 429) {
    quotaCount.add(1);
    console.error(`[QUOTA STOP] ${label}: HTTP 429. Aborting to protect quota.`);
    exec.test.abort('Firestore HTTP 429; stopping immediately.');
  } else failureCount.add(1);
  check(response, { [`${label} HTTP 2xx`]: () => ok });
  if (!ok && response.status !== 429) console.error(`[READ ERROR] ${label}: HTTP ${response.status}`);
  return response;
}

export default function(sessions) {
  // Rotate roles deterministically to guarantee coverage with small VU counts.
  const role = accounts[(__VU - 1) % accounts.length].role;
  const session = sessions[role];
  read(`${DOCS}/users/${encodeURIComponent(session.uid)}`, session, `${role}_own_profile`);
}

export function handleSummary(data) {
  const v = (name) => data.metrics[name]?.values || {};
  const report = [
    '========== SHAFY FIRESTORE READ-ONLY SMOKE TEST ==========',
    `Configured VUs: ${VUS}`,
    `Successful reads: ${v('firestore_success_count').count ?? 0}`,
    `401/403: ${v('firestore_401_403_count').count ?? 0}`,
    `429 quota errors: ${v('firestore_429_count').count ?? 0}`,
    `Other failures/timeouts: ${v('firestore_other_failure_count').count ?? 0}`,
    `Success rate: ${v('firestore_success_rate').rate !== undefined ? (v('firestore_success_rate').rate * 100).toFixed(2) + '%' : 'N/A'}`,
    `Average: ${(v('firestore_duration').avg ?? 0).toFixed(2)} ms`,
    `P95: ${(v('firestore_duration')['p(95)'] ?? 0).toFixed(2)} ms`,
    '=========================================================',
    ''
  ].join('\n');
  return { stdout: report };
}
'@

    $tempK6 = Join-Path $env:TEMP "shafy_embedded_readonly_smoke_$timestamp.js"
    $oldVus = $env:VUS
    try {
        Set-Content -Path $tempK6 -Value $k6Source -Encoding UTF8
        Write-Host "`n========== Firestore k6 read-only smoke test ==========" -ForegroundColor Cyan
        $env:VUS = "$vus"
        & k6 run $tempK6
        $code = $LASTEXITCODE
        if ($code -eq 0) { Add-Result "Firestore k6 smoke test" "PASS" 0 }
        else { Add-Result "Firestore k6 smoke test" "FAIL" $code "See transcript log." }
    } catch {
        Add-Result "Firestore k6 smoke test" "ERROR" 1 $_.Exception.Message
    } finally {
        if ($null -ne $oldVus) { $env:VUS = $oldVus } else { Remove-Item Env:VUS -ErrorAction SilentlyContinue }
        Remove-Item $tempK6 -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "`n==================== FINAL SUMMARY ====================" -ForegroundColor Yellow

