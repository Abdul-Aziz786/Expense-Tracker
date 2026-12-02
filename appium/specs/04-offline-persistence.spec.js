import { enterApp } from '../support/cloud.js';
// The spec's required offline test: with networking off, add/edit/delete,
// force-close, reopen and confirm every change persisted.
import { adb } from '../support/driver.js';
import {
  addTransaction,
  goTo,
  saveTransactionForm,
  txRow,
  waitForDashboard,
} from '../support/flows.js';
import { restartApp, useApp } from '../support/session.js';
import { byLabel, field } from '../support/ui.js';

function setNetwork(enabled) {
  const state = enabled ? 'enable' : 'disable';
  adb('shell', 'svc', 'wifi', state);
  adb('shell', 'svc', 'data', state);
}

describe('Offline-first persistence', () => {
  const app = useApp({ fresh: true });

  before(async () => {
    await enterApp(app.ui);
    // Seed two rows while online so the offline run has existing data.
    await addTransaction(app.ui, { amount: '40', note: 'Appium keep' });
    await addTransaction(app.ui, { amount: '15', note: 'Appium remove' });
    setNetwork(false);
  });

  after(() => setNetwork(true));

  it('shows existing transactions with networking disabled', async () => {
    const { ui } = app;
    await goTo(ui, 'Transactions');
    await ui.find(txRow('Appium keep'));
    await ui.find(txRow('Appium remove'));
  });

  it('adds, edits and deletes while offline', async () => {
    const { ui } = app;
    await addTransaction(ui, { amount: '9.99', note: 'Appium offline add' });
    await goTo(ui, 'Transactions');
    await ui.find(txRow('Appium offline add'));

    await ui.swipeUntil(txRow('Appium keep'), 'right', byLabel('Edit Transaction'));
    await ui.type(field('Note'), 'Appium kept offline');
    await ui.hideKeyboard();
    await saveTransactionForm(ui);
    await ui.gone(byLabel('Edit Transaction'));
    await ui.find(txRow('Appium kept offline'));

    await ui.swipeUntil(txRow('Appium remove'), 'left', byLabel('Delete Transaction?'));
    await ui.tapLabel('Delete');
    await ui.gone(txRow('Appium remove'));
  });

  it('keeps every offline change after a force-close and relaunch', async () => {
    const { driver, ui } = app;
    await restartApp(driver);
    await waitForDashboard(ui);

    await goTo(ui, 'Transactions');
    await ui.find(txRow('Appium offline add'));
    await ui.find(txRow('Appium kept offline'));
    await ui.gone(txRow('Appium remove'), { timeout: 3000 });
  });

  it('still works after networking is restored', async () => {
    const { ui } = app;
    setNetwork(true);
    await addTransaction(ui, { amount: '1', note: 'Appium back online' });
    await goTo(ui, 'Transactions');
    await ui.find(txRow('Appium back online'));
  });
});
