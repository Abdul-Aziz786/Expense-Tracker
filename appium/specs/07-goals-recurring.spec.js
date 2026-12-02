import { enterApp } from '../support/cloud.js';
import {
  dismissKeyboardByTapping,
  openSettingsTile,
  submitSheet,
} from '../support/flows.js';
import { useApp } from '../support/session.js';
import { byLabel, byLabelContains, byLabelStartsLine, field } from '../support/ui.js';

describe('Savings goals and recurring rules', () => {
  const app = useApp({ fresh: true });

  before(async () => {
    await enterApp(app.ui);
  });

  describe('savings goals (§11)', () => {
    it('starts empty', async () => {
      const { ui } = app;
      await openSettingsTile(ui, 'Savings Goals');
      await ui.see('No Goals Yet');
    });

    it('creates a goal with target and saved amounts and shows progress', async () => {
      const { ui } = app;
      await ui.tapLabel('New Savings Goal');
      await ui.type(field('Goal Name'), 'Appium Laptop');
      await ui.type(field('Target'), '1500');
      await ui.type(field('Saved So Far'), '850');
      await submitSheet(ui, 'Save Goal', { title: 'New Savings Goal' });
      await ui.seeContaining('Appium Laptop');
      await ui.seeContaining('₹850.00 of ₹1,500.00 (56.7%)');
    });

    it('adding money updates progress', async () => {
      const { ui } = app;
      await ui.tap(`${byLabel('Add Money')}.clickable(true)`);
      await ui.see('Add to Goal');
      await ui.type(field('Amount ('), '150');
      await dismissKeyboardByTapping(ui, 'Add to Goal');
      await ui.tap(`${byLabel('Add')}.clickable(true)`);
      await ui.seeContaining('₹1,000.00 of ₹1,500.00 (66.7%)');
    });

    it('edits the goal name', async () => {
      const { ui } = app;
      await ui.tapLabel('Edit Goal');
      await ui.type(field('Goal Name'), 'Appium Gaming Laptop');
      await submitSheet(ui, 'Save Goal', { title: 'Edit Goal' });
      await ui.seeContaining('Appium Gaming Laptop');
    });

    it('deletes the goal', async () => {
      const { ui } = app;
      await ui.tap(`${byLabel('Delete')}.clickable(true)`);
      // A confirmation dialog may guard the delete.
      if (await ui.exists(byLabelContains('Delete Goal'), 3000)) {
        await ui.tap(`${byLabel('Delete')}.clickable(true)`);
      }
      await ui.see('No Goals Yet');
      await ui.back();
    });
  });

  describe('recurring rules (§10)', () => {
    const rule = byLabelStartsLine('Appium Netflix');

    it('starts empty', async () => {
      const { ui } = app;
      await openSettingsTile(ui, 'Recurring Rules');
      await ui.see('No Recurring Rules');
    });

    it('refuses an incomplete rule', async () => {
      const { ui } = app;
      await ui.tapLabel('New Recurring Transaction');
      await ui.tap(await ui.scrollTo(byLabel('Create Rule')));
      await ui.seeContaining('Fill in a name, amount, category and account');
    });

    it('creates a monthly rule', async () => {
      const { ui } = app;
      await ui.type(field('Name'), 'Appium Netflix');
      await ui.type(field('Amount ('), '15');
      await ui.seeContaining('Frequency\nMonthly');
      await submitSheet(ui, 'Create Rule', { title: 'New Recurring Transaction' });
      await ui.find(rule);
      await ui.seeContaining('₹15.00 • Monthly • Next:');
    });

    it('pauses and resumes the rule from its actions menu', async () => {
      const { ui } = app;
      await ui.tapLabel('Actions for Appium Netflix');
      await ui.tapLabel('Pause');
      await ui.tapLabel('Actions for Appium Netflix');
      await ui.see('Resume');
      await ui.tapLabel('Resume');
      await ui.tapLabel('Actions for Appium Netflix');
      await ui.see('Pause');
      await ui.back();
    });

    it('generating due transactions does not duplicate a future rule', async () => {
      const { ui } = app;
      await ui.tapLabel('Generate Due Transactions Now');
      await app.driver.pause(1500);
      await ui.find(rule);
    });

    it('deletes the rule', async () => {
      const { ui } = app;
      await ui.tapLabel('Actions for Appium Netflix');
      await ui.tapLabel('Delete');
      if (await ui.exists(byLabelContains('Delete Rule'), 3000)) {
        await ui.tap(`${byLabel('Delete')}.clickable(true)`);
      }
      await ui.see('No Recurring Rules');
      await ui.back();
    });
  });
});
