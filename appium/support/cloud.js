// Helpers for specs that talk to the Supabase project compiled into the APK.
//
// Cloud specs are opt-in. They need:
//   * a cloud build:  flutter build apk --debug --dart-define-from-file=.env
//   * TEST_EMAIL / TEST_PASSWORD for an existing, email-confirmed test account
// and they skip themselves when either is missing. Never point them at an
// account with real data: they add and delete rows on it.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { adb } from './driver.js';
import { enterAsGuest, goTo, waitForDashboard } from './flows.js';
import { byLabel, byLabelContains, byLabelStarts, field } from './ui.js';

/** KEY=value pairs from a gitignored env file, or {} when it is absent. */
function readEnvFile(file) {
  if (!fs.existsSync(file)) return {};
  const values = {};
  for (const line of fs.readFileSync(file, 'utf8').split('\n')) {
    const match = line.match(/^\s*([A-Z_][A-Z0-9_]*)\s*=\s*(.*?)\s*$/);
    if (match) values[match[1]] = match[2].replace(/^['"]|['"]$/g, '');
  }
  return values;
}

// Shell exports win; otherwise appium/.env.test supplies the test account.
const testEnv = readEnvFile(
  path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '.env.test'),
);
export const TEST_EMAIL = process.env.TEST_EMAIL || testEnv.TEST_EMAIL;
export const TEST_PASSWORD = process.env.TEST_PASSWORD || testEnv.TEST_PASSWORD;
export const SYNC_TIMEOUT = Number(process.env.SYNC_TIMEOUT_MS || 90000);
const START_TIMEOUT = 90000;

/**
 * SIGNED_IN=1 runs the feature specs (01–09) signed in to the test account
 * instead of as a guest. Each spec first empties that account in the cloud,
 * so it must be a dedicated test account.
 */
export const SIGNED_IN = process.env.SIGNED_IN === '1';

/** Every table the app syncs, all scoped to the signed-in user by RLS. */
const CLOUD_TABLES = [
  'transactions',
  'category_budgets',
  'budgets',
  'recurring_rules',
  'goals',
  'categories',
  'accounts',
  'user_preferences',
];

/** Supabase URL and publishable key: env first, else the repo's .env. */
function supabaseConfig() {
  let url = process.env.SUPABASE_URL;
  let key = process.env.SUPABASE_ANON_KEY;
  if (!url || !key) {
    const here = path.dirname(fileURLToPath(import.meta.url));
    const envFile = path.resolve(here, '..', '..', '.env');
    for (const line of fs.readFileSync(envFile, 'utf8').split('\n')) {
      const match = line.match(/^\s*(SUPABASE_URL|SUPABASE_ANON_KEY)\s*=\s*(.*?)\s*$/);
      if (!match) continue;
      const value = match[2].replace(/^['"]|['"]$/g, '');
      if (match[1] === 'SUPABASE_URL') url ||= value;
      else key ||= value;
    }
  }
  if (!url || !key) throw new Error('SUPABASE_URL / SUPABASE_ANON_KEY not found');
  return { url: url.replace(/\/$/, ''), key };
}

/**
 * Deletes every synced row of the test account so a spec starts from a fresh
 * account. Runs as that user, so RLS limits it to the account's own rows.
 */
export async function resetCloudAccount() {
  if (!TEST_EMAIL || !TEST_PASSWORD) {
    throw new Error('SIGNED_IN=1 needs TEST_EMAIL and TEST_PASSWORD');
  }
  const { url, key } = supabaseConfig();
  const login = await fetch(`${url}/auth/v1/token?grant_type=password`, {
    method: 'POST',
    headers: { apikey: key, 'content-type': 'application/json' },
    body: JSON.stringify({ email: TEST_EMAIL, password: TEST_PASSWORD }),
  });
  if (!login.ok) throw new Error(`Test account sign-in failed (${login.status})`);
  const { access_token: token, user } = await login.json();
  for (const table of CLOUD_TABLES) {
    const res = await fetch(`${url}/rest/v1/${table}?user_id=eq.${user.id}`, {
      method: 'DELETE',
      headers: { apikey: key, Authorization: `Bearer ${token}` },
    });
    if (!res.ok) throw new Error(`Clearing ${table} failed (${res.status})`);
  }
}

/**
 * Enters the app from the first-run chooser: as a guest by default, or, with
 * SIGNED_IN=1, signed in to a freshly emptied test account.
 */
export async function enterApp(ui) {
  if (!SIGNED_IN) return enterAsGuest(ui);
  await resetCloudAccount();
  await signInFromChooser(ui);
  await waitForSynced(ui);
}

/** Unique, searchable note so cloud rows never collide between runs. */
export const runId = `${Date.now().toString(36)}`;

/**
 * Registers the opt-in gates. Call before useApp() so a skipped spec never
 * clears app data or opens a session.
 */
export function requireCloudCredentials() {
  before(function () {
    if (!TEST_EMAIL || !TEST_PASSWORD) this.skip();
  });
}

/** Call after useApp(): skips when the installed APK is guest-only. */
export function requireCloudBuild(app) {
  before(async function () {
    await app.ui.see('Choose How to Start', { timeout: START_TIMEOUT });
    if (await app.ui.exists(byLabelContains('Cloud is not configured'))) {
      this.skip();
    }
  });
}

export function setNetwork(enabled) {
  const state = enabled ? 'enable' : 'disable';
  adb('shell', 'svc', 'wifi', state);
  adb('shell', 'svc', 'data', state);
}

/** Fills and submits the Cloud Sign In form (already on that screen). */
export async function submitCredentials(ui, email, password, { signUp = false } = {}) {
  await ui.see('Cloud Sign In');
  if (signUp && !(await ui.exists(byLabel('Create an Account')))) {
    await ui.tapLabel('New Here? Create an Account');
  }
  await ui.type(field('Email'), email);
  await ui.type(field('Password'), password);
  await ui.hideKeyboard();
  await ui.tap(`${byLabel(signUp ? 'Create Account' : 'Sign In')}.clickable(true)`);
}

/** First-run chooser → Sign In (or Create Account) → form. */
export async function openAuthFromChooser(ui, { signUp = false } = {}) {
  await ui.see('Choose How to Start', { timeout: START_TIMEOUT });
  const choice = signUp ? 'Create Account' : 'Sign In';
  const confirm = signUp ? 'Yes, Create Account' : 'Yes, Sign In';
  await ui.tapUntil(byLabel(choice), byLabel(confirm));
  await ui.tapLabel(confirm);
  await ui.see('Cloud Sign In');
}

export async function signInFromChooser(ui, email = TEST_EMAIL, password = TEST_PASSWORD) {
  await openAuthFromChooser(ui);
  await submitCredentials(ui, email, password);
  await waitForDashboard(ui);
}

/** Guest → Settings → Sign In → guest-data warning → form → submit. */
export async function signInFromSettings(ui, email = TEST_EMAIL, password = TEST_PASSWORD) {
  await goTo(ui, 'Settings');
  await ui.seeContaining('Sign In to Enable Sync');
  await ui.tap(`${byLabel('Sign In')}.clickable(true)`);
  // Guests are warned that local rows are not uploaded automatically.
  await ui.see('Sign In With Guest Data');
  await ui.tap(`${byLabel('Sign In')}.clickable(true)`);
  await submitCredentials(ui, email, password);
}

export async function signOut(ui) {
  await goTo(ui, 'Settings');
  await ui.tap(`${byLabel('Sign Out')}.clickable(true)`);
  await ui.seeContaining('Sign In to Enable Sync', { timeout: 30000 });
}

/** Waits for the dashboard sync chip to read "✓ Synced". */
export async function waitForSynced(ui) {
  await goTo(ui, 'Dashboard');
  await ui.find(byLabelStarts('✓ Synced'), { timeout: SYNC_TIMEOUT });
}

/** Settings → Sync Now, then wait for Synced. */
export async function syncNow(ui) {
  await goTo(ui, 'Settings');
  await ui.tap(`${byLabel('Sync Now')}.clickable(true)`);
  await waitForSynced(ui);
}
