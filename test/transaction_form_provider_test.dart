import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/core/services/attachment_picker.dart';
import 'package:expense_manager/data/models/transaction_draft.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAttachmentPicker implements AttachmentPicker {
  String? path;

  @override
  Future<String?> pickAttachmentPath() async => path;
}

/// Verifies the transaction form vertical slice: the widget sends a draft and
/// the provider owns repository lookup, parsing, date composition and writes.
void main() {
  late AppDatabase db;
  late AppProvider app;
  late _FakeAttachmentPicker picker;

  setUp(() async {
    db = AppDatabase.memory();
    picker = _FakeAttachmentPicker();
    app = AppProvider(db, 'test-device', attachmentPicker: picker);
    await app.initialize();
  });

  Future<TransactionDraft> loadDraft(String? id) => app.transactions.loadDraft(
    id,
    expenseCategories: app.categories.expenseCategories,
    incomeCategories: app.categories.incomeCategories,
    accounts: app.accounts.accounts,
  );

  tearDown(() async {
    app.dispose();
    await db.close();
  });

  test('loads an existing row into a plain form draft', () async {
    final account = app.accounts.accounts.first;
    final category = app.categories.expenseCategories.first;
    final id = await app.transactions.addTransaction(
      TransactionInput(
        amountCents: 1250,
        type: TransactionType.expense,
        categoryId: category.id,
        accountId: account.id,
        note: 'Draft Source',
        occurredAt: DateTime(2026, 11, 29, 9, 35),
      ),
    );

    final draft = await loadDraft(id);

    expect(draft.amountText, '12.50');
    expect(draft.note, 'Draft Source');
    expect(draft.type, TransactionType.expense);
    expect(draft.categoryId, category.id);
    expect(draft.accountId, account.id);
    expect(draft.hour, 9);
    expect(draft.minute, 35);
  });

  test(
    'saves a draft through the provider with parsed cents and composed date',
    () async {
      final draft = await loadDraft(null);
      final finalDraft = draft.copyWith(
        amountText: '18.75',
        note: '  Provider Draft  ',
        date: DateTime(2026, 11, 28),
        hour: 14,
        minute: 5,
      );

      await app.transactions.saveDraft(finalDraft);

      final rows = await db.transactionsDao.allActive();
      expect(rows, hasLength(1));
      expect(rows.single.amountCents, 1875);
      expect(rows.single.note, 'Provider Draft');
      expect(rows.single.occurredAt.hour, 14);
      expect(rows.single.occurredAt.minute, 5);
    },
  );

  test(
    'attachment picking and amount validation are provider commands',
    () async {
      picker.path = '/tmp/receipt.png';

      expect(await app.transactions.pickAttachmentPath(), '/tmp/receipt.png');
      expect(app.transactions.validateAmountText('12.50'), isNull);
      expect(
        app.transactions.validateAmountText('abc'),
        'Enter a Valid Amount',
      );
      expect(app.transactions.validateAmountText('0'), 'Enter a Valid Amount');
    },
  );

  test('recurring-rule validation and parsing stay in the provider', () async {
    final accountId = app.accounts.accounts.first.id;
    final categoryId = app.categories.expenseCategories.first.id;

    expect(
      app.recurring.isRecurringInputValid(
        name: 'Rent',
        amountText: '12.50',
        categoryId: categoryId,
        accountId: accountId,
      ),
      isTrue,
    );

    await app.recurring.saveRecurringFromText(
      name: 'Rent',
      amountText: '12.50',
      type: TransactionType.expense,
      categoryId: categoryId,
      accountId: accountId,
      frequency: Recurrence.monthly,
      nextRunDate: DateTime(2026, 12, 1),
      note: '',
    );

    final rules = await db.recurringDao.all();
    expect(rules, hasLength(1));
    expect(rules.single.amountCents, 1250);
  });

  test('a new draft uses the default account, not the first by name', () async {
    // "Appium Wallet" sorts before the built-in default "Cash". Found by the
    // Appium accounts spec: new transactions silently went to it.
    await app.accounts.saveAccount(
      name: 'Appium Wallet',
      type: AccountType.wallet,
      currencyCode: 'INR',
    );
    expect(app.accounts.accounts.first.name, 'Appium Wallet');

    final draft = await loadDraft(null);

    final cash = app.accounts.accounts.singleWhere((a) => a.name == 'Cash');
    expect(cash.isDefault, isTrue);
    expect(draft.accountId, cash.id);
  });
}
