# Appium end-to-end tests

Black-box UI tests for the Android app, driven through Appium's UiAutomator2
driver. They use the accessibility labels Flutter publishes (`content-desc`
on widgets, `hint` on text fields), so the app needs no test-only packages or
keys.

## Prerequisites

- **Node 22.22+, 24.15+ or 26+.** Appium 4 does not run on Node 23. With
  Homebrew: `brew install node@24` (keg-only, it won't change your default `node`),
  then prefix commands with `PATH="/opt/homebrew/opt/node@24/bin:$PATH"`.
- Android SDK with `adb` on `PATH`, and `ANDROID_HOME` set
  (usually `$HOME/Library/Android/sdk`).
- A running emulator or device. Specs toggle Wi-Fi and mobile data with
  `adb shell svc`, so use an emulator or a test phone.
- A **guest debug build** installed. `flutter test integration_test/...`
  replaces `app-debug.apk` with a driver build that shows no UI, so rebuild
  it first:

```bash
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## Install

```bash
cd appium
export PATH="/opt/homebrew/opt/node@24/bin:$PATH"
export ANDROID_HOME="$HOME/Library/Android/sdk"
npm install
npm run setup          # installs the UiAutomator2 driver into ./.appium
```

## Run

Start the server in one terminal:

```bash
npm run appium
```

Run the specs in another terminal:

```bash
npm test                                         # every spec, in order
npm run test:guest                               # specs 01–09 only
npx mocha specs/04-offline-persistence.spec.js   # a single spec
```

With more than one device attached, set `ANDROID_SERIAL=emulator-5554`.
Set `APK=../build/app/outputs/flutter-apk/app-debug.apk` to have Appium
install the APK itself. Failed tests save a screenshot and a text dump of the
screen to `artifacts/`.

## Specs

Each spec opens one session and clears app data first (`pm clear`), so it
starts from the first-run chooser. Tests inside a spec run in order and build
on each other.

| Spec | Covers (App Details §) |
|---|---|
| `01-onboarding-navigation` | First-run chooser, cancel and confirm Guest, empty dashboard, all bottom-bar tabs, centre **+** from every tab (§§1, 20, 26) |
| `02-transactions-crud` | Add income/expense, dashboard totals, history, search, swipe-right edit, swipe-left delete with Cancel, Undo and confirm (§§1–4) |
| `03-budget-warnings` | Save a monthly budget, 75% warning, "Budget exceeded by" message (§7) |
| `04-offline-persistence` | Networking off: view, add, edit, delete; force-close and relaunch; changes persist; works again online (§§15, 29) |
| `05-theme-analytics` | Theme switch persists across restart; analytics totals for Week/Month/3 Months/Year (§§5, 12) |
| `06-accounts-categories` | Default accounts, add/rename/remove an account, per-account and combined balances, new transactions use the default account; custom category create, rename, archive, hidden from the picker (§§9, 22) |
| `07-goals-recurring` | Savings goal create, progress, Add Money, edit, delete; recurring rule validation, create, pause/resume, generate, delete (§§10, 11) |
| `08-backup-export` | JSON backup with the documented keys, Export Ready summary, Done, Share File, CSV format, filtered CSV, restore through the Android file picker (§§13, 14) |
| `09-app-lock-landscape` | App Lock asks Android to verify the owner; cancelling leaves it off; landscape navigation and add (§§24, 26) |
| `10-cloud-auth` | Chooser with cloud available, sign-in confirmation Cancel, form validation, mode toggle; *with an account:* wrong password, sign in, session survives restart, sign out to guest, guest hand-off **Not Now** / **Sync Now** (§20) |
| `11-cloud-signup` | Create Account mode, duplicate address, new registration (signed in or "confirm your email"), first synced transaction (§20) |
| `12-cloud-sync` | Upload, offline edit/delete/add with "Offline • 3 changes will sync later", outbox survives restart, reconnect to ✓ Synced, fresh-device pull without the deleted row (§§15–21, 29) |

### Opt-in specs

Some tests need secrets or a device setup, so the suite never provides those
itself. They are skipped unless you opt in:

- **Locked launch** (in spec 09): set `DEVICE_PIN` to the emulator's
  screen-lock PIN. It turns App Lock on, relaunches, checks that no financial
  data shows before unlock, unlocks, and turns App Lock off again.
- **Cloud** (specs 10–12): install a cloud build and give the suite a
  dedicated, email-confirmed test account. Specs 01–09 also pass on the cloud
  build, using guest mode.

```bash
flutter build apk --debug --dart-define-from-file=.env
adb install -r build/app/outputs/flutter-apk/app-debug.apk

cd appium
export TEST_EMAIL='qa@your-domain.com' TEST_PASSWORD='…'
npm run test:cloud                     # specs 10–12
npm test                               # everything, guest and cloud

# Sign-up registers a NEW user each run; {id} becomes a unique run id.
TEST_SIGNUP_EMAIL='qa+{id}@your-domain.com' npx mocha specs/11-cloud-signup.spec.js
```

- **Signed-in feature run**: `SIGNED_IN=1` runs specs 01–09 signed in to
  the test account instead of as a guest. Each spec first **deletes every
  synced row of that account** in Supabase (as that user, so RLS limits it to
  the account's own rows), then signs in and waits for **✓ Synced**. Use a
  dedicated test account only.

```bash
SIGNED_IN=1 npx mocha 'specs/0*.spec.js'   # every feature, signed in
SIGNED_IN=1 npm test                       # everything, signed in + cloud specs
```

  Without `TEST_EMAIL`/`TEST_PASSWORD`, only the credential-free checks in
  spec 10 run. On a guest-only APK, all cloud specs skip. Every cloud row is
  tagged with a run id and deleted again (and that deletion synced) at the end
  of its spec. Sign-up users are not deleted, so remove them from Supabase
  under **Authentication → Users**. `SYNC_TIMEOUT_MS` (default 90000) sets
  how long to wait for **✓ Synced**.

Spec 08 writes exports to `Download/Expense Manager` on the device and deletes
only the files it created.

## Writing selectors

`npm run explore -- [dashboard form history analytics settings]` signs in as a
guest and prints every labelled element on each screen.
`node tools/dump.js` prints the current screen without clearing data.
`node tools/screenshots.js` clears app data, enters as a guest, adds sample
data and saves one PNG per screen to `../screenshots/` for the main README.

Helpers in `support/ui.js`:

- `byLabel('Settings')`: exact label.
- `byLabelContains('Total Income\n₹0.00')`: substring. A `\n` matches the
  break between the lines of a multi-line label. UiSelector strings can't hold
  escape sequences, so this compiles to a regex with `.` in place of the newline.
- `byLabelStartsLine('Lunch')`: the first line is exactly `Lunch`. Use it for
  history rows, so `Lunch` doesn't also match `Lunch edited`.
- `field('Note')`: an `EditText` whose hint contains the text.

WebdriverIO 10 fails when a selector matches more than one element. Bottom-bar
buttons share their label with the screen title, so `goTo()` targets
`.clickable(true)`. Titles are matched with `.className("android.view.View")`,
because a disabled button is also non-clickable.

On bottom sheets, close the keyboard with `submitSheet()` or
`dismissKeyboardByTapping()`, which tap the sheet title. Appium's
`hideKeyboard()` sends BACK, and BACK can close the whole sheet.
