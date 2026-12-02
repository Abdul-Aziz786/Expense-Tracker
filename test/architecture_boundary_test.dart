import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Enforces the layering in README "Architecture":
/// features (widgets) → providers (view models) → data (repositories,
/// local, remote, models) ↔ sync.
List<File> _dartFilesUnder(String path) {
  final directory = Directory(path);
  if (!directory.existsSync()) return <File>[];
  return directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where(
        (file) =>
            !file.path.endsWith('.g.dart') &&
            !file.path.endsWith('.freezed.dart'),
      )
      .toList();
}

/// Each "path: what" violation for every [pattern] matched in [files].
List<String> _violations(List<File> files, Map<String, RegExp> patterns) => [
  for (final file in files)
    for (final entry in patterns.entries)
      if (entry.value.hasMatch(file.readAsStringSync()))
        '${file.path}: ${entry.key}',
];

void main() {
  final views = _dartFilesUnder('lib/features');
  final providers = _dartFilesUnder('lib/providers');
  final data = _dartFilesUnder('lib/data');

  test('Top-level layout matches the documented architecture', () {
    final dirs =
        Directory('lib')
            .listSync()
            .whereType<Directory>()
            .map((d) => d.path.split('/').last)
            .toList()
          ..sort();
    expect(dirs, ['core', 'data', 'features', 'providers', 'sync']);
    for (final sub in ['local', 'models', 'remote', 'repositories']) {
      expect(Directory('lib/data/$sub').existsSync(), isTrue, reason: sub);
    }
    expect(views, isNotEmpty);
    expect(providers, isNotEmpty);
  });

  test('Views never reach repositories, the database or the cloud', () {
    final forbidden = <String, RegExp>{
      'imports a repository/local/remote/sync file': RegExp(
        r"import\s+'package:expense_manager/(data/(repositories|local/(?!app_database)|remote)|sync/)",
      ),
      'imports drift/supabase/http': RegExp(
        r"import\s+'package:(drift|supabase_flutter|http)/",
      ),
      'constructs a repository or DAO': RegExp(r'\b\w+(Repository|Dao)\s*\('),
      'constructs the database': RegExp(r'\bAppDatabase\s*\('),
      'does file IO': RegExp(r'\b(File|Directory)\s*\('),
    };
    expect(
      _violations(views, forbidden),
      isEmpty,
      reason: 'widgets render view-model state and forward intents only',
    );
  });

  test('Views do not define widget helper methods', () {
    final helper = RegExp(r'^\s*Widget\s+_\w+\s*\(', multiLine: true);
    expect(
      _violations(views, {'Widget _helper()': helper}),
      isEmpty,
      reason: 'helper widgets must be real widget classes',
    );
  });

  test('Feature screens watch view models, not the app session', () {
    // Only genuinely app-wide work reaches the session from a view: the
    // guest hand-off, cross-feature analytics and the dashboard start-up.
    const allowed = {
      'lib/features/auth/auth_screen.dart',
      'lib/features/analytics/analytics_screen.dart',
      'lib/features/dashboard/dashboard_screen.dart',
    };
    final offenders = views
        .where((f) => !allowed.contains(f.path))
        .where((f) => f.readAsStringSync().contains('AppProvider'))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty);
  });

  test('View models hold no widgets', () {
    final forbidden = {
      'imports material/widgets': RegExp(
        r"import\s+'package:flutter/(material|widgets|cupertino)\.dart'",
      ),
      'imports a feature view': RegExp(
        r"import\s+'package:expense_manager/features/",
      ),
    };
    // The paging controller adapts infinite_scroll_pagination, a widget
    // package, and the lifecycle coordinator observes WidgetsBinding.
    const allowed = {
      'lib/providers/history_paging_controller.dart',
      'lib/providers/app_lifecycle_coordinator.dart',
    };
    final checked = providers.where((f) => !allowed.contains(f.path)).toList();
    expect(_violations(checked, forbidden), isEmpty);
  });

  test('The data layer never depends on providers or views', () {
    final forbidden = {
      'imports providers/features': RegExp(
        r"import\s+'package:expense_manager/(providers|features)/",
      ),
      'imports flutter widgets': RegExp(
        r"import\s+'package:flutter/(material|widgets)\.dart'",
      ),
    };
    expect(_violations(data, forbidden), isEmpty);
  });
}
