import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/constants/enums.dart';

enum FieldKind { string, integer, boolean, date }

const _sentinel = Object();

class SyncField {
  const SyncField(this.name, this.wireName, this.kind);

  final String name;
  final String wireName;
  final FieldKind kind;
}

class EntitySpec {
  const EntitySpec(this.entity, this.table, this.fields);

  final String entity;
  final String table;
  final List<SyncField> fields;
}

const transactionFields = <SyncField>[
  SyncField('amountCents', 'amount_cents', FieldKind.integer),
  SyncField('type', 'type', FieldKind.string),
  SyncField('categoryId', 'category_id', FieldKind.string),
  SyncField('accountId', 'account_id', FieldKind.string),
  SyncField('note', 'note', FieldKind.string),
  SyncField('occurredAt', 'occurred_at', FieldKind.date),
  SyncField('attachmentPath', 'attachment_path', FieldKind.string),
  SyncField('isRecurring', 'is_recurring', FieldKind.boolean),
  SyncField('recurringRuleId', 'recurring_rule_id', FieldKind.string),
];

const accountFields = <SyncField>[
  SyncField('name', 'name', FieldKind.string),
  SyncField('type', 'type', FieldKind.string),
  SyncField('currencyCode', 'currency_code', FieldKind.string),
  SyncField('isDefault', 'is_default', FieldKind.boolean),
  SyncField('colorValue', 'color_value', FieldKind.integer),
  SyncField('note', 'note', FieldKind.string),
];

const categoryFields = <SyncField>[
  SyncField('name', 'name', FieldKind.string),
  SyncField('type', 'type', FieldKind.string),
  SyncField('iconName', 'icon_name', FieldKind.string),
  SyncField('colorValue', 'color_value', FieldKind.integer),
  SyncField('archived', 'archived', FieldKind.boolean),
  SyncField('isCustom', 'is_custom', FieldKind.boolean),
  SyncField('sortOrder', 'sort_order', FieldKind.integer),
];

const budgetFields = <SyncField>[
  SyncField('monthKey', 'month_key', FieldKind.string),
  SyncField('amountCents', 'amount_cents', FieldKind.integer),
];

const categoryBudgetFields = <SyncField>[
  SyncField('monthKey', 'month_key', FieldKind.string),
  SyncField('categoryId', 'category_id', FieldKind.string),
  SyncField('amountCents', 'amount_cents', FieldKind.integer),
];

const goalFields = <SyncField>[
  SyncField('name', 'name', FieldKind.string),
  SyncField('targetCents', 'target_cents', FieldKind.integer),
  SyncField('savedCents', 'saved_cents', FieldKind.integer),
  SyncField('targetDate', 'target_date', FieldKind.date),
  SyncField('iconName', 'icon_name', FieldKind.string),
];

const recurringFields = <SyncField>[
  SyncField('name', 'name', FieldKind.string),
  SyncField('type', 'type', FieldKind.string),
  SyncField('amountCents', 'amount_cents', FieldKind.integer),
  SyncField('categoryId', 'category_id', FieldKind.string),
  SyncField('accountId', 'account_id', FieldKind.string),
  SyncField('note', 'note', FieldKind.string),
  SyncField('frequency', 'frequency', FieldKind.string),
  SyncField('nextRunDate', 'next_run_date', FieldKind.date),
  SyncField('lastCreatedAt', 'last_created_at', FieldKind.date),
  SyncField('isActive', 'is_active', FieldKind.boolean),
];

const entitySpecs = <EntitySpec>[
  EntitySpec('transactions', 'transactions', transactionFields),
  EntitySpec('accounts', 'accounts', accountFields),
  EntitySpec('categories', 'categories', categoryFields),
  EntitySpec('budgets', 'budgets', budgetFields),
  EntitySpec('categoryBudgets', 'category_budgets', categoryBudgetFields),
  EntitySpec('goals', 'goals', goalFields),
  EntitySpec('recurringRules', 'recurring_rules', recurringFields),
];

class SyncRecord {
  SyncRecord({
    required this.entity,
    required this.id,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
    required this.syncStatus,
    required this.baseSnapshot,
    required this.fieldRevisions,
    required this.data,
    this.baseUpdatedAt,
  });

  final String entity;
  final String id;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;
  final String baseSnapshot;
  final String fieldRevisions;
  final Map<String, dynamic> data;
  final DateTime? baseUpdatedAt;

  bool get isDeleted => deletedAt != null;

  SyncRecord copyWith({
    String? entity,
    String? id,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
    Object? deletedAt = _sentinel,
    SyncStatus? syncStatus,
    String? baseSnapshot,
    String? fieldRevisions,
    DateTime? baseUpdatedAt,
    Map<String, dynamic>? data,
  }) {
    return SyncRecord(
      entity: entity ?? this.entity,
      id: id ?? this.id,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: identical(deletedAt, _sentinel)
          ? this.deletedAt
          : deletedAt as DateTime?,
      syncStatus: syncStatus ?? this.syncStatus,
      baseSnapshot: baseSnapshot ?? this.baseSnapshot,
      fieldRevisions: fieldRevisions ?? this.fieldRevisions,
      data: data ?? this.data,
      baseUpdatedAt: baseUpdatedAt,
    );
  }

  /// Builds the cloud representation of this record.
  ///
  /// [syncStatus] is local outbox state. Once a row reaches Supabase it has
  /// been accepted by the cloud, so the remote column is always `synced`.
  /// Deletions are represented by [deletedAt], never by a pending status.
  Map<String, dynamic> toWire() {
    final spec = entitySpecs.firstWhere((s) => s.entity == entity);
    final wire = <String, dynamic>{
      'id': id,
      'user_id': userId,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'deleted_at': deletedAt?.toUtc().toIso8601String(),
      'sync_status': SyncStatus.synced.wireValue,
      'base_snapshot': baseSnapshot,
      'field_revisions': fieldRevisions,
    };
    for (final field in spec.fields) {
      final value = data[field.name];
      wire[field.wireName] = switch (field.kind) {
        FieldKind.date =>
          value is DateTime ? value.toUtc().toIso8601String() : value,
        _ => value,
      };
    }
    return wire;
  }

  static SyncRecord fromWire(EntitySpec spec, Map<String, dynamic> wire) {
    final data = <String, dynamic>{};
    for (final field in spec.fields) {
      final value = wire[field.wireName];
      data[field.name] = switch (field.kind) {
        FieldKind.integer => value is num ? value.toInt() : value,
        FieldKind.boolean => value == true || value == 'true',
        FieldKind.date =>
          value == null
              ? null
              : DateTime.tryParse(value.toString()) ??
                    DateTime.fromMillisecondsSinceEpoch(0),
        _ => value,
      };
    }
    return SyncRecord(
      entity: spec.entity,
      id: wire['id'] as String,
      userId: (wire['user_id'] as String?) ?? localUserId,
      createdAt:
          DateTime.tryParse(wire['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt:
          DateTime.tryParse(wire['updated_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      deletedAt: wire['deleted_at'] == null
          ? null
          : DateTime.tryParse(wire['deleted_at'].toString()),
      syncStatus: SyncStatusX.fromWire(
        (wire['sync_status'] as String?) ?? 'synced',
      ),
      baseSnapshot: (wire['base_snapshot'] as String?) ?? '{}',
      fieldRevisions: (wire['field_revisions'] as String?) ?? '{}',
      data: data,
    );
  }
}
