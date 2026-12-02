import 'dart:convert';

/// Per-field provenance used for a three-way merge.
class FieldRevision {
  const FieldRevision(this.changedAt, this.deviceId);

  final DateTime changedAt;
  final String deviceId;

  Map<String, dynamic> toJson() => {
    'at': changedAt.toUtc().toIso8601String(),
    'device': deviceId,
  };

  factory FieldRevision.fromJson(Object? value) {
    if (value is Map<String, dynamic>) {
      final at = DateTime.tryParse(value['at'] as String? ?? '');
      if (at != null) {
        return FieldRevision(at, (value['device'] as String?) ?? 'unknown');
      }
    }
    return FieldRevision(DateTime.fromMillisecondsSinceEpoch(0), 'unknown');
  }
}

class ConflictOutcome {
  const ConflictOutcome(this.merged, this.conflictingFields);

  final Map<String, dynamic> merged;
  final Set<String> conflictingFields;
}

/// Pure, side-effect-free field-level conflict resolution.
///
/// * A field changed on only one side always survives.
/// * A field changed on both sides to the same value is accepted once.
/// * A true same-field conflict falls back to Last-Write-Wins using the
///   field's own revision timestamp, with `deviceId` as a deterministic
///   tie-breaker. This means a note edit on device A and an amount edit on
///   device B both survive; only genuinely competing edits use LWW.
class ConflictResolver {
  const ConflictResolver();

  static const systemFields = <String>{
    'id',
    'userId',
    'createdAt',
    'updatedAt',
    'deletedAt',
    'syncStatus',
    'baseSnapshot',
    'fieldRevisions',
    'baseUpdatedAt',
  };

  /// Deterministic ordering for provenance entries. Shared by field merges and
  /// tombstone/restore decisions so both use the same timestamp + device tie-break.
  static bool isNewerRevision(FieldRevision a, FieldRevision b) =>
      a.changedAt.isAfter(b.changedAt) ||
      (a.changedAt == b.changedAt && a.deviceId.compareTo(b.deviceId) > 0);

  ConflictOutcome resolve({
    required Map<String, dynamic> base,
    required Map<String, dynamic> local,
    required Map<String, dynamic> remote,
    Map<String, FieldRevision> localRevisions = const {},
    Map<String, FieldRevision> remoteRevisions = const {},
    Set<String>? fields,
  }) {
    final merged = <String, dynamic>{};
    final conflicts = <String>{};
    final keys = <String>{
      ...?fields,
      ...base.keys,
      ...local.keys,
      ...remote.keys,
    }..removeWhere(systemFields.contains);

    for (final key in keys) {
      final baseValue = base[key];
      final localValue = local[key];
      final remoteValue = remote[key];
      final localChanged = !_same(baseValue, localValue);
      final remoteChanged = !_same(baseValue, remoteValue);

      if (!localChanged && !remoteChanged) {
        merged[key] = localValue ?? remoteValue ?? baseValue;
      } else if (!localChanged) {
        merged[key] = remoteValue;
      } else if (!remoteChanged) {
        merged[key] = localValue;
      } else if (_same(localValue, remoteValue)) {
        merged[key] = localValue;
      } else {
        conflicts.add(key);
        final localRevision =
            localRevisions[key] ??
            FieldRevision(DateTime.fromMillisecondsSinceEpoch(0), '');
        final remoteRevision =
            remoteRevisions[key] ??
            FieldRevision(DateTime.fromMillisecondsSinceEpoch(0), '');
        merged[key] = isNewerRevision(localRevision, remoteRevision)
            ? localValue
            : remoteValue;
      }
    }
    return ConflictOutcome(merged, conflicts);
  }

  /// Soft-delete policy: a tombstone normally wins so an edit racing a delete
  /// cannot resurrect a record. A pending restore is the deliberate exception:
  /// when its `deletedAt` revision is newer than the remote tombstone, the
  /// restore wins and is pushed back on the next sync. Older metadata (or no
  /// revisions at all) keeps the conservative tombstone-wins behaviour.
  bool shouldStayDeleted({
    required bool localDeleted,
    required bool remoteDeleted,
    FieldRevision? localDeletedRevision,
    FieldRevision? remoteDeletedRevision,
  }) {
    if (localDeleted == remoteDeleted) return localDeleted;
    final localRevision =
        localDeletedRevision ??
        FieldRevision(DateTime.fromMillisecondsSinceEpoch(0), '');
    final remoteRevision =
        remoteDeletedRevision ??
        FieldRevision(DateTime.fromMillisecondsSinceEpoch(0), '');
    // Legacy rows have no deletedAt provenance; never guess that a restore
    // should beat a tombstone in that case.
    if (localRevision.changedAt == DateTime.fromMillisecondsSinceEpoch(0) &&
        remoteRevision.changedAt == DateTime.fromMillisecondsSinceEpoch(0)) {
      return true;
    }
    return isNewerRevision(localRevision, remoteRevision)
        ? localDeleted
        : remoteDeleted;
  }

  static Map<String, FieldRevision> parseRevisions(String json) {
    if (json.isEmpty) return const {};
    Object? decoded;
    try {
      decoded = jsonDecode(json);
    } catch (_) {
      // Corrupt metadata must never prevent a record from being merged.
      return const {};
    }
    if (decoded is! Map) return const {};
    return {
      for (final entry in decoded.entries)
        entry.key.toString(): FieldRevision.fromJson(entry.value),
    };
  }

  static String encodeRevisions(Map<String, FieldRevision> revisions) =>
      jsonEncode({
        for (final entry in revisions.entries) entry.key: entry.value.toJson(),
      });

  static Set<String> changedFields(
    Map<String, dynamic> base,
    Map<String, dynamic> current,
  ) {
    final fields = <String>{...base.keys, ...current.keys}
      ..removeWhere(systemFields.contains);
    return fields.where((key) => !_same(base[key], current[key])).toSet();
  }

  static bool _same(Object? a, Object? b) {
    if (a == b) return true;
    if (a is num && b is num) return a.toDouble() == b.toDouble();
    return false;
  }
}
