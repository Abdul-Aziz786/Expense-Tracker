import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/app.dart';

import 'package:expense_manager/core/constants/currencies.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/core/theme.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/models/transaction_entity.dart';
import 'package:expense_manager/data/repositories/backup_validator.dart';

/// A restored row that must be queued for upload after import.
class PendingSyncWrite {
  const PendingSyncWrite({required this.entity, required this.id});

  final String entity;
  final String id;
}

class BackupService {
  BackupService(this.db, this.deviceId);

  final AppDatabase db;
  final String deviceId;
  late final settings = SettingsRepository(db);
  final validator = const BackupValidator();

  Future<Map<String, dynamic>> exportJson() async {
    return {
      'version': backupVersion,
      'transactions': (await db.transactionsDao.allActive())
          .map(
            (t) => {
              'id': t.id,
              'userId': t.userId,
              'type': t.type,
              'amountCents': t.amountCents,
              'categoryId': t.categoryId,
              'accountId': t.accountId,
              'note': t.note,
              'occurredAt': t.occurredAt.toUtc().toIso8601String(),
              'attachmentPath': t.attachmentPath,
              'isRecurring': t.isRecurring,
              'recurringRuleId': t.recurringRuleId,
            },
          )
          .toList(),
      'categories': (await db.categoriesDao.all())
          .map(
            (c) => {
              'id': c.id,
              'name': c.name,
              'type': c.type,
              'iconName': c.iconName,
              'colorValue': c.colorValue,
              'archived': c.archived,
              'isCustom': c.isCustom,
              'sortOrder': c.sortOrder,
            },
          )
          .toList(),
      'accounts': (await db.accountsDao.all())
          .map(
            (a) => {
              'id': a.id,
              'name': a.name,
              'type': a.type,
              'currencyCode': a.currencyCode,
              'isDefault': a.isDefault,
              'colorValue': a.colorValue,
              'note': a.note,
            },
          )
          .toList(),
      'budgets': (await db.select(db.budgets).get())
          .map(
            (b) => {
              'id': b.id,
              'monthKey': b.monthKey,
              'amountCents': b.amountCents,
            },
          )
          .toList(),
      'categoryBudgets': (await db.select(db.categoryBudgets).get())
          .map(
            (b) => {
              'id': b.id,
              'monthKey': b.monthKey,
              'categoryId': b.categoryId,
              'amountCents': b.amountCents,
            },
          )
          .toList(),
      'recurringRules': (await db.recurringDao.all())
          .map(
            (r) => {
              'id': r.id,
              'name': r.name,
              'type': r.type,
              'amountCents': r.amountCents,
              'categoryId': r.categoryId,
              'accountId': r.accountId,
              'note': r.note,
              'frequency': r.frequency,
              'nextRunDate': r.nextRunDate.toUtc().toIso8601String(),
              'lastCreatedAt': r.lastCreatedAt?.toUtc().toIso8601String(),
              'isActive': r.isActive,
            },
          )
          .toList(),
      'goals': (await db.goalsDao.all())
          .map(
            (g) => {
              'id': g.id,
              'name': g.name,
              'targetCents': g.targetCents,
              'savedCents': g.savedCents,
              'targetDate': g.targetDate?.toUtc().toIso8601String(),
              'iconName': g.iconName,
            },
          )
          .toList(),
      'settings': {
        'currency': await settings.currency(),
        'themeMode': (await settings.themeMode()).wireValue,
      },
    };
  }

  Future<String> exportJsonString() async =>
      const JsonEncoder.withIndent('  ').convert(await exportJson());

  /// Validates first, then replaces local data in one transaction.
  Future<void> importJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Backup must be a JSON object');
    }
    final errors = validator.validate(decoded);
    if (errors.isNotEmpty) {
      throw FormatException(errors.join('\n'));
    }
    final userId = await settings.userId() ?? localUserId;
    final now = DateTime.now();
    final pending = <PendingSyncWrite>[];
    String revisions(Map<String, dynamic> data) =>
        ConflictResolver.encodeRevisions({
          for (final key in data.keys) key: FieldRevision(now, deviceId),
        });

    await db.transaction(() async {
      await db.delete(db.transactions).go();
      await db.delete(db.accounts).go();
      await db.delete(db.categories).go();
      await db.delete(db.budgets).go();
      await db.delete(db.categoryBudgets).go();
      await db.delete(db.goals).go();
      await db.delete(db.recurringRules).go();
      await db.delete(db.syncQueue).go();

      for (final rawAccount in decoded['accounts'] as List) {
        final a = Map<String, dynamic>.from(rawAccount as Map);
        final data = {
          'name': a['name'] ?? '',
          'type': a['type'] ?? 'cash',
          'currencyCode': a['currencyCode'] ?? defaultCurrency,
          'isDefault': a['isDefault'] ?? false,
          'colorValue': a['colorValue'],
          'note': a['note'] ?? '',
        };
        final id = (a['id'] as String?) ?? AppUtils.newId();
        await db.accountsDao.upsert(
          AccountsCompanion(
            id: Value(id),
            userId: Value(userId),
            name: Value(data['name'] as String),
            type: Value(data['type'] as String),
            currencyCode: Value(data['currencyCode'] as String),
            isDefault: Value(data['isDefault'] as bool),
            colorValue: Value(data['colorValue'] as int?),
            note: Value(data['note'] as String),
            createdAt: Value(now),
            updatedAt: Value(now),
            deletedAt: const Value(null),
            syncStatus: Value(SyncStatus.pendingCreate.name),
            baseSnapshot: const Value('{}'),
            fieldRevisions: Value(revisions(data)),
            baseUpdatedAt: const Value(null),
          ),
        );
        pending.add(PendingSyncWrite(entity: 'accounts', id: id));
      }
      for (final rawCategory in decoded['categories'] as List) {
        final c = Map<String, dynamic>.from(rawCategory as Map);
        final data = {
          'name': c['name'] ?? '',
          'type': c['type'] ?? 'expense',
          'iconName': c['iconName'] ?? 'category',
          'colorValue': c['colorValue'],
          'archived': c['archived'] ?? false,
          'isCustom': c['isCustom'] ?? true,
          'sortOrder': c['sortOrder'] ?? 0,
        };
        final id = (c['id'] as String?) ?? AppUtils.newId();
        await db.categoriesDao.upsert(
          CategoriesCompanion(
            id: Value(id),
            userId: Value(userId),
            name: Value(data['name'] as String),
            type: Value(data['type'] as String),
            iconName: Value(data['iconName'] as String),
            colorValue: Value(data['colorValue'] as int?),
            archived: Value(data['archived'] as bool),
            isCustom: Value(data['isCustom'] as bool),
            sortOrder: Value(data['sortOrder'] as int),
            createdAt: Value(now),
            updatedAt: Value(now),
            deletedAt: const Value(null),
            syncStatus: Value(SyncStatus.pendingCreate.name),
            baseSnapshot: const Value('{}'),
            fieldRevisions: Value(revisions(data)),
            baseUpdatedAt: const Value(null),
          ),
        );
        pending.add(PendingSyncWrite(entity: 'categories', id: id));
      }
      for (final rawTx in decoded['transactions'] as List) {
        final t = Map<String, dynamic>.from(rawTx as Map);
        final data = {
          'amountCents': t['amountCents'],
          'type': t['type'],
          'categoryId': t['categoryId'] ?? '',
          'accountId': t['accountId'] ?? '',
          'note': t['note'] ?? '',
          'occurredAt': t['occurredAt'],
          'attachmentPath': t['attachmentPath'],
          'isRecurring': t['isRecurring'] ?? false,
          'recurringRuleId': t['recurringRuleId'],
        };
        final id = (t['id'] as String?) ?? AppUtils.newId();
        await db.transactionsDao.upsert(
          TransactionsCompanion(
            id: Value(id),
            userId: Value(userId),
            accountId: Value(data['accountId'] as String),
            categoryId: Value(data['categoryId'] as String),
            type: Value(data['type'] as String),
            amountCents: Value((data['amountCents'] as num).toInt()),
            note: Value(data['note'] as String),
            occurredAt: Value(DateTime.parse(data['occurredAt'] as String)),
            attachmentPath: Value(data['attachmentPath'] as String?),
            isRecurring: Value(data['isRecurring'] as bool),
            recurringRuleId: Value(data['recurringRuleId'] as String?),
            createdAt: Value(now),
            updatedAt: Value(now),
            deletedAt: const Value(null),
            syncStatus: Value(SyncStatus.pendingCreate.name),
            baseSnapshot: const Value('{}'),
            fieldRevisions: Value(revisions(data)),
            baseUpdatedAt: const Value(null),
          ),
        );
        pending.add(PendingSyncWrite(entity: 'transactions', id: id));
      }
      for (final rawBudget in decoded['budgets'] as List) {
        final b = Map<String, dynamic>.from(rawBudget as Map);
        final id = (b['id'] as String?) ?? AppUtils.newId();
        await db.budgetsDao.upsertBudget(
          BudgetsCompanion(
            id: Value(id),
            userId: Value(userId),
            monthKey: Value(b['monthKey'] as String),
            amountCents: Value((b['amountCents'] as num).toInt()),
            createdAt: Value(now),
            updatedAt: Value(now),
            deletedAt: const Value(null),
            syncStatus: Value(SyncStatus.pendingCreate.name),
            baseSnapshot: const Value('{}'),
            fieldRevisions: Value(revisions({'amountCents': b['amountCents']})),
            baseUpdatedAt: const Value(null),
          ),
        );
        pending.add(PendingSyncWrite(entity: 'budgets', id: id));
      }
      for (final rawCategoryBudget
          in (decoded['categoryBudgets'] as List?) ?? const <Object>[]) {
        final b = Map<String, dynamic>.from(rawCategoryBudget as Map);
        final id = (b['id'] as String?) ?? AppUtils.newId();
        final data = {
          'monthKey': b['monthKey'] ?? '',
          'categoryId': b['categoryId'] ?? '',
          'amountCents': b['amountCents'] ?? 0,
        };
        await db.budgetsDao.upsertCategoryBudget(
          CategoryBudgetsCompanion(
            id: Value(id),
            userId: Value(userId),
            monthKey: Value(data['monthKey'] as String),
            categoryId: Value(data['categoryId'] as String),
            amountCents: Value((data['amountCents'] as num).toInt()),
            createdAt: Value(now),
            updatedAt: Value(now),
            deletedAt: const Value(null),
            syncStatus: Value(SyncStatus.pendingCreate.name),
            baseSnapshot: const Value('{}'),
            fieldRevisions: Value(revisions(data)),
            baseUpdatedAt: const Value(null),
          ),
        );
        pending.add(PendingSyncWrite(entity: 'categoryBudgets', id: id));
      }
      for (final rawGoal in decoded['goals'] as List) {
        final g = Map<String, dynamic>.from(rawGoal as Map);
        final targetDate = g['targetDate'] == null
            ? null
            : DateTime.tryParse(g['targetDate'] as String);
        final id = (g['id'] as String?) ?? AppUtils.newId();
        await db.goalsDao.upsert(
          GoalsCompanion(
            id: Value(id),
            userId: Value(userId),
            name: Value(g['name'] as String? ?? 'Goal'),
            targetCents: Value((g['targetCents'] as num?)?.toInt() ?? 0),
            savedCents: Value((g['savedCents'] as num?)?.toInt() ?? 0),
            targetDate: Value(targetDate),
            iconName: Value(g['iconName'] as String? ?? 'savings'),
            createdAt: Value(now),
            updatedAt: Value(now),
            deletedAt: const Value(null),
            syncStatus: Value(SyncStatus.pendingCreate.name),
            baseSnapshot: const Value('{}'),
            fieldRevisions: Value(revisions(g)),
            baseUpdatedAt: const Value(null),
          ),
        );
        pending.add(PendingSyncWrite(entity: 'goals', id: id));
      }
      for (final rawRule
          in (decoded['recurringRules'] as List?) ?? const <Object>[]) {
        final r = Map<String, dynamic>.from(rawRule as Map);
        final id = (r['id'] as String?) ?? AppUtils.newId();
        final data = {
          'name': r['name'] ?? '',
          'type': r['type'] ?? 'expense',
          'amountCents': r['amountCents'] ?? 0,
          'categoryId': r['categoryId'] ?? '',
          'accountId': r['accountId'] ?? '',
          'note': r['note'] ?? '',
          'frequency': r['frequency'] ?? 'monthly',
          'nextRunDate': r['nextRunDate'],
          'isActive': r['isActive'] ?? true,
        };
        await db.recurringDao.upsert(
          RecurringRulesCompanion(
            id: Value(id),
            userId: Value(userId),
            name: Value(data['name'] as String),
            type: Value(data['type'] as String),
            amountCents: Value((data['amountCents'] as num).toInt()),
            categoryId: Value(data['categoryId'] as String),
            accountId: Value(data['accountId'] as String),
            note: Value(data['note'] as String),
            frequency: Value(data['frequency'] as String),
            nextRunDate: Value(DateTime.parse(data['nextRunDate'] as String)),
            lastCreatedAt: Value(
              r['lastCreatedAt'] == null
                  ? null
                  : DateTime.parse(r['lastCreatedAt'] as String),
            ),
            isActive: Value(data['isActive'] as bool),
            createdAt: Value(now),
            updatedAt: Value(now),
            deletedAt: const Value(null),
            syncStatus: Value(SyncStatus.pendingCreate.name),
            baseSnapshot: const Value('{}'),
            fieldRevisions: Value(revisions(data)),
            baseUpdatedAt: const Value(null),
          ),
        );
        pending.add(PendingSyncWrite(entity: 'recurringRules', id: id));
      }
      final settingsMap = Map<String, dynamic>.from(decoded['settings'] as Map);
      if (settingsMap['currency'] != null) {
        await settings.set(
          SettingsKeys.currency,
          settingsMap['currency'] as String,
        );
      }
      if (settingsMap['themeMode'] != null) {
        final mode = ThemeModePreferenceX.fromWire(
          (settingsMap['themeMode'] as num).toInt(),
        );
        await settings.setThemeMode(mode);
      }
      await settings.setBool(SettingsKeys.seeded, true);
      for (final entry in pending) {
        await db.syncQueueDao.enqueue(
          entity: entry.entity,
          entityId: entry.id,
          operation: 'create',
        );
      }
    });
  }

  Future<String> exportCsv(List<Transaction> transactions) =>
      exportCsvEntities(transactions.map(TransactionEntity.fromRow).toList());

  /// CSV rendering works on the pure transaction read model so the domain
  /// boundary does not need to know about Drift rows.
  Future<String> exportCsvEntities(List<TransactionEntity> transactions) async {
    final rows = <List<dynamic>>[
      ['Date', 'Type', 'Category', 'Account', 'Amount', 'Note'],
    ];
    for (final tx in transactions) {
      final category = await db.categoriesDao.findById(tx.categoryId);
      final account = await db.accountsDao.findById(tx.accountId);
      rows.add([
        tx.occurredAt.toIso8601String().substring(0, 10),
        tx.type == TransactionType.income ? 'Income' : 'Expense',
        category?.name ?? '',
        account?.name ?? '',
        (tx.amountCents / 100).toStringAsFixed(2),
        tx.note,
      ]);
    }
    return Csv(lineDelimiter: '\n').encode(rows);
  }

  Future<String> exportTransactionsCsv() async =>
      exportCsv(await db.transactionsDao.allActive());
}
