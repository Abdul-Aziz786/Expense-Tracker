import { enterApp } from '../support/cloud.js';
import {
  addTransaction,
  clearSearch,
  goTo,
  saveTransactionForm,
  search,
  txRow,
} from '../support/flows.js';
import { useApp } from '../support/session.js';
import { byLabel, byLabelContains, field } from '../support/ui.js';

describe('Transactions: create, view, search, edit, delete', () => {
  const app = useApp({ fresh: true });

  before(async () => {
    await enterApp(app.ui);
  });

  it('adds an income and an expense and updates the dashboard totals', async () => {
    const { ui } = app;
    await addTransaction(ui, {
      type: 'Income',
      amount: '2500',
      note: 'Appium salary',
    });
    await addTransaction(ui, {
      type: 'Expense',
      amount: '120.50',
      note: 'Appium groceries',
    });

    await goTo(ui, 'Dashboard');
    await ui.seeContaining('Total Income\n₹2,500.00');
    await ui.seeContaining('Total Expenses\n₹120.50');
    await ui.seeContaining('Total Balance\n₹2,379.50');
  });

  it('lists both transactions in history', async () => {
    const { ui } = app;
    await goTo(ui, 'Transactions');
    await ui.find(txRow('Appium salary'));
    await ui.find(txRow('Appium groceries'));
  });

  it('searches by note and clears the search', async () => {
    const { ui } = app;
    await search(ui, 'groceries');
    await ui.find(txRow('Appium groceries'));
    await ui.gone(txRow('Appium salary'));

    await clearSearch(ui);
    await ui.find(txRow('Appium salary'));
  });

  it('swiping right opens the editor and saved changes appear', async () => {
    const { ui } = app;
    await ui.swipeUntil(txRow('Appium groceries'), 'right', byLabel('Edit Transaction'));

    await ui.type(field('Amount ('), '80');
    await ui.type(field('Note'), 'Appium groceries edited');
    await ui.hideKeyboard();
    await saveTransactionForm(ui);
    await ui.gone(byLabel('Edit Transaction'));

    await ui.find(txRow('Appium groceries edited'));
    await goTo(ui, 'Dashboard');
    await ui.seeContaining('Total Expenses\n₹80.00');
    await ui.seeContaining('Total Balance\n₹2,420.00');
  });

  it('swiping left asks for confirmation and Cancel keeps the row', async () => {
    const { ui } = app;
    await goTo(ui, 'Transactions');
    await ui.swipeUntil(txRow('Appium groceries edited'), 'left', byLabel('Delete Transaction?'));
    await ui.tapLabel('Cancel');
    await ui.gone(byLabel('Delete Transaction?'));
    await ui.find(txRow('Appium groceries edited'));
  });

  it('deleting offers Undo, which restores the row', async () => {
    const { ui } = app;
    await ui.swipeUntil(txRow('Appium groceries edited'), 'left', byLabel('Delete Transaction?'));
    await ui.tapLabel('Delete');
    await ui.gone(txRow('Appium groceries edited'));
    await ui.tap(byLabelContains('Undo'));
    await ui.find(txRow('Appium groceries edited'));
  });

  it('a confirmed delete removes the row and updates totals', async () => {
    const { ui } = app;
    await ui.swipeUntil(txRow('Appium groceries edited'), 'left', byLabel('Delete Transaction?'));
    await ui.tapLabel('Delete');
    await ui.gone(txRow('Appium groceries edited'));

    await goTo(ui, 'Dashboard');
    await ui.seeContaining('Total Expenses\n₹0.00');
    await ui.seeContaining('Total Balance\n₹2,500.00');
  });
});
