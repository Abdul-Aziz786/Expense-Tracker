import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:expense_manager/core/constants/currencies.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/transaction_models.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/data/repositories/exchange_rate_service.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('cached exchange rates', () {
    test('convertWith uses the rate base and falls back to built-in rates', () {
      const rates = <String, double>{'USD': 1.0, 'EUR': 2.0};

      // Units per USD: 100 EUR -> 50 USD at a cached rate of 2.
      expect(ExchangeRateService.convertWith(10000, 'EUR', 'USD', rates), 5000);
      // Static fallback when no cached row exists (JPY = 149 per USD).
      expect(
        ExchangeRateService.convertWith(14900, 'JPY', 'USD', const {}),
        100,
      );
      expect(
        ExchangeRateService.convertWith(10000, 'USD', 'EUR', rates),
        20000,
      );
      expect(
        ExchangeRateService.convertWith(10000, 'EUR', 'EUR', rates),
        10000,
      );
    });

    test(
      'cached rows override static fallbacks and survive offline reads',
      () async {
        final db = AppDatabase.memory();
        addTearDown(db.close);
        final service = ExchangeRateService(db);

        await db.exchangeRatesDao.upsert(
          ExchangeRatesCompanion(
            currencyCode: const Value('EUR'),
            rateToBase: const Value(2.0),
            fetchedAt: Value(DateTime(2026, 1, 1)),
          ),
        );
        final rates = await service.cachedRates();
        expect(rates['EUR'], 2.0);
        expect(rates['JPY'], supportedCurrencies['JPY']);
        expect(await service.toBase(10000, 'EUR'), 5000);
      },
    );
  });

  group('multi-currency reporting', () {
    late AppDatabase db;
    late AppProvider app;

    setUp(() async {
      db = AppDatabase.memory();
      app = AppProvider(db, 'currency-test-device');
      await app.initialize();
      // These conversion cases use an explicit USD reporting base so the
      // expected amounts stay independent of the product default (INR).
      await app.preferences.setCurrency('USD');
      await AccountRepository(
        db,
        'currency-test-device',
      ).add(name: 'USD base', type: AccountType.bank, currencyCode: 'USD');
      await app.accounts.reloadAccountCurrencies();
      expect(app.error, isNull);
    });

    tearDown(() async {
      app.dispose();
      await db.close();
    });

    Future<String> addExpense(String accountId, int cents) =>
        TransactionRepository(db, 'currency-test-device').add(
          TransactionInput(
            amountCents: cents,
            type: TransactionType.expense,
            categoryId: app.categories.categories.first.id,
            accountId: accountId,
            note: 'expense',
            occurredAt: DateTime(DateTime.now().year, DateTime.now().month, 5),
          ),
        );

    test(
      'accounts with another currency convert into the display base',
      () async {
        final usd = app.accounts.accounts.firstWhere(
          (a) => a.currencyCode == 'USD',
        );
        final eurId = await AccountRepository(db, 'currency-test-device').add(
          name: 'Euro wallet',
          type: AccountType.wallet,
          currencyCode: 'EUR',
        );
        await app.accounts.reloadAccountCurrencies();
        await addExpense(usd.id, 10000); // $100
        await addExpense(eurId, 10000); // €100

        // Cached rate: 1 USD = 2 EUR, so €100 is $50.
        await db.exchangeRatesDao.upsert(
          ExchangeRatesCompanion(
            currencyCode: const Value('EUR'),
            rateToBase: const Value(2.0),
            fetchedAt: Value(DateTime.now()),
          ),
        );
        app.preferences.exchangeRates
          ..clear()
          ..addAll(await ExchangeRateService(db).cachedRates());
        await app.refreshAll();

        expect(
          app.accounts.accountCurrency(eurId, app.preferences.currencyCode),
          'EUR',
        );
        expect(app.inBase(10000, 'EUR'), 5000);
        expect(app.snapshot.monthExpense, 15000);
        expect(app.snapshot.allTotals[TransactionType.expense], 15000);
        expect(app.snapshot.balanceCents, -15000);
        expect(
          app.budgets.categorySpend.values.fold<int>(
            0,
            (sum, value) => sum + value,
          ),
          15000,
        );

        final converted = app.inBaseTransactions(
          await db.transactionsDao.allActive(),
        );
        expect(
          converted.map((row) => row.amountCents),
          containsAll([10000, 5000]),
        );
        expect(
          converted.firstWhere((row) => row.accountId == eurId).id,
          isNotEmpty,
        );
      },
    );

    test(
      'changing the display currency re-bases every account amount',
      () async {
        final usd = app.accounts.accounts.firstWhere(
          (a) => a.currencyCode == 'USD',
        );
        final eurId = await AccountRepository(db, 'currency-test-device').add(
          name: 'Euro wallet',
          type: AccountType.wallet,
          currencyCode: 'EUR',
        );
        await app.accounts.reloadAccountCurrencies();
        await addExpense(usd.id, 10000);
        await addExpense(eurId, 10000);

        await db.exchangeRatesDao.upsert(
          ExchangeRatesCompanion(
            currencyCode: const Value('EUR'),
            rateToBase: const Value(2.0),
            fetchedAt: Value(DateTime.now()),
          ),
        );
        app.preferences.exchangeRates
          ..clear()
          ..addAll(await ExchangeRateService(db).cachedRates());

        await app.preferences.setCurrency('EUR');
        expect(app.preferences.baseCurrency, 'EUR');
        // $100 -> €200, the €100 account stays €100.
        expect(app.snapshot.monthExpense, 30000);
        expect(app.snapshot.balanceCents, -30000);
      },
    );

    test('last-known rate is used when the device is offline', () async {
      final eurId = await AccountRepository(
        db,
        'currency-test-device',
      ).add(name: 'Euro wallet', type: AccountType.wallet, currencyCode: 'EUR');
      await app.accounts.reloadAccountCurrencies();
      await addExpense(eurId, 10000);

      // No refresh() call: only the persisted cached rate is available.
      await db.exchangeRatesDao.upsert(
        ExchangeRatesCompanion(
          currencyCode: const Value('EUR'),
          rateToBase: const Value(4.0),
          fetchedAt: Value(DateTime(2026, 1, 1)),
        ),
      );
      app.preferences.exchangeRates
        ..clear()
        ..addAll(await ExchangeRateService(db).cachedRates());
      await app.refreshAll();

      expect(app.snapshot.monthExpense, 2500);
      expect(app.inBase(10000, 'EUR'), 2500);
    });
  });
}
