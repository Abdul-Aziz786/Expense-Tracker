// Prints the accessibility labels currently on screen. Useful when writing
// selectors: `node tools/dump.js [--fresh]` (WAIT_MS sets the settle delay).
import { startSession } from '../support/driver.js';
import { describeSource } from '../support/source.js';

const fresh = process.argv.includes('--fresh');
const driver = await startSession({ fresh });
try {
  await driver.pause(Number(process.env.WAIT_MS || 8000));
  console.log(describeSource(await driver.getPageSource()));
} finally {
  await driver.deleteSession();
}
