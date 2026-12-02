// Cloud sign-up (§20). Opt-in, and it creates a real user in the project.
//
//   TEST_SIGNUP_EMAIL='qa+{id}@your-domain.com' TEST_PASSWORD=... npx mocha specs/11-cloud-signup.spec.js
//
// `{id}` is replaced with a unique run id so every run registers a new
// address. Use a domain you own (plus-addressing keeps it to one inbox) and
// delete the test users from Supabase → Authentication afterwards.
//
// Projects with "Confirm email" on return no session for a new user; the app
// then asks the user to confirm instead of signing in. Both outcomes pass.
import assert from 'node:assert/strict';
import {
  TEST_EMAIL,
  TEST_PASSWORD,
  openAuthFromChooser,
  requireCloudBuild,
  runId,
  signOut,
  submitCredentials,
  waitForSynced,
} from '../support/cloud.js';
import { addTransaction, goTo, search, txRow, waitForDashboard } from '../support/flows.js';
import { useApp } from '../support/session.js';
import { byLabel, byLabelContains } from '../support/ui.js';

const template = process.env.TEST_SIGNUP_EMAIL;
const signupEmail = template?.includes('{id}') ? template.replace('{id}', runId) : undefined;

describe('Cloud sign-up (§20)', () => {
  before(function () {
    if (!signupEmail || !TEST_PASSWORD) this.skip();
  });
  const app = useApp({ fresh: true });
  requireCloudBuild(app);

  let signedIn = false;

  it('switches the form to Create Account mode', async () => {
    const { ui } = app;
    await openAuthFromChooser(ui, { signUp: true });
    await ui.see('Create an Account');
    await ui.see('Already Have an Account? Sign In');
  });

  it('rejects an address that is already registered', async function () {
    if (!TEST_EMAIL) this.skip();
    const { ui } = app;
    await submitCredentials(ui, TEST_EMAIL, TEST_PASSWORD, { signUp: true });
    // Supabase may either refuse the duplicate or, with confirmation on,
    // answer as if it were new (to avoid revealing registered emails).
    await ui.find(
      `${byLabelContains('already exists')}`,
      { timeout: 30000 },
    ).catch(() => ui.find(byLabelContains('Check your email'), { timeout: 5000 }));
    await ui.see('Cloud Sign In');
  });

  it('registers a new account', async () => {
    const { ui } = app;
    await submitCredentials(ui, signupEmail, TEST_PASSWORD, { signUp: true });

    const confirmMessage = byLabelContains('Check your email to confirm your address');
    for (let i = 0; i < 60 && !signedIn; i++) {
      if (await ui.exists(confirmMessage)) break;
      signedIn = await ui.exists(byLabelContains('Total Balance'));
      if (!signedIn) await app.driver.pause(1000);
    }
    if (!signedIn) {
      await ui.find(confirmMessage, { timeout: 1000 });
      await ui.see('Cloud Sign In');
    }
  });

  it('a confirmed-on-signup account syncs its first transaction', async function () {
    if (!signedIn) this.skip(); // Project requires email confirmation.
    const { ui } = app;
    await waitForDashboard(ui);
    await waitForSynced(ui);
    const note = `Appium signup ${runId}`;
    await addTransaction(ui, { amount: '1', note });
    await waitForSynced(ui);
    await goTo(ui, 'Transactions');
    await search(ui, note);
    await ui.find(txRow(note));
    await goTo(ui, 'Settings');
    await ui.seeContaining(`Cloud Account\n${signupEmail}`);
    await signOut(ui);
    assert.ok(await ui.exists(byLabel('Sign In')));
  });
});
