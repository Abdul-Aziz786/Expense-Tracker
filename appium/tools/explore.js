// Walks the main screens as a guest and prints each screen's labels, so
// selectors can be written against what the app actually exposes.
//   node tools/explore.js [screen...]   screens: dashboard form history
//                                       analytics settings budgets
import { startSession } from '../support/driver.js';
import { enterAsGuest, goTo, openNewTransaction } from '../support/flows.js';
import { Ui } from '../support/ui.js';

const wanted = new Set(process.argv.slice(2));
const want = (name) => wanted.size === 0 || wanted.has(name);

const driver = await startSession({ fresh: true });
const ui = new Ui(driver);
const show = async (title) => {
  await driver.pause(1500);
  console.log(`\n===== ${title} =====\n${await ui.screen()}`);
};

try {
  await enterAsGuest(ui);
  if (want('dashboard')) await show('dashboard');
  if (want('form')) {
    await openNewTransaction(ui);
    await show('transaction form');
    await ui.hideKeyboard();
    await ui.swipeScreen('up');
    await show('transaction form (scrolled)');
    await ui.back();
    await ui.hideKeyboard();
  }
  if (want('history')) {
    await goTo(ui, 'Transactions');
    await show('history');
  }
  if (want('analytics')) {
    await goTo(ui, 'Analytics');
    await show('analytics');
  }
  if (want('settings')) {
    await goTo(ui, 'Settings');
    await show('settings');
    await ui.swipeScreen('up');
    await show('settings (scrolled)');
    await ui.swipeScreen('up');
    await show('settings (scrolled 2)');
  }
} catch (error) {
  console.error(error.message);
} finally {
  await driver.deleteSession();
}
