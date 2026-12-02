import 'package:drift/drift.dart';

import 'package:expense_manager/core/constants/app.dart';
import 'package:expense_manager/core/utils.dart';

/// Metadata shared by every synchronized entity.
///
/// `baseSnapshot` is the record as last seen in the cloud. Together with the
/// per-field revision map it enables three-way conflict resolution locally,
/// without having to call Supabase while the UI is rendering.
mixin SyncColumns on Table {
  TextColumn get id => text().clientDefault(AppUtils.newId)();
  TextColumn get userId => text().withDefault(const Constant(localUserId))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get updatedAt => dateTime().clientDefault(DateTime.now)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus => text().withDefault(const Constant('synced'))();
  TextColumn get baseSnapshot => text().withDefault(const Constant('{}'))();
  TextColumn get fieldRevisions => text().withDefault(const Constant('{}'))();
  DateTimeColumn get baseUpdatedAt => dateTime().nullable()();
}
