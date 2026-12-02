// Mocha wiring: one Appium session per spec file, screenshot on failure.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { APP_ID, startSession } from './driver.js';
import { Ui } from './ui.js';

const artifacts = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '..',
  'artifacts',
);

/**
 * Registers before/after hooks and returns a context whose `driver` and `ui`
 * are filled in once the session starts.
 */
export function useApp({ fresh = true } = {}) {
  const ctx = { driver: null, ui: null };

  before(async function () {
    this.timeout(300000);
    ctx.driver = await startSession({ fresh });
    ctx.ui = new Ui(ctx.driver);
  });

  afterEach(async function () {
    if (this.currentTest?.state !== 'failed' || !ctx.driver) return;
    fs.mkdirSync(artifacts, { recursive: true });
    const name = this.currentTest.fullTitle().replace(/[^\w-]+/g, '_');
    try {
      await ctx.driver.saveScreenshot(path.join(artifacts, `${name}.png`));
      fs.writeFileSync(
        path.join(artifacts, `${name}.txt`),
        await ctx.ui.screen(),
      );
    } catch {
      // Best effort: a dead session should not hide the original failure.
    }
  });

  after(async () => {
    if (ctx.driver) await ctx.driver.deleteSession();
  });

  return ctx;
}

/** Force-stops and relaunches the app, keeping its data. */
export async function restartApp(driver) {
  await driver.terminateApp(APP_ID);
  await driver.pause(1000);
  await driver.activateApp(APP_ID);
}
