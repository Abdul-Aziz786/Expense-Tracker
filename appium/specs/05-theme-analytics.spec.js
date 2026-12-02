import { enterApp } from '../support/cloud.js';
import assert from 'node:assert/strict';
import { addTransaction, goTo, waitForDashboard } from '../support/flows.js';
import { restartApp, useApp } from '../support/session.js';
import { byLabel, byLabelContains } from '../support/ui.js';

async function isSelected(ui, label) {
  const el = await ui.find(byLabel(label));
  const [selected, checked] = await Promise.all([
    el.getAttribute('selected'),
    el.getAttribute('checked'),
  ]);
  return selected === 'true' || checked === 'true';
}

describe('Theme preference and analytics', () => {
  const app = useApp({ fresh: true });

  before(async () => {
    await enterApp(app.ui);
  });

  it('defaults to System Default and switches to Dark', async () => {
    const { ui } = app;
    await goTo(ui, 'Settings');
    assert.equal(await isSelected(ui, 'System Default'), true);
    await ui.tapLabel('Dark');
    await app.driver.pause(500);
    assert.equal(await isSelected(ui, 'Dark'), true);
    assert.equal(await isSelected(ui, 'System Default'), false);
  });

  it('keeps Dark after the app restarts', async () => {
    const { driver, ui } = app;
    await restartApp(driver);
    await waitForDashboard(ui);
    await goTo(ui, 'Settings');
    assert.equal(await isSelected(ui, 'Dark'), true);
    await ui.tapLabel('Light');
    await driver.pause(500);
    assert.equal(await isSelected(ui, 'Light'), true);
  });

  it('analytics reflects real transactions across every period', async () => {
    const { ui } = app;
    await addTransaction(ui, { type: 'Income', amount: '1000', note: 'Appium pay' });
    await addTransaction(ui, { amount: '250', note: 'Appium food' });

    await goTo(ui, 'Analytics');
    for (const period of ['Week', 'Month', '3 Months', 'Year']) {
      await ui.tapLabel(period);
      await ui.seeContaining('Income\n₹1,000.00');
      await ui.seeContaining('Expenses\n₹250.00');
      await ui.seeContaining('Net Savings\n₹750.00');
      await ui.seeContaining('Savings Rate\n75');
    }
    await ui.find(byLabelContains('Spending by Category'));
    assert.equal(await ui.exists(byLabelContains('No Expenses')), false);
  });
});
