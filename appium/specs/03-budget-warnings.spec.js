import { enterApp } from '../support/cloud.js';
import { addTransaction, goTo } from '../support/flows.js';
import { useApp } from '../support/session.js';
import { byLabel, byLabelContains, field } from '../support/ui.js';

describe('Monthly budget and warnings', () => {
  const app = useApp({ fresh: true });

  before(async () => {
    await enterApp(app.ui);
  });

  async function openBudgets(ui) {
    await goTo(ui, 'Dashboard');
    await ui.tap(`${byLabel('Budgets')}.clickable(true)`);
    await ui.find(field('Budget Amount'));
  }

  it('saves a monthly budget', async () => {
    const { ui } = app;
    await openBudgets(ui);
    await ui.type(field('Budget Amount'), '1000');
    await ui.hideKeyboard();
    await ui.tapLabel('Save Budget');
    await ui.seeContaining('Budget Saved');
    await ui.seeContaining('Remaining ₹1,000.00');
    await ui.back();
  });

  it('warns at 75% of the budget', async () => {
    const { ui } = app;
    await addTransaction(ui, { amount: '760', note: 'Appium rent share' });
    await openBudgets(ui);
    await ui.seeContaining('You have used 75% of your');
    await ui.seeContaining('Remaining ₹240.00');
    await ui.back();
  });

  it('reports the overspend once the budget is exceeded', async () => {
    const { ui } = app;
    await addTransaction(ui, { amount: '365', note: 'Appium overspend' });
    await openBudgets(ui);
    await ui.seeContaining('Budget exceeded by ₹125.00');
    await ui.back();

    await goTo(ui, 'Dashboard');
    await ui.find(byLabelContains('Monthly Budget'));
  });
});
