// Selector and gesture helpers for the Flutter UI as exposed to UiAutomator2.
//
// Flutter publishes each widget's semantics label as `content-desc`; text fields
// are `android.widget.EditText` whose `hint`/`text` carry the field label.
import { describeSource } from './source.js';

const DEFAULT_TIMEOUT = 30000;

const quote = (s) => JSON.stringify(s);

/** Element whose accessibility label equals `label`. */
export const byLabel = (label) =>
  `android=new UiSelector().description(${quote(label)})`;

// UiSelector strings cannot carry escapes such as `\n`, and Flutter joins
// multi-line labels with newlines. Build a DOTALL regex where `.` stands for
// the line break, writing metacharacters as one-character classes so the
// pattern needs no backslashes.
const literal = (s) =>
  [...s].map((c) => (/[.*+?()[{}|$]/.test(c) ? `[${c}]` : c)).join('');
const labelPattern = (part) =>
  `(?s).*${part.split('\n').map(literal).join('.')}.*`;

/**
 * Element whose accessibility label contains `part`. A `\n` in `part` matches
 * the line break between a widget's label lines.
 */
export const byLabelContains = (part) =>
  part.includes('\n')
    ? `android=new UiSelector().descriptionMatches(${quote(labelPattern(part))})`
    : `android=new UiSelector().descriptionContains(${quote(part)})`;

/**
 * Element whose label's first line is exactly `line` (e.g. a history row).
 * `[^ -~]` (any non-printable-ASCII char) matches the newline that ends the
 * line, so "Groceries" does not also match "Groceries edited".
 */
export const byLabelStartsLine = (line) =>
  `android=new UiSelector().descriptionMatches(${quote(`(?s)${literal(line)}[^ -~].*`)})`;

/** Element whose accessibility label starts with `part`. */
export const byLabelStarts = (part) =>
  `android=new UiSelector().descriptionStartsWith(${quote(part)})`;

/** Text field whose label/hint or current text contains `label`. */
export const field = (label) =>
  `//android.widget.EditText[contains(@hint, ${quote(label)}) or contains(@text, ${quote(label)}) or contains(@content-desc, ${quote(label)})]`;

export class Ui {
  constructor(driver) {
    this.driver = driver;
  }

  async find(selector, { timeout = DEFAULT_TIMEOUT } = {}) {
    const el = await this.driver.$(selector);
    try {
      await el.waitForExist({ timeout });
    } catch (error) {
      throw new Error(
        `Not found within ${timeout}ms: ${selector}\n--- screen ---\n${await this.screen()}`,
        { cause: error },
      );
    }
    return el;
  }

  async exists(selector, timeout = 0) {
    const el = await this.driver.$(selector);
    if (timeout === 0) return el.isExisting();
    try {
      await el.waitForExist({ timeout });
      return true;
    } catch {
      return false;
    }
  }

  async gone(selector, { timeout = DEFAULT_TIMEOUT } = {}) {
    const el = await this.driver.$(selector);
    await el.waitForExist({ timeout, reverse: true });
  }

  async tap(selector, options) {
    const el = await this.find(selector, options);
    await el.click();
    return el;
  }

  /**
   * Taps `selector` until `expected` appears. Use for controls on screens
   * that are still animating in, where the first tap can be swallowed.
   */
  async tapUntil(selector, expected, { attempts = 4, wait = 4000 } = {}) {
    for (let i = 0; i < attempts; i++) {
      if (await this.exists(selector)) await (await this.driver.$(selector)).click();
      if (await this.exists(expected, wait)) return this.find(expected);
    }
    return this.find(expected, { timeout: 1000 });
  }

  /**
   * Swipes `selector` until `expected` appears. A swipe that lands while the
   * list is reloading after a write is lost, so it is retried.
   */
  async swipeUntil(selector, direction, expected, { attempts = 3, wait = 4000 } = {}) {
    for (let i = 0; i < attempts; i++) {
      if (await this.exists(selector)) await this.swipeElement(selector, direction);
      if (await this.exists(expected, wait)) return this.find(expected);
    }
    return this.find(expected, { timeout: 1000 });
  }

  /** Tap by exact accessibility label. */
  tapLabel(label, options) {
    return this.tap(byLabel(label), options);
  }

  /** Wait for an exact or partial accessibility label. */
  see(label, options) {
    return this.find(byLabel(label), options);
  }

  seeContaining(part, options) {
    return this.find(byLabelContains(part), options);
  }

  async type(selector, value) {
    // Fields can sit below the fold (e.g. landscape forms).
    // Close the keyboard first: in landscape it covers where scroll swipes start.
    if (!(await this.exists(selector, 1500))) {
      await this.hideKeyboard();
      await this.scrollTo(selector);
    }
    const el = await this.tap(selector);
    await el.clearValue();
    await el.setValue(value);
    return el;
  }

  async hideKeyboard() {
    if (await this.driver.isKeyboardShown()) {
      await this.driver.hideKeyboard();
    }
  }

  async back() {
    await this.driver.back();
  }

  /** Scrolls the first scrollable until `selector` exists. */
  async scrollTo(selector, { maxSwipes = 8, direction = 'up' } = {}) {
    for (let i = 0; i <= maxSwipes; i++) {
      if (await this.exists(selector)) return this.find(selector);
      await this.swipeScreen(direction);
    }
    return this.find(selector, { timeout: 2000 });
  }

  /** Content swipe; `up` moves content up (reveals what is below). */
  async swipeScreen(direction = 'up') {
    const { width, height } = await this.driver.getWindowSize();
    const x = Math.round(width / 2);
    const [y1, y2] =
      direction === 'up'
        ? [Math.round(height * 0.7), Math.round(height * 0.3)]
        : [Math.round(height * 0.3), Math.round(height * 0.7)];
    await this.drag({ x, y: y1 }, { x, y: y2 });
  }

  /** Horizontal swipe across an element: `left` or `right`. */
  async swipeElement(selector, direction) {
    const el = await this.find(selector);
    const { x, y, width, height } = await this.driver.getElementRect(
      await el.elementId,
    );
    const cy = Math.round(y + height / 2);
    const [x1, x2] =
      direction === 'left'
        ? [Math.round(x + width * 0.85), Math.round(x + width * 0.1)]
        : [Math.round(x + width * 0.15), Math.round(x + width * 0.9)];
    await this.drag({ x: x1, y: cy }, { x: x2, y: cy });
  }

  async drag(from, to, durationMs = 350) {
    await this.driver.performActions([
      {
        type: 'pointer',
        id: 'finger1',
        parameters: { pointerType: 'touch' },
        actions: [
          { type: 'pointerMove', duration: 0, x: from.x, y: from.y },
          { type: 'pointerDown', button: 0 },
          { type: 'pause', duration: 120 },
          { type: 'pointerMove', duration: durationMs, x: to.x, y: to.y },
          { type: 'pointerUp', button: 0 },
        ],
      },
    ]);
    await this.driver.releaseActions();
    await this.driver.pause(400);
  }

  /** Taps a screen coordinate (for system UI with no addressable target). */
  async tapAt(x, y) {
    await this.driver.performActions([
      {
        type: 'pointer',
        id: 'finger1',
        parameters: { pointerType: 'touch' },
        actions: [
          { type: 'pointerMove', duration: 0, x, y },
          { type: 'pointerDown', button: 0 },
          { type: 'pause', duration: 80 },
          { type: 'pointerUp', button: 0 },
        ],
      },
    ]);
    await this.driver.releaseActions();
  }

  /** Human-readable dump of the current screen, for failure messages. */
  async screen() {
    try {
      return describeSource(await this.driver.getPageSource());
    } catch (error) {
      return `(page source unavailable: ${error.message})`;
    }
  }
}
