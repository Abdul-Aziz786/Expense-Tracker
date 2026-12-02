// Captures every app screen into ../../screenshots for the README.
//
//   cd appium && node tools/screenshots.js
//
// Clears app data, enters as a guest (no cloud login), adds realistic sample
// data, then saves one PNG per screen. The emulator's status bar is put in
// demo mode (fixed clock, full battery, no notifications) for clean shots.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { adb, startSession } from '../support/driver.js';
import {
  enterAsGuest,
  formTitle,
  goTo,
  openNewTransaction,
  openSettingsTile,
  saveTransactionForm,
  submitSheet,
} from '../support/flows.js';
import { Ui, byLabel, byLabelContains, byLabelStartsLine, field } from '../support/ui.js';

const out = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..', 'screenshots');
fs.mkdirSync(out, { recursive: true });
for (const file of fs.readdirSync(out)) {
  if (file.endsWith('.png')) fs.unlinkSync(path.join(out, file));
}

const sample = [
  { type: 'Income', category: 'Salary', amount: '52000', note: 'Monthly salary' },
  { type: 'Income', category: 'Freelance', amount: '12500', note: 'Logo design project' },
  { category: 'Rent', amount: '15000', note: 'Apartment rent' },
  { category: 'Shopping', amount: '2499', note: 'Wireless headphones' },
  { category: 'Bills', amount: '1840', note: 'Electricity bill' },
  { category: 'Travel', amount: '1350', note: 'Cab to airport' },
  { category: 'Health', amount: '920', note: 'Pharmacy' },
  { category: 'Subscription', amount: '649', note: 'Netflix' },
  { category: 'Food', amount: '640', note: 'Lunch with team' },
  { category: 'Food', amount: '380', note: 'Groceries' },
];

function demoStatusBar(enter) {
  const demo = (...args) =>
    adb('shell', 'am', 'broadcast', '-a', 'com.android.systemui.demo', ...args);
  if (!enter) return demo('-e', 'command', 'exit');
  adb('shell', 'settings', 'put', 'global', 'sysui_demo_allowed', '1');
  demo('-e', 'command', 'enter');
  demo('-e', 'command', 'clock', '-e', 'hhmm', '0941');
  demo('-e', 'command', 'battery', '-e', 'level', '100', '-e', 'plugged', 'false');
  demo('-e', 'command', 'network', '-e', 'wifi', 'show', '-e', 'level', '4');
  demo('-e', 'command', 'notifications', '-e', 'visible', 'false');
}

const driver = await startSession({ fresh: true });
const ui = new Ui(driver);
let count = 0;

async function shot(name) {
  await ui.hideKeyboard();
  await driver.pause(1500); // let animations and charts settle
  count += 1;
  const file = `${String(count).padStart(2, '0')}-${name}.png`;
  await driver.saveScreenshot(path.join(out, file));
  console.log(`saved ${file}`);
}

async function scroll(direction, times = 1) {
  const { width, height } = await driver.getWindowSize();
  for (let i = 0; i < times; i++) {
    await driver.execute('mobile: scrollGesture', {
      left: width * 0.1,
      top: height * 0.25,
      width: width * 0.8,
      height: height * 0.5,
      direction,
      percent: 0.9,
    });
  }
}

async function addSample({ type, category, amount, note }) {
  await openNewTransaction(ui);
  if (type) await ui.tapLabel(type);
  await ui.tap(byLabelContains('Category\n'));
  await ui.tap(await ui.scrollTo(byLabel(category)));
  await ui.type(field('Amount ('), amount);
  await ui.type(field('Note'), note);
  await ui.hideKeyboard();
  await saveTransactionForm(ui);
  await ui.gone(formTitle());
}

try {
  demoStatusBar(true);

  // First run and sign-in, before choosing guest mode.
  await ui.see('Choose How to Start', { timeout: 90000 });
  await shot('welcome');
  await ui.tapUntil(byLabel('Sign In'), byLabel('Yes, Sign In'));
  await ui.tapLabel('Yes, Sign In');
  await ui.see('Cloud Sign In');
  await shot('sign-in');
  await ui.tap(await ui.scrollTo(byLabel('Continue as Guest (Local Only)')));
  await enterAsGuest(ui);

  for (const item of sample) await addSample(item);

  // Monthly budget, a savings goal and a recurring rule.
  await goTo(ui, 'Dashboard');
  await ui.tap(`${byLabel('Budgets')}.clickable(true)`);
  await ui.type(field('Budget Amount'), '30000');
  await ui.hideKeyboard();
  await ui.tapLabel('Save Budget');
  await ui.seeContaining('Budget Saved');
  // Reopen so the "Budget Saved" toast does not cover the category list.
  await ui.back();
  await ui.tap(`${byLabel('Budgets')}.clickable(true)`);
  await ui.find(field('Budget Amount'));
  await shot('budgets');
  await ui.back();

  await openSettingsTile(ui, 'Savings Goals');
  await ui.tapLabel('New Savings Goal');
  await ui.type(field('Goal Name'), 'New Laptop');
  await ui.type(field('Target'), '80000');
  await ui.type(field('Saved So Far'), '35000');
  await submitSheet(ui, 'Save Goal', { title: 'New Savings Goal' });
  await ui.seeContaining('New Laptop');
  await shot('savings-goals');
  await ui.back();

  await openSettingsTile(ui, 'Recurring Rules');
  await ui.tapLabel('New Recurring Transaction');
  await ui.type(field('Name'), 'Netflix');
  await ui.type(field('Amount ('), '649');
  await submitSheet(ui, 'Create Rule', { title: 'New Recurring Transaction' });
  await ui.find(byLabelStartsLine('Netflix'));
  await shot('recurring');
  await ui.back();

  // Main tabs.
  await goTo(ui, 'Dashboard');
  await shot('dashboard');
  await scroll('down');
  await shot('dashboard-insights');

  await goTo(ui, 'Transactions');
  await shot('transactions');
  await ui.tap(`${byLabel('Filters')}.clickable(true)`);
  await ui.see('Apply Filters');
  await shot('filters');
  await ui.back();

  await openNewTransaction(ui);
  await shot('add-transaction');
  await ui.back();

  await goTo(ui, 'Analytics');
  await shot('analytics');
  await scroll('down', 3);
  await shot('analytics-trends');

  // Settings and the screens it opens.
  await openSettingsTile(ui, 'Accounts & Wallets');
  await shot('accounts');
  await ui.back();

  await openSettingsTile(ui, 'Custom Categories');
  await shot('categories');
  await ui.back();

  await openSettingsTile(ui, 'Backup & Export');
  await shot('backup-export');
  await ui.tap(byLabelStartsLine('Export JSON Backup'));
  await ui.see('Export Ready', { timeout: 30000 });
  await shot('export-ready');
  await ui.tap(`${byLabel('Done')}.clickable(true)`);
  await ui.back();

  // Settings keeps its scroll position; return to the top first.
  await goTo(ui, 'Settings');
  const dark = await ui.scrollTo(byLabel('Dark'), { direction: 'down' });
  await shot('settings');

  // Dark theme.
  await dark.click();
  await goTo(ui, 'Dashboard');
  await scroll('up', 3);
  await shot('dashboard-dark');
  await goTo(ui, 'Analytics');
  await scroll('up', 3);
  await shot('analytics-dark');
} finally {
  demoStatusBar(false);
  await driver.deleteSession();
}
console.log(`\n${count} screenshots in ${out}`);
