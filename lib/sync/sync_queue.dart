import 'package:expense_manager/core/settings_keys.dart';
import 'package:expense_manager/core/utils.dart';
import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:expense_manager/data/local/app_database.dart';

/// Shared bookkeeping for local-first writes.
class SyncMetadata {
  SyncMetadata(this.db, this.deviceId);

  final AppDatabase db;
  final String deviceId;

  Future<String> userId() async =>
      await db.settingsDao.value(SettingsKeys.userId) ?? 'local';

  Map<String, dynamic> baseOf(String raw) => AppUtils.decodeMap(raw);

  Map<String, FieldRevision> revisionsOf(String raw) =>
      ConflictResolver.parseRevisions(raw);

  /// Records that a set of fields changed now, preserving older revisions.
  String touchRevisions(String raw, Set<String> fields, [DateTime? at]) {
    final revisions = revisionsOf(raw);
    final now = at ?? DateTime.now();
    for (final field in fields) {
      revisions[field] = FieldRevision(now, deviceId);
    }
    return ConflictResolver.encodeRevisions(revisions);
  }

  String revisionsForCreate(Map<String, dynamic> fields, [DateTime? at]) {
    final now = at ?? DateTime.now();
    return ConflictResolver.encodeRevisions({
      for (final key in fields.keys) key: FieldRevision(now, deviceId),
    });
  }

  Future<void> enqueue(String entity, String id, String operation) => db
      .syncQueueDao
      .enqueue(entity: entity, entityId: id, operation: operation);
}
