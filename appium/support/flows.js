// Reusable app journeys shared by specs.
import { byLabel, byLabelContains, byLabelStartsLine, field } from './ui.js';

const APP_START_TIMEOUT = 90000;

/** First-run chooser → Guest → confirmation → dashboard. */
export async function enterAsGuest(ui) {
  await ui.see('Choose How to Start', { timeout: APP_START_TIMEOUT });
  await ui.tapUntil(
    byLabel('Continue as Guest (Local Only)'),
    byLabel('Yes, Continue as Guest'),
  );
  await ui.tapLabel('Yes, Continue as Guest');
  await waitForDashboard(ui);
}

export async function waitForDashboard(ui, timeout = APP_START_TIMEOUT) {
  await ui.find(byLabelContains('Total Balance'), { timeout });
}

/** Bottom-bar button for a destination (the screen title shares its label). */
export const navTab = (tab) => `${byLabel(tab)}.clickable(true)`;
/** Non-clickable app-bar title of a destination. */
const screenTitle = (tab) => `${byLabel(tab)}.className("android.view.View")`;

/**
 * Bottom navigation: Dashboard, Analytics, Transactions, Settings. Retries
 * the tap until the destination's title shows, since taps made while a
 * relaunched app is still settling can be dropped.
 */
export async function goTo(ui, tab) {
  await ui.find(navTab(tab), { timeout: APP_START_TIMEOUT });
  await ui.tapUntil(navTab(tab), screenTitle(tab));
}

/** App-bar title of the add/edit form (the save button shares its label). */
export const formTitle = (title = 'Add Transaction') =>
  `${byLabel(title)}.className("android.view.View")`;

export async function openNewTransaction(ui) {
  await ui.tapUntil(byLabel('New Transaction'), formTitle());
  await ui.find(field('Amount ('));
}

/**
 * Fills and saves the transaction form. Category and account keep their
 * defaults unless given. `type` is 'Expense' or 'Income'.
 */
export async function addTransaction(ui, { amount, note, type }) {
  await openNewTransaction(ui);
  if (type) await ui.tapLabel(type);
  await ui.type(field('Amount ('), amount);
  await ui.type(field('Note'), note);
  await ui.hideKeyboard();
  await saveTransactionForm(ui);
  await ui.gone(formTitle());
}

export async function saveTransactionForm(ui) {
  const save = await ui.scrollTo(
    `${byLabel('Add Transaction')}.clickable(true)`,
  ).catch(() => ui.scrollTo(`${byLabel('Save Changes')}.clickable(true)`));
  await save.click();
}

/**
 * Types into the history search box and waits for the filtered list. The
 * search persists across screens and sign-in, and a filled box no longer
 * shows its "Search notes" hint, so an earlier query is cleared first.
 */
export async function search(ui, query) {
  await clearSearch(ui);
  await ui.type(field('Search notes'), query);
  await ui.hideKeyboard();
}

export async function clearSearch(ui) {
  if (await ui.exists(byLabel('Clear Search'))) await ui.tapLabel('Clear Search');
}

/** History row whose first label line is exactly `note`. */
export const txRow = (note) => byLabelStartsLine(note);

/** Swipe-left delete of a history row, confirmed, until the row is gone. */
export async function deleteRow(ui, note) {
  await ui.swipeUntil(txRow(note), 'left', byLabel('Delete Transaction?'));
  await ui.tapLabel('Delete');
  await ui.gone(txRow(note));
}

/** Opens a Settings list tile by the first line of its label. */
export async function openSettingsTile(ui, title) {
  await goTo(ui, 'Settings');
  const tile = `${byLabelStartsLine(title)}.clickable(true)`;
  await ui.scrollTo(tile);
  await ui.tap(tile);
}

/**
 * Taps a bottom-sheet button and waits for the sheet to close.
 *
 * Appium's hideKeyboard() sends BACK, which can dismiss the whole sheet, so
 * the keyboard is closed by tapping the sheet's non-interactive `title`
 * instead (the app unfocuses fields on any outside tap).
 */
export async function submitSheet(ui, buttonLabel, { title } = {}) {
  await dismissKeyboardByTapping(ui, title);
  const button = await ui.scrollTo(byLabel(buttonLabel));
  await button.click();
  await ui.gone(byLabel(buttonLabel));
}

export async function dismissKeyboardByTapping(ui, title) {
  if (!(await ui.driver.isKeyboardShown())) return;
  if (title) await ui.tap(`${byLabel(title)}.clickable(false)`);
  for (let i = 0; i < 10 && (await ui.driver.isKeyboardShown()); i++) {
    await ui.driver.pause(200);
  }
}
