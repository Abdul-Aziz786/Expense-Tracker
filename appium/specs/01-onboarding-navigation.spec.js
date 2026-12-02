import { SIGNED_IN, enterApp } from '../support/cloud.js';
import { goTo, openNewTransaction } from '../support/flows.js';
import { useApp } from '../support/session.js';
import { byLabel, field } from '../support/ui.js';

describe('Onboarding and navigation', () => {
  const app = useApp({ fresh: true });

  it('shows the first-run chooser with all three start options', async () => {
    const { ui } = app;
    await ui.see('Choose How to Start', { timeout: 90000 });
    await ui.see('Sign In');
    await ui.see('Create Account');
    await ui.see('Continue as Guest (Local Only)');
  });

  it('cancelling the guest confirmation keeps the chooser open', async () => {
    const { ui } = app;
    await ui.tapUntil(
      byLabel('Continue as Guest (Local Only)'),
      byLabel('Yes, Continue as Guest'),
    );
    await ui.tapLabel('Cancel');
    await ui.gone(byLabel('Yes, Continue as Guest'));
    await ui.see('Choose How to Start');
  });

  it('enters the app and lands on an empty dashboard', async () => {
    const { ui } = app;
    await enterApp(ui);
    // Signed in, enterApp already waited for "✓ Synced"; a guest is local only.
    if (!SIGNED_IN) await ui.see('Local Only');
    await ui.seeContaining('Total Balance\n₹0.00');
    await ui.seeContaining('Total Income\n₹0.00');
    await ui.seeContaining('Total Expenses\n₹0.00');
  });

  it('reaches every bottom-bar destination', async () => {
    const { ui } = app;
    await goTo(ui, 'Analytics');
    for (const period of ['Week', 'Month', '3 Months', 'Year']) {
      await ui.see(period);
    }

    await goTo(ui, 'Transactions');
    await ui.see('Nothing Here Yet');
    await ui.find(field('Search notes'));
    await ui.see('Filters');

    await goTo(ui, 'Settings');
    await ui.seeContaining('Cloud Account');
    await ui.see('System Default');

    await goTo(ui, 'Dashboard');
    await ui.seeContaining('Total Balance');
  });

  it('opens the add form from the centre button on any tab', async () => {
    const { ui } = app;
    for (const tab of ['Dashboard', 'Analytics', 'Transactions', 'Settings']) {
      await goTo(ui, tab);
      await openNewTransaction(ui);
      await ui.see('Expense');
      await ui.see('Income');
      await ui.seeContaining('Category\nFood');
      await ui.seeContaining('Account / Wallet\nCash');
      await ui.hideKeyboard();
      await ui.tapLabel('Back');
      await ui.gone(field('Amount ('));
    }
  });
});
