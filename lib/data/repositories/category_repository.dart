import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/categories.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/sync/sync_queue.dart';

class CategoryRepository {
  CategoryRepository(this.db, this.deviceId);

  final AppDatabase db;
  final String deviceId;
  late final sync = SyncMetadata(db, deviceId);

  Stream<List<Category>> watchAll() => db.categoriesDao.watchAll();

  Future<List<Category>> all() => db.categoriesDao.all();

  Future<Category?> find(String id) => db.categoriesDao.findById(id);

  /// Creates the category when [id] is null or unknown, otherwise updates it.
  /// A new category ignores [id] and [archived], as it always has.
  Future<void> save({
    String? id,
    required String name,
    required TransactionType type,
    required String iconName,
    int? colorValue,
    bool archived = false,
  }) async {
    final existing = id == null ? null : await find(id);
    if (existing == null) {
      await add(
        name: name,
        type: type,
        iconName: iconName,
        colorValue: colorValue,
      );
      return;
    }
    await update(
      existing,
      name: name,
      type: type,
      iconName: iconName,
      colorValue: colorValue,
      archived: archived,
    );
  }

  Future<String> add({
    required String name,
    required TransactionType type,
    String iconName = 'category',
    int? colorValue,
    String? id,
    bool queueForSync = true,
  }) async {
    final now = DateTime.now();
    id ??= AppUtils.newId();
    final existing = await all();
    final fields = {
      'name': name,
      'type': type.name,
      'iconName': iconName,
      'colorValue': colorValue,
      'archived': false,
      'isCustom': true,
      'sortOrder': existing.length,
    };
    await db.categoriesDao.upsert(
      CategoriesCompanion(
        id: Value(id),
        userId: Value(await sync.userId()),
        name: Value(name),
        type: Value(type.name),
        iconName: Value(iconName),
        colorValue: Value(colorValue),
        archived: const Value(false),
        isCustom: const Value(true),
        sortOrder: Value(existing.length),
        createdAt: Value(now),
        updatedAt: Value(now),
        deletedAt: const Value(null),
        syncStatus: Value(
          queueForSync ? SyncStatus.pendingCreate.name : SyncStatus.synced.name,
        ),
        baseSnapshot: Value(queueForSync ? '{}' : jsonEncode(fields)),
        fieldRevisions: Value(
          queueForSync ? sync.revisionsForCreate(fields, now) : '{}',
        ),
        baseUpdatedAt: const Value(null),
      ),
    );
    if (queueForSync) await sync.enqueue('categories', id, 'create');
    return id;
  }

  Future<void> update(
    Category category, {
    required String name,
    required TransactionType type,
    required String iconName,
    required int? colorValue,
    required bool archived,
  }) async {
    final now = DateTime.now();
    final changed = ConflictResolver.changedFields(
      sync.baseOf(category.baseSnapshot),
      {
        'name': name,
        'type': type.name,
        'iconName': iconName,
        'colorValue': colorValue,
        'archived': archived,
      },
    );
    await db.categoriesDao.upsert(
      CategoriesCompanion(
        id: Value(category.id),
        userId: Value(category.userId),
        name: Value(name),
        type: Value(type.name),
        iconName: Value(iconName),
        colorValue: Value(colorValue),
        archived: Value(archived),
        isCustom: Value(category.isCustom),
        sortOrder: Value(category.sortOrder),
        createdAt: Value(category.createdAt),
        updatedAt: Value(now),
        deletedAt: Value(category.deletedAt),
        syncStatus: Value(
          category.syncStatus == SyncStatus.pendingCreate.name
              ? SyncStatus.pendingCreate.name
              : SyncStatus.pendingUpdate.name,
        ),
        baseSnapshot: Value(category.baseSnapshot),
        fieldRevisions: Value(
          sync.touchRevisions(category.fieldRevisions, changed, now),
        ),
        baseUpdatedAt: Value(category.baseUpdatedAt),
      ),
    );
    await sync.enqueue('categories', category.id, 'update');
  }

  Future<void> softDelete(Category category) async {
    await db.categoriesDao.upsert(
      CategoriesCompanion(
        id: Value(category.id),
        userId: Value(category.userId),
        name: Value(category.name),
        type: Value(category.type),
        iconName: Value(category.iconName),
        colorValue: Value(category.colorValue),
        archived: const Value(true),
        isCustom: Value(category.isCustom),
        sortOrder: Value(category.sortOrder),
        createdAt: Value(category.createdAt),
        updatedAt: Value(DateTime.now()),
        deletedAt: Value(DateTime.now()),
        syncStatus: Value(SyncStatus.pendingDelete.name),
        baseSnapshot: Value(category.baseSnapshot),
        fieldRevisions: Value(
          sync.touchRevisions(category.fieldRevisions, {'deletedAt'}),
        ),
        baseUpdatedAt: Value(category.baseUpdatedAt),
      ),
    );
    await sync.enqueue('categories', category.id, 'delete');
  }

  Map<String, dynamic> _defaultFields(
    DefaultCategory spec, {
    required int sortOrder,
  }) => {
    'name': spec.name,
    'type': spec.type.name,
    'iconName': spec.iconName,
    'colorValue': spec.colorValue,
    'archived': false,
    'isCustom': true,
    'sortOrder': sortOrder,
  };

  /// Built-in categories use deterministic ids so another device for the same
  /// owner merges cloud customisations instead of creating a duplicate set.
  /// Cloud ids are owner-scoped because they are globally unique and RLS
  /// forbids updating another account's row. User-created rows keep random ids.
  /// Like accounts, defaults start as `synced` until the first pull.
  Future<void> seedDefaults({bool queueForSync = false}) async {
    final existing = {for (final row in await all()) row.id: row};
    final userId = await sync.userId();
    final defaults = [...defaultExpenseCategories, ...defaultIncomeCategories];
    for (var index = 0; index < defaults.length; index++) {
      final spec = defaults[index];
      final scopedId = defaultCategoryIdFor(userId, spec.type, spec.name);
      final legacyId = AppUtils.stableId(
        'default-category:${spec.type.name}:${spec.name}',
      );
      final row = existing[scopedId] ?? existing[legacyId];
      final id = row?.id ?? scopedId;
      final fields = _defaultFields(spec, sortOrder: index);
      if (row == null) {
        await add(
          id: id,
          name: spec.name,
          type: spec.type,
          iconName: spec.iconName,
          colorValue: spec.colorValue,
          queueForSync: queueForSync,
        );
        continue;
      }
      final unchanged =
          row.name == spec.name &&
          row.type == spec.type.name &&
          row.iconName == spec.iconName &&
          row.colorValue == spec.colorValue &&
          !row.archived &&
          row.isCustom &&
          row.sortOrder == index &&
          row.deletedAt == null &&
          row.userId == userId;
      // Keep customized defaults (including ones pulled from the cloud) as-is.
      if (!unchanged) continue;
      if (row.syncStatus == SyncStatus.synced.name &&
          row.fieldRevisions.isEmpty &&
          row.baseSnapshot == jsonEncode(fields)) {
        continue;
      }
      await db.categoriesDao.upsert(
        CategoriesCompanion(
          id: Value(id),
          userId: Value(userId),
          name: Value(spec.name),
          type: Value(spec.type.name),
          iconName: Value(spec.iconName),
          colorValue: Value(spec.colorValue),
          archived: const Value(false),
          isCustom: const Value(true),
          sortOrder: Value(index),
          createdAt: Value(row.createdAt),
          updatedAt: Value(row.updatedAt),
          deletedAt: const Value(null),
          syncStatus: const Value('synced'),
          baseSnapshot: Value(jsonEncode(fields)),
          fieldRevisions: const Value('{}'),
          baseUpdatedAt: Value(row.baseUpdatedAt),
        ),
      );
      await db.syncQueueDao.dequeueEntity('categories', id);
    }
  }
}
