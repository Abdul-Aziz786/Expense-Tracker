import { enterApp } from '../support/cloud.js';
import assert from 'node:assert/strict';
import { adb } from '../support/driver.js';
import {
  addTransaction,
  goTo,
  txRow,
  waitForDashboard,
} from '../support/flows.js';
import { restartApp, useApp } from '../support/session.js';
import { byLabel, byLabelContains, byLabelStartsLine } from '../support/ui.js';

const appLockSwitch = byLabelStartsLine('App Lock');
const systemPrompt = 'android=new UiSelector().text("Verify identity")';
/**
 * Cancels Android's device-credential screen. It opens with the keyboard up,
 * so the first BACK only hides the keyboard and a later one cancels.
 */
async function cancelSystemPrompt(ui) {
  for (let i = 0; i < 4 && (await ui.exists(systemPrompt)); i++) {
    adb('shell', 'input', 'keyevent', 'KEYCODE_BACK');
    await ui.driver.pause(1200);
  }
}

async function appLockOn(ui) {
  const el = await ui.scrollTo(appLockSwitch);
  return (await el.getAttribute('checked')) === 'true';
}

/**
 * Answers Android's device-credential prompt with DEVICE_PIN. Only used when
 * the person running the suite sets DEVICE_PIN to the emulator's screen-lock
 * PIN; the suite never sets or changes the device lock itself.
 */
async function enterDevicePin(ui, pin) {
  await ui.find(systemPrompt, { timeout: 15000 });
  // The prompt may offer biometrics first; fall back to the PIN pad.
  const usePin = 'android=new UiSelector().textMatches("(?i)use pin")';
  if (await ui.exists(usePin, 2000)) await ui.tap(usePin);
  adb('shell', 'input', 'text', pin);
  adb('shell', 'input', 'keyevent', 'KEYCODE_ENTER');
  await ui.gone(systemPrompt, { timeout: 15000 });
}

describe('App lock and landscape layout', () => {
  const app = useApp({ fresh: true });

  before(async () => {
    await enterApp(app.ui);
    await addTransaction(app.ui, { amount: '42', note: 'Appium private spend' });
  });

  describe('app lock (§24)', () => {
    it('is off by default', async () => {
      const { ui } = app;
      await goTo(ui, 'Settings');
      assert.equal(await appLockOn(ui), false);
    });

    it('turning it on asks Android to verify the device owner', async () => {
      const { ui } = app;
      await ui.tap(appLockSwitch);
      await ui.find(systemPrompt, { timeout: 15000 });
      await ui.find('android=new UiSelector().text("Confirm to turn on App Lock")');
    });

    it('cancelling verification leaves App Lock off and explains why', async () => {
      const { ui } = app;
      await cancelSystemPrompt(ui);
      await ui.gone(systemPrompt, { timeout: 15000 });
      await ui.seeContaining('Device authentication was cancelled.');
      assert.equal(await appLockOn(ui), false);
    });

    it('with App Lock off, a relaunch opens straight to the dashboard', async () => {
      const { driver, ui } = app;
      await restartApp(driver);
      await waitForDashboard(ui);
      assert.equal(await ui.exists(byLabel('Unlock Expense Manager')), false);
    });

    // Full lock/unlock needs the emulator's screen-lock PIN. Run with
    // DEVICE_PIN=<pin> to include it; it is skipped otherwise.
    describe('locked launch (needs DEVICE_PIN)', function () {
      before(function () {
        if (!process.env.DEVICE_PIN) this.skip();
      });

      it('enables App Lock after verifying the device PIN', async () => {
        const { ui } = app;
        await goTo(ui, 'Settings');
        await ui.tap(appLockSwitch);
        await enterDevicePin(ui, process.env.DEVICE_PIN);
        assert.equal(await appLockOn(ui), true);
        await ui.seeContaining('Secured by your device');
      });

      it('hides financial data until the device owner unlocks', async () => {
        const { driver, ui } = app;
        await restartApp(driver);
        await ui.see('Unlock Expense Manager', { timeout: 60000 });
        assert.equal(await ui.exists(byLabelContains('Total Balance')), false);
        assert.equal(await ui.exists(byLabelContains('Appium private spend')), false);

        if (await ui.exists(systemPrompt, 5000)) {
          await enterDevicePin(ui, process.env.DEVICE_PIN);
        } else {
          await ui.tap(byLabelContains('Unlock With Device Security'));
          await enterDevicePin(ui, process.env.DEVICE_PIN);
        }
        await waitForDashboard(ui);
      });

      it('turns App Lock back off', async () => {
        const { ui } = app;
        await goTo(ui, 'Settings');
        await ui.tap(appLockSwitch);
        if (await ui.exists(systemPrompt, 3000)) {
          await enterDevicePin(ui, process.env.DEVICE_PIN);
        }
        assert.equal(await appLockOn(ui), false);
      });
    });
  });

  describe('landscape layout (§26)', () => {
    after(async () => {
      // Runs before the session closes, so a failure here never leaves the
      // emulator rotated for the next spec.
      await app.driver.setOrientation('PORTRAIT');
    });

    it('keeps every destination reachable in landscape', async () => {
      const { driver, ui } = app;
      await driver.setOrientation('LANDSCAPE');
      await driver.pause(1500);
      await goTo(ui, 'Dashboard');
      await ui.seeContaining('Total Balance');
      for (const tab of ['Analytics', 'Transactions', 'Settings', 'Dashboard']) {
        await goTo(ui, tab);
      }
    });

    it('adds a transaction in landscape', async () => {
      const { ui } = app;
      await addTransaction(ui, { amount: '3', note: 'Appium landscape' });
      await goTo(ui, 'Transactions');
      await ui.find(txRow('Appium landscape'));
    });

    it('returns to portrait with state intact', async () => {
      const { driver, ui } = app;
      await driver.setOrientation('PORTRAIT');
      await driver.pause(1500);
      await ui.find(txRow('Appium landscape'));
      await ui.find(txRow('Appium private spend'));
    });
  });
});
