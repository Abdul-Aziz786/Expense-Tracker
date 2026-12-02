import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/remote/supabase_data_source.dart';
import 'package:expense_manager/data/repositories/account_repository.dart';
import 'package:expense_manager/data/repositories/category_repository.dart';
import 'package:expense_manager/data/repositories/settings_repository.dart';
import 'package:expense_manager/data/repositories/transaction_repository.dart';
import 'package:expense_manager/main.dart';
import 'package:expense_manager/providers/app_lock_view_model.dart';
import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/app_state_providers.dart';
import 'package:expense_manager/providers/auth_view_model.dart';
import 'package:expense_manager/providers/sync_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqlite3/common.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shared setup for the `integration_test/` flows.
///
/// The tests deliberately build the same provider tree as `main()` but skip
/// Supabase initialization, Workmanager, notifications and the platform
/// keystore. That keeps them deterministic and runnable without credentials.
/// Device variants can swap [createHarness]'s in-memory/file database for
/// `AppDatabase.open()` and call `app.main()` after configuring Supabase.

const integrationDeviceId = 'integration-test-device';

/// A fixed test-only key. Production keys come from the Android Keystore.
const integrationDatabaseKey = 'integration-test-database-key';

const connectivityChannel = MethodChannel(
  'dev.fluttercommunity.plus/connectivity',
);

/// Must be a top-level function: drift_flutter sends it to the DB isolate.
void applyIntegrationDatabaseKey(CommonDatabase db) {
  final cipher = db.select('pragma cipher');
  if (cipher.isEmpty) {
    throw UnsupportedError(
      'Encrypted SQLite (SQLite3MultipleCiphers) is unavailable in this test '
      'runtime. Check the sqlite3 build hook in pubspec.yaml.',
    );
  }
  final escaped = integrationDatabaseKey.replaceAll("'", "''");
  db.execute("pragma key = '$escaped'");
  db.execute('select count(*) from sqlite_master');
}

/// In-memory DB used by the widget-level CRUD flow.
AppDatabase createMemoryDatabase() => AppDatabase.memory();

/// File-backed DB with the same fixed encryption key on every open.
AppDatabase openEncryptedDatabase(File file) {
  return AppDatabase(
    driftDatabase(
      name: 'integration_${p.basenameWithoutExtension(file.path)}',
      native: DriftNativeOptions(
        databasePath: () async => file.path,
        tempDirectoryPath: () async => Directory.systemTemp.path,
        setup: applyIntegrationDatabaseKey,
      ),
    ),
  );
}

Directory createIntegrationTempDir() =>
    Directory.systemTemp.createTempSync('expense_integration_');

/// Fails the test if the local file is not actually encrypted at rest.
///
/// Checking `pragma cipher` proves the cipher build is present; checking the
/// raw bytes proves a known plaintext value was not written to disk.
Future<void> expectDatabaseEncrypted(
  AppDatabase db, {
  File? file,
  String? sentinel,
}) async {
  final cipher = await db.customSelect('pragma cipher').get();
  expect(cipher, isNotEmpty);
  expect(cipher.first.data.values, isNotEmpty);
  if (file == null || sentinel == null) return;
  await db.customStatement('PRAGMA wal_checkpoint(FULL)');
  final bytes = await file.readAsBytes();
  final raw = utf8.decode(bytes, allowMalformed: true);
  expect(
    raw,
    isNot(contains(sentinel)),
    reason: 'a transaction note must not appear in the database file',
  );
}

/// Overrides connectivity so `SyncEngine.hasInternet` is deterministic.
void mockConnectivity(List<String> results) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(connectivityChannel, (call) async {
        if (call.method == 'check') return results;
        return null;
      });
}

void clearConnectivityMock() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(connectivityChannel, null);
}

class IntegrationHarness {
  IntegrationHarness({
    required this.db,
    required this.app,
    required this.sync,
    required this.auth,
    required this.lock,
    this.remote,
    this.tempDir,
    this.closeDatabaseOnDispose = true,
  });

  final AppDatabase db;
  final AppProvider app;
  final SyncViewModel sync;
  final AuthViewModel auth;
  final AppLockViewModel lock;
  final SupabaseDataSource? remote;
  final Directory? tempDir;
  final bool closeDatabaseOnDispose;
  bool _providersDisposed = false;

  /// Test-owned repositories for direct database assertions. The production
  /// provider deliberately does not expose these infrastructure collaborators.
  SettingsRepository get settings => SettingsRepository(db);
  AccountRepository get accounts => AccountRepository(db, integrationDeviceId);
  CategoryRepository get categories =>
      CategoryRepository(db, integrationDeviceId);
  TransactionRepository get transactions =>
      TransactionRepository(db, integrationDeviceId);

  /// Mirrors the provider tree created in `main()`.
  Widget buildApp() => MultiProvider(
    providers: [
      ...appStateProviders(app),
      ChangeNotifierProvider<SyncViewModel>.value(value: sync),
      ChangeNotifierProvider<AuthViewModel>.value(value: auth),
      ChangeNotifierProvider<AppLockViewModel>.value(value: lock),
    ],
    child: const ExpenseApp(),
  );

  /// Disposes only the providers, e.g. before pumping a "hot restarted" app
  /// against the same database.
  void disposeProviders() {
    if (_providersDisposed) return;
    _providersDisposed = true;
    app.dispose();
    sync.dispose();
    auth.dispose();
    lock.dispose();
  }

  Future<void> dispose() async {
    disposeProviders();
    if (closeDatabaseOnDispose) await db.close();
    tempDir?.deleteSync(recursive: true);
  }
}

Future<IntegrationHarness> createHarness({
  required AppDatabase db,
  SupabaseDataSource? remote,
  Directory? tempDir,
  bool closeDatabaseOnDispose = true,
}) async {
  final settings = SettingsRepository(db);
  final app = AppProvider(db, integrationDeviceId);
  await app.initialize();
  if (app.error != null) {
    throw StateError('AppProvider.initialize failed: ${app.error}');
  }

  final sync = SyncViewModel(db, remote);
  await sync.initialize();

  // Guest mode: no auth/sync plugin calls are needed for local CRUD.
  final auth = AuthViewModel(null, settings, (_) async {});
  await auth.restore();

  final lock = AppLockViewModel(settings, LocalAuthentication());

  return IntegrationHarness(
    db: db,
    app: app,
    sync: sync,
    auth: auth,
    lock: lock,
    remote: remote,
    tempDir: tempDir,
    closeDatabaseOnDispose: closeDatabaseOnDispose,
  );
}

/// A real SupabaseClient whose HTTP traffic is served from memory.
///
/// This exercises the production SupabaseDataSource/SyncEngine wire format
/// without a cloud project or network access.
class InMemoryRemote {
  InMemoryRemote() : _http = _InMemoryRestClient() {
    client = SupabaseClient(
      'http://in-memory.invalid',
      'integration-test-anon-key',
      httpClient: _http,
    );
    dataSource = SupabaseDataSource(client);
  }

  final _InMemoryRestClient _http;
  late final SupabaseClient client;
  late final SupabaseDataSource dataSource;

  Map<String, dynamic>? row(String table, String id) => _http.rows[table]?[id];

  List<Map<String, dynamic>> rows(String table) =>
      _http.rows[table]?.values.toList() ?? <Map<String, dynamic>>[];

  Future<void> dispose() async {
    await client.dispose();
    _http.close();
  }
}

class _InMemoryRestClient extends http.BaseClient {
  final Map<String, Map<String, Map<String, dynamic>>> rows =
      <String, Map<String, Map<String, dynamic>>>{};

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final table = request.url.pathSegments.last;
    final bucket = rows.putIfAbsent(
      table,
      () => <String, Map<String, dynamic>>{},
    );

    if (request.method == 'POST') {
      final body = (request as http.Request).body;
      final decoded = jsonDecode(body.isEmpty ? '[]' : body);
      final incoming = <Map<String, dynamic>>[];
      if (decoded is Map) {
        incoming.add(Map<String, dynamic>.from(decoded));
      } else if (decoded is List) {
        incoming.addAll(
          decoded.whereType<Map>().map((row) => Map<String, dynamic>.from(row)),
        );
      }
      for (final row in incoming) {
        final id = row['id'] as String?;
        if (id != null) bucket[id] = row;
      }
      return http.StreamedResponse(
        Stream<List<int>>.value(utf8.encode('[]')),
        201,
        headers: <String, String>{'content-type': 'application/json'},
        request: request,
      );
    }

    if (request.method == 'GET') {
      final query = request.url.queryParameters;
      final filter = query['updated_at'];
      DateTime? since;
      if (filter != null && filter.startsWith('gt.')) {
        since = DateTime.tryParse(filter.substring(3));
      }

      final matches =
          bucket.values.where((row) {
            if (since == null) return true;
            final updated = DateTime.tryParse(
              row['updated_at']?.toString() ?? '',
            );
            return updated != null && updated.isAfter(since);
          }).toList()..sort(
            (a, b) => (a['updated_at'] as String? ?? '').compareTo(
              b['updated_at'] as String? ?? '',
            ),
          );

      final offset = int.tryParse(query['offset'] ?? '0') ?? 0;
      final limit = int.tryParse(query['limit'] ?? '500') ?? 500;
      final page = matches.skip(offset).take(limit).toList();
      return http.StreamedResponse(
        Stream<List<int>>.value(utf8.encode(jsonEncode(page))),
        200,
        headers: <String, String>{'content-type': 'application/json'},
        request: request,
      );
    }

    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode('{}')),
      405,
      headers: <String, String>{'content-type': 'application/json'},
      request: request,
    );
  }
}
