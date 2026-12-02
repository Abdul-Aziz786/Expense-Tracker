import { enterApp } from '../support/cloud.js';
import {
  addTransaction,
  dismissKeyboardByTapping,
  goTo,
  openNewTransaction,
  openSettingsTile,
  submitSheet,
} from '../support/flows.js';
import { useApp } from '../support/session.js';
import { byLabel, byLabelContains, byLabelStartsLine, field } from '../support/ui.js';

describe('Accounts, wallets and custom categories', () => {
  const app = useApp({ fresh: true });

  before(async () => {
    await enterApp(app.ui);
  });

  describe('accounts (§9)', () => {
    it('lists the five default accounts and a combined balance', async () => {
      const { ui } = app;
      await openSettingsTile(ui, 'Accounts & Wallets');
      await ui.seeContaining('Combined Balance\n₹0.00');
      for (const name of [
        'Cash',
        'Bank Account',
        'Credit Card',
        'Wallet',
        'Savings Account',
      ]) {
        await ui.scrollTo(byLabelStartsLine(name));
      }
    });

    it('adds a new account', async () => {
      const { ui } = app;
      await ui.tapLabel('Add Account');
      await ui.type(field('Account Name'), 'Appium Wallet');
      await submitSheet(ui, 'Save Account', { title: 'Add Account' });
      await ui.scrollTo(byLabelStartsLine('Appium Wallet'));
    });

    it('per-account and combined balances follow transactions', async () => {
      const { ui } = app;
      await ui.back();
      await addTransaction(ui, { type: 'Income', amount: '500', note: 'Appium cash in' });
      await addTransaction(ui, { amount: '200', note: 'Appium cash out' });
      await openSettingsTile(ui, 'Accounts & Wallets');
      await ui.seeContaining('Combined Balance\n₹300.00');
      // New transactions go to the default account (Cash) even though
      // "Appium Wallet" sorts first by name.
      await ui.find(byLabelContains('Cash\nCash • INR\n₹300.00'));
      await ui.find(byLabelContains('Appium Wallet\nCash • INR\n₹0.00'));
    });

    it('renames and then removes the new account', async () => {
      const { ui } = app;
      await ui.tap(await ui.scrollTo(byLabelStartsLine('Appium Wallet')));
      await ui.see('Edit Account');
      await ui.type(field('Account Name'), 'Appium Travel Wallet');
      await submitSheet(ui, 'Save Account', { title: 'Edit Account' });
      await ui.scrollTo(byLabelStartsLine('Appium Travel Wallet'));

      await ui.tap(byLabelStartsLine('Appium Travel Wallet'));
      await ui.tap(await ui.scrollTo(byLabel('Remove Account')));
      // Removal is confirmed in a dialog; its confirm button is the
      // destructive action.
      if (await ui.exists(byLabel('Remove'), 3000)) await ui.tapLabel('Remove');
      await ui.gone(byLabelStartsLine('Appium Travel Wallet'));
      await ui.back();
    });
  });

  describe('custom categories (§22)', () => {
    it('creates an expense category that appears in the transaction form', async () => {
      const { ui } = app;
      await openSettingsTile(ui, 'Custom Categories');
      await ui.tapLabel('New Category');
      await ui.type(field('Name'), 'Appium Pets');
      await submitSheet(ui, 'Save Category', { title: 'New Category' });
      await ui.scrollTo(byLabelStartsLine('Appium Pets'));
      await ui.back();

      await openNewTransaction(ui);
      await ui.tap(byLabelContains('Category\n'));
      await ui.scrollTo(byLabel('Appium Pets'));
      await ui.back();
      await ui.hideKeyboard();
      await ui.back();
    });

    it('renames and archives the category, hiding it from new transactions', async () => {
      const { ui } = app;
      await openSettingsTile(ui, 'Custom Categories');
      await ui.tap(await ui.scrollTo(byLabelStartsLine('Appium Pets')));
      await ui.type(field('Name'), 'Appium Pet Care');
      await dismissKeyboardByTapping(ui, 'Edit Appium Pets');
      await ui.tap(byLabelContains('Archived\nHidden from new transactions'));
      await submitSheet(ui, 'Save Category');
      await ui.find(await ui.scrollTo(byLabelStartsLine('Appium Pet Care')));
      // The Archived chip is its own element beside the tile.
      await ui.see('Archived');
      await ui.back();

      await openNewTransaction(ui);
      await ui.tap(byLabelContains('Category\n'));
      await ui.see('Food');
      await ui.gone(byLabel('Appium Pet Care'), { timeout: 3000 });
      await ui.back();
      await ui.hideKeyboard();
      await ui.back();
      await goTo(ui, 'Dashboard');
    });
  });
});
