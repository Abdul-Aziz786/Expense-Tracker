import { enterApp } from '../support/cloud.js';
import assert from 'node:assert/strict';
import { adb } from '../support/driver.js';
import {
  addTransaction,
  goTo,
  openSettingsTile,
  txRow,
} from '../support/flows.js';
import { useApp } from '../support/session.js';
import { byLabel, byLabelStarts, byLabelStartsLine } from '../support/ui.js';

const EXPORT_DIR = '/sdcard/Download/Expense Manager';

function listExports() {
  try {
    return adb('shell', 'ls', `"${EXPORT_DIR}"`)
      .split('\n')
      .map((s) => s.trim())
      .filter(Boolean);
  } catch {
    return [];
  }
}

const readExport = (name) => adb('shell', 'cat', `"${EXPORT_DIR}/${name}"`);

/** The file this spec's export produced: present now, absent before. */
function newExport(before, extension) {
  const created = listExports().filter(
    (f) => !before.includes(f) && f.endsWith(extension),
  );
  assert.equal(created.length, 1, `expected one new ${extension} export, got ${created}`);
  return created[0];
}

describe('Backup and export (§§13, 14)', () => {
  const app = useApp({ fresh: true });
  const created = [];

  before(async () => {
    await enterApp(app.ui);
    await addTransaction(app.ui, { type: 'Income', amount: '2500', note: 'Appium export salary' });
    await addTransaction(app.ui, { amount: '25', note: 'Appium export lunch' });
  });

  after(() => {
    // Remove only the files this spec wrote; earlier exports stay.
    for (const name of created) {
      try {
        adb('shell', 'rm', `"${EXPORT_DIR}/${name}"`);
      } catch {
        // Already gone.
      }
    }
  });

  async function exportReady(ui) {
    await ui.see('Export Ready');
    await ui.seeContaining('Your file is saved on this device.');
  }

  it('exports a JSON backup and shows the Export Ready summary', async () => {
    const { ui } = app;
    const before = listExports();
    await openSettingsTile(ui, 'Backup & Export');
    await ui.tap(byLabelStartsLine('Export JSON Backup'));
    await exportReady(ui);
    await ui.seeContaining('Download/Expense Manager');
    await ui.seeContaining('2 transactions');

    const file = newExport(before, '.json');
    created.push(file);
    await ui.seeContaining(file);

    const backup = JSON.parse(readExport(file));
    assert.equal(backup.version, 1);
    for (const key of ['transactions', 'categories', 'accounts', 'budgets', 'goals', 'settings']) {
      assert.ok(key in backup, `backup is missing "${key}"`);
    }
    const notes = backup.transactions.map((t) => t.note).sort();
    assert.deepEqual(notes, ['Appium export lunch', 'Appium export salary']);
  });

  it('Done closes the summary without sharing', async () => {
    const { ui } = app;
    await ui.tap(`${byLabel('Done')}.clickable(true)`);
    await ui.gone(byLabel('Export Ready'));
    await ui.see('Backup & Export');
  });

  it('exports all transactions as CSV in the documented format', async () => {
    const { ui } = app;
    const before = listExports();
    await ui.tap(byLabelStartsLine('All Transactions as CSV'));
    await exportReady(ui);
    await ui.seeContaining('All History');

    const file = newExport(before, '.csv');
    created.push(file);
    const lines = readExport(file).trim().split(/\r?\n/);
    assert.equal(lines[0], 'Date,Type,Category,Account,Amount,Note');
    assert.equal(lines.length, 3);
    assert.ok(lines.some((l) => /,Expense,Food,Cash,25(\.00)?,Appium export lunch$/.test(l)), lines.join('\n'));
    assert.ok(lines.some((l) => /,Income,Salary,Cash,2500(\.00)?,Appium export salary$/.test(l)), lines.join('\n'));
  });

  it('Share File opens the Android share sheet', async () => {
    const { driver, ui } = app;
    await ui.tap(`${byLabelStarts('Share File')}.clickable(true)`);
    // The system chooser belongs to another package.
    for (let i = 0; i < 20; i++) {
      if ((await driver.getCurrentPackage()) !== 'com.expensemanager.expense_manager') break;
      await driver.pause(500);
    }
    assert.notEqual(await driver.getCurrentPackage(), 'com.expensemanager.expense_manager');
    await ui.back();
    await ui.see('Backup & Export');
    await ui.back();
  });

  it('exports only the filtered rows from Transactions', async () => {
    const { ui } = app;
    await goTo(ui, 'Transactions');
    await ui.type('//android.widget.EditText[contains(@hint, "Search notes")]', 'lunch');
    await ui.hideKeyboard();
    await ui.find(txRow('Appium export lunch'));
    await ui.gone(txRow('Appium export salary'));

    const before = listExports();
    await ui.tapLabel('Export Filtered CSV');
    await exportReady(ui);
    await ui.seeContaining('Current Filter');
    const file = newExport(before, '.csv');
    created.push(file);
    const lines = readExport(file).trim().split(/\r?\n/);
    assert.equal(lines.length, 2, lines.join('\n'));
    assert.match(lines[1], /Appium export lunch$/);
    await ui.tap(`${byLabel('Done')}.clickable(true)`);
    await ui.tapLabel('Clear Search');
    await ui.find(txRow('Appium export salary'));
  });

  it('restores the JSON backup chosen in the system file picker', async () => {
    const { driver, ui } = app;
    // A row added after the backup must disappear when the backup is restored.
    await addTransaction(ui, { amount: '7', note: 'Appium after backup' });
    await goTo(ui, 'Transactions');
    await ui.find(txRow('Appium after backup'));

    await openSettingsTile(ui, 'Backup & Export');
    await ui.tap(byLabelStartsLine('Restore from JSON'));
    // Android's Files picker opens in the Expense Manager folder; pick the
    // backup this spec exported (older exports may share the folder).
    const backupFile = created.find((f) => f.endsWith('.json'));
    const pick = await ui.find(
      `android=new UiScrollable(new UiSelector().scrollable(true)).scrollIntoView(new UiSelector().text(${JSON.stringify(backupFile)}))`,
      { timeout: 30000 },
    );
    await pick.click();

    await ui.seeContaining('Backup Restored Successfully', { timeout: 60000 });
    assert.equal(await driver.getCurrentPackage(), 'com.expensemanager.expense_manager');
    await ui.back();
    await goTo(ui, 'Transactions');
    await ui.find(txRow('Appium export lunch'));
    await ui.find(txRow('Appium export salary'));
    await ui.gone(txRow('Appium after backup'), { timeout: 3000 });
  });
});
