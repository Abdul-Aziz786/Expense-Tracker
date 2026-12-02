import { execFileSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { remote } from 'webdriverio';

export const APP_ID = 'com.expensemanager.expense_manager';

const here = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(here, '..', '..');
const defaultApk = path.join(
  projectRoot,
  'build/app/outputs/flutter-apk/app-debug.apk',
);

/** Serial of the target device; defaults to the only attached device. */
export const DEVICE = process.env.ANDROID_SERIAL || undefined;

export function adb(...args) {
  const prefix = DEVICE ? ['-s', DEVICE] : [];
  return execFileSync('adb', [...prefix, ...args], { encoding: 'utf8' });
}

/**
 * Opens an Appium session against the installed app.
 *
 * `fresh: true` clears app data first, so every spec starts from the first-run
 * auth chooser. `fresh: false` keeps data, which offline/restart specs need.
 */
export async function startSession({ fresh = true } = {}) {
  if (fresh) adb('shell', 'pm', 'clear', APP_ID);
  // `pm clear` revokes runtime permissions; pre-grant so the system
  // notification prompt never covers the first-run screen.
  try {
    adb('shell', 'pm', 'grant', APP_ID, 'android.permission.POST_NOTIFICATIONS');
  } catch {
    // Pre-Android 13 devices have no runtime notification permission.
  }
  return remote({
    hostname: process.env.APPIUM_HOST || '127.0.0.1',
    port: Number(process.env.APPIUM_PORT || 4723),
    logLevel: 'error',
    connectionRetryTimeout: 240000,
    capabilities: {
      platformName: 'Android',
      'appium:automationName': 'UiAutomator2',
      ...(DEVICE ? { 'appium:udid': DEVICE } : {}),
      ...(process.env.APK
        ? { 'appium:app': path.resolve(process.env.APK) }
        : {}),
      'appium:appPackage': APP_ID,
      'appium:appActivity': '.MainActivity',
      'appium:noReset': true,
      'appium:autoGrantPermissions': true,
      'appium:newCommandTimeout': 300,
      'appium:uiautomator2ServerInstallTimeout': 120000,
      'appium:adbExecTimeout': 120000,
    },
  });
}

export { defaultApk, projectRoot };
