import 'package:expense_manager/sync/conflict_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const resolver = ConflictResolver();

  FieldRevision at(String iso, [String device = 'A']) =>
      FieldRevision(DateTime.parse(iso), device);

  group('three-way merge', () {
    test('non-conflicting field edits on both sides both survive', () {
      final base = {'note': 'old', 'amountCents': 1000};
      final outcome = resolver.resolve(
        base: base,
        local: {'note': 'new note', 'amountCents': 1000},
        remote: {'note': 'old', 'amountCents': 2500},
      );

      expect(outcome.merged['note'], 'new note');
      expect(outcome.merged['amountCents'], 2500);
      expect(outcome.conflictingFields, isEmpty);
    });

    test('a field changed on only one side always wins', () {
      final outcome = resolver.resolve(
        base: {'note': 'old'},
        local: {'note': 'old'},
        remote: {'note': 'remote note'},
      );
      expect(outcome.merged['note'], 'remote note');
    });

    test('identical edits on both sides are not conflicts', () {
      final outcome = resolver.resolve(
        base: {'note': 'old'},
        local: {'note': 'same'},
        remote: {'note': 'same'},
      );
      expect(outcome.merged['note'], 'same');
      expect(outcome.conflictingFields, isEmpty);
    });

    test('same-field conflicts use per-field LWW', () {
      final outcome = resolver.resolve(
        base: {'note': 'old'},
        local: {'note': 'local edit'},
        remote: {'note': 'remote edit'},
        localRevisions: {'note': at('2026-01-02T10:00:00Z')},
        remoteRevisions: {'note': at('2026-01-03T10:00:00Z', 'B')},
      );

      expect(outcome.merged['note'], 'remote edit');
      expect(outcome.conflictingFields, {'note'});
    });

    test('equal revision times use stable device tie-breaker', () {
      final outcome = resolver.resolve(
        base: {'note': 'old'},
        local: {'note': 'A wins'},
        remote: {'note': 'B loses'},
        localRevisions: {'note': at('2026-01-02T10:00:00Z', 'Z')},
        remoteRevisions: {'note': at('2026-01-02T10:00:00Z', 'A')},
      );
      expect(outcome.merged['note'], 'A wins');
    });

    test('system fields are never merged as data fields', () {
      final outcome = resolver.resolve(
        base: {},
        local: {'syncStatus': 'pendingUpdate', 'note': 'x'},
        remote: {'syncStatus': 'synced', 'note': 'x'},
      );
      expect(outcome.merged.containsKey('syncStatus'), isFalse);
      expect(outcome.merged['note'], 'x');
    });
  });

  group('delete policy', () {
    test('delete from either side wins without provenance', () {
      expect(
        resolver.shouldStayDeleted(localDeleted: true, remoteDeleted: false),
        isTrue,
      );
      expect(
        resolver.shouldStayDeleted(localDeleted: false, remoteDeleted: true),
        isTrue,
      );
      expect(
        resolver.shouldStayDeleted(localDeleted: false, remoteDeleted: false),
        isFalse,
      );
    });

    test('a newer local restore beats an older remote tombstone', () {
      expect(
        resolver.shouldStayDeleted(
          localDeleted: false,
          remoteDeleted: true,
          localDeletedRevision: at('2026-01-03T10:00:00Z'),
          remoteDeletedRevision: at('2026-01-02T10:00:00Z', 'B'),
        ),
        isFalse,
      );
      expect(
        resolver.shouldStayDeleted(
          localDeleted: true,
          remoteDeleted: false,
          localDeletedRevision: at('2026-01-02T10:00:00Z'),
          remoteDeletedRevision: at('2026-01-03T10:00:00Z', 'B'),
        ),
        isFalse,
        reason: 'a newer remote restore must resurrect the row too',
      );
    });
  });

  group('revision encoding', () {
    test('revisions round-trip through JSON', () {
      final encoded = ConflictResolver.encodeRevisions({
        'note': at('2026-01-02T10:00:00Z', 'device-1'),
      });
      final decoded = ConflictResolver.parseRevisions(encoded);
      expect(decoded['note']!.deviceId, 'device-1');
      expect(
        decoded['note']!.changedAt.toIso8601String(),
        '2026-01-02T10:00:00.000Z',
      );
    });

    test('malformed metadata is ignored instead of throwing', () {
      expect(ConflictResolver.parseRevisions('not json'), isEmpty);
    });
  });
}
