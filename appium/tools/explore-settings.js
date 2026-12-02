// Opens Settings tiles as a guest and prints each screen's labels.
//   node tools/explore-settings.js "Accounts & Wallets" "Savings Goals" ...
// After opening a tile it also taps the first matching add action, if any.
import { startSession } from '../support/driver.js';
import { enterAsGuest, goTo } from '../support/flows.js';
import { Ui, byLabelStarts } from '../support/ui.js';

const tiles = process.argv.slice(2);
const driver = await startSession({ fresh: true });
const ui = new Ui(driver);
const show = async (title) => {
  await driver.pause(1500);
  console.log(`\n===== ${title} =====\n${await ui.screen()}`);
};

try {
  await enterAsGuest(ui);
  for (const tile of tiles) {
    await goTo(ui, 'Settings');
    await ui.scrollTo(byLabelStarts(tile));
    await ui.tap(byLabelStarts(tile));
    await show(tile);
    for (const add of ['Add', 'New']) {
      const sel = `android=new UiSelector().descriptionStartsWith("${add}").clickable(true)`;
      if (await ui.exists(sel)) {
        await ui.tap(sel);
        await show(`${tile} → ${add}…`);
        await ui.hideKeyboard();
        await ui.back();
        break;
      }
    }
    await ui.back();
  }
} catch (error) {
  console.error(error.message.slice(0, 3000));
} finally {
  await driver.deleteSession();
}
