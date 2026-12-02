// Local ↔ cloud synchronization (§§15–21, 29). Opt-in: see support/cloud.js.
//
// One signed-in device plays both roles: "Clear Local Data" keeps the
// Supabase session but wipes every local row and the lastSyncAt watermark, so
// the next sync behaves like a fresh second device pulling from the cloud.
import {
  SYNC_TIMEOUT,
  requireCloudBuild,
  requireCloudCredentials,
  runId,
  setNetwork,
  signInFromChooser,
  signOut,
  syncNow,
  waitForSynced,
} from '../support/cloud.js';
import {
  addTransaction,
  clearSearch,
  deleteRow,
  goTo,
  saveTransactionForm,
  search,
  txRow,
  waitForDashboard,
} from '../support/flows.js';
import { restartApp, useApp } from '../support/session.js';
import { byLabel, byLabelStarts, byLabelStartsLine, field } from '../support/ui.js';

const tag = `Appium sync ${runId}`;
const kept = `${tag} kept`;
const edited = `${tag} edited`;
const removed = `${tag} removed`;
const offlineAdd = `${tag} offline`;

async function editNote(ui, from, to) {
  await ui.swipeUntil(txRow(from), 'right', byLabel('Edit Transaction'));
  await ui.type(field('Note'), to);
  await ui.hideKeyboard();
  await saveTransactionForm(ui);
  await ui.gone(byLabel('Edit Transaction'));
}

async function showOnly(ui, query) {
  await goTo(ui, 'Transactions');
  await clearSearch(ui);
  await search(ui, query);
}

describe('Cloud synchronization (§§15–21)', () => {
  requireCloudCredentials();
  const app = useApp({ fresh: true });
  requireCloudBuild(app);

  after(() => setNetwork(true));

  it('signs in', async () => {
    await signInFromChooser(app.ui);
    await waitForSynced(app.ui);
  });

  it('uploads new transactions (pendingCreate → synced)', async () => {
    const { ui } = app;
    await addTransaction(ui, { amount: '10', note: kept });
    await addTransaction(ui, { amount: '20', note: `${tag} to edit` });
    await addTransaction(ui, { amount: '30', note: removed });
    await waitForSynced(ui);
  });

  it('keeps working offline and counts the waiting changes', async () => {
    const { ui } = app;
    setNetwork(false);
    await showOnly(ui, tag);
    await editNote(ui, `${tag} to edit`, edited);
    await deleteRow(ui, removed);
    await addTransaction(ui, { amount: '40', note: offlineAdd });

    await goTo(ui, 'Dashboard');
    await ui.find(byLabelStarts('Offline • 3 changes will sync later'), {
      timeout: 30000,
    });
  });

  it('keeps the outbox across a restart while still offline', async () => {
    const { driver, ui } = app;
    await restartApp(driver);
    await waitForDashboard(ui);
    await ui.find(byLabelStarts('Offline • 3 changes will sync later'), {
      timeout: 30000,
    });
    await showOnly(ui, tag);
    await ui.find(txRow(kept));
    await ui.find(txRow(edited));
    await ui.find(txRow(offlineAdd));
    await ui.gone(txRow(removed), { timeout: 3000 });
  });

  it('uploads every pending change once the network returns', async () => {
    const { ui } = app;
    setNetwork(true);
    await goTo(ui, 'Dashboard');
    await ui.find(byLabelStarts('✓ Synced'), { timeout: SYNC_TIMEOUT });
  });

  it('a fresh device pulls the same state from the cloud, without the deleted row', async () => {
    const { driver, ui } = app;
    await goTo(ui, 'Settings');
    const clear = await ui.scrollTo(`${byLabelStartsLine('Clear Local Data')}.clickable(true)`);
    await clear.click();
    await ui.see('Clear All Local Data?');
    await ui.tapLabel('Delete Everything');
    await ui.seeContaining('Local Data Cleared');

    // Relaunch so the app restores the session and runs a full pull.
    await restartApp(driver);
    await waitForDashboard(ui);
    await syncNow(ui);

    await showOnly(ui, tag);
    await ui.find(txRow(kept), { timeout: SYNC_TIMEOUT });
    await ui.find(txRow(edited));
    await ui.find(txRow(offlineAdd));
    // The soft-deleted row's tombstone must stop it coming back.
    await ui.gone(txRow(removed), { timeout: 5000 });
  });

  it('cleans up: deletes this run\'s rows, syncs, signs out', async () => {
    const { ui } = app;
    for (const note of [kept, edited, offlineAdd]) await deleteRow(ui, note);
    await ui.see('Nothing Here Yet');
    await syncNow(ui);
    await signOut(ui);
  });
});
