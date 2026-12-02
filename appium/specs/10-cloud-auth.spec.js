// Cloud authentication (§20). Opt-in: see support/cloud.js.
import assert from 'node:assert/strict';
import {
  TEST_EMAIL,
  TEST_PASSWORD,
  openAuthFromChooser,
  requireCloudBuild,
  requireCloudCredentials,
  runId,
  signInFromSettings,
  signOut,
  submitCredentials,
  syncNow,
  waitForSynced,
} from '../support/cloud.js';
import {
  addTransaction,
  deleteRow,
  goTo,
  search,
  txRow,
  waitForDashboard,
} from '../support/flows.js';
import { restartApp, useApp } from '../support/session.js';
import { byLabel, byLabelContains } from '../support/ui.js';

describe('Cloud authentication (§20)', () => {
  // Chooser and form-validation tests need only a cloud build; everything
  // that sends credentials is gated on TEST_EMAIL / TEST_PASSWORD below.
  const app = useApp({ fresh: true });
  requireCloudBuild(app);

  describe('first-run chooser', () => {
    it('offers Sign In, Create Account and Guest with cloud available', async () => {
      const { ui } = app;
      await ui.see('Sign In');
      await ui.see('Create Account');
      await ui.see('Continue as Guest (Local Only)');
      assert.equal(await ui.exists(byLabelContains('Cloud is not configured')), false);
    });

    it('Cancel on the sign-in confirmation keeps the chooser', async () => {
      const { ui } = app;
      await ui.tapUntil(byLabel('Sign In'), byLabel('Yes, Sign In'));
      await ui.see('Sign In to Your Cloud Account?');
      await ui.tapLabel('Cancel');
      await ui.gone(byLabel('Yes, Sign In'));
      await ui.see('Choose How to Start');
    });
  });

  describe('sign-in form', () => {
    it('validates email and password before contacting the cloud', async () => {
      const { ui } = app;
      await openAuthFromChooser(ui);
      await ui.tap(`${byLabel('Sign In')}.clickable(true)`);
      await ui.see('Enter a valid email');
      await ui.see('Use at least 6 characters');
    });

    it('toggles between Sign In and Create Account and back to guest', async () => {
      const { ui } = app;
      await ui.tapLabel('New Here? Create an Account');
      await ui.see('Create an Account');
      await ui.tapLabel('Already Have an Account? Sign In');
      await ui.see('Welcome Back');
      await ui.tap(await ui.scrollTo(byLabel('Continue as Guest (Local Only)')));
      await ui.see('Choose How to Start');
    });
  });

  describe('with a test account', () => {
    requireCloudCredentials();

    it('rejects a wrong password with a readable message', async () => {
      const { ui } = app;
      await openAuthFromChooser(ui);
      await submitCredentials(ui, TEST_EMAIL, `${TEST_PASSWORD}-wrong`);
      await ui.seeContaining('Email or password is incorrect', { timeout: 30000 });
      await ui.see('Cloud Sign In');
    });

    it('signs in and reaches a synced dashboard', async () => {
      const { ui } = app;
      await submitCredentials(ui, TEST_EMAIL, TEST_PASSWORD);
      await waitForDashboard(ui);
      await waitForSynced(ui);
      await goTo(ui, 'Settings');
      await ui.seeContaining(`Cloud Account\n${TEST_EMAIL}`);
      await ui.see('Sign Out');
    });

    it('stays signed in after the app restarts', async () => {
      const { driver, ui } = app;
      await restartApp(driver);
      await waitForDashboard(ui);
      assert.equal(await ui.exists(byLabel('Choose How to Start')), false);
      await waitForSynced(ui);
    });
  });

  describe('sign-out', () => {
    requireCloudCredentials();

    it('returns to guest mode without the first-run chooser', async () => {
      const { ui } = app;
      await signOut(ui);
      await ui.see('Sign In');
      await goTo(ui, 'Dashboard');
      await ui.find(byLabel('Local Only'));
    });

    it('stays a guest after a restart', async () => {
      const { driver, ui } = app;
      await restartApp(driver);
      await waitForDashboard(ui);
      assert.equal(await ui.exists(byLabel('Choose How to Start')), false);
      await ui.find(byLabel('Local Only'));
    });
  });

  describe('guest data hand-off', () => {
    requireCloudCredentials();
    const keptNote = `Appium guest kept ${runId}`;
    const syncedNote = `Appium guest synced ${runId}`;

    it('"Not Now" keeps guest rows on this device only', async () => {
      const { ui } = app;
      await addTransaction(ui, { amount: '4', note: keptNote });
      await signInFromSettings(ui);
      await ui.see('Sync Guest Data?', { timeout: 60000 });
      await ui.tapLabel('Not Now');
      await ui.seeContaining('Guest Data Kept On This Device');
      await waitForSynced(ui);

      await goTo(ui, 'Transactions');
      await search(ui, keptNote);
      await ui.see('Nothing Here Yet');
    });

    it('signing out brings the kept guest rows back', async () => {
      const { ui } = app;
      await signOut(ui);
      await goTo(ui, 'Transactions');
      await search(ui, keptNote);
      await ui.find(txRow(keptNote));
    });

    it('"Sync Now" uploads guest rows to the account', async () => {
      const { ui } = app;
      await addTransaction(ui, { amount: '5', note: syncedNote });
      await signInFromSettings(ui);
      await ui.see('Sync Guest Data?', { timeout: 60000 });
      await ui.tapLabel('Sync Now');
      await ui.seeContaining('Guest Data Queued For Sync');
      await waitForSynced(ui);

      await goTo(ui, 'Transactions');
      await search(ui, `Appium guest`);
      await ui.find(txRow(syncedNote));
      await ui.find(txRow(keptNote));
    });

    it('cleans up: deletes the uploaded rows and syncs the deletion', async () => {
      const { ui } = app;
      for (const note of [syncedNote, keptNote]) await deleteRow(ui, note);
      await syncNow(ui);
      await signOut(ui);
    });
  });
});
