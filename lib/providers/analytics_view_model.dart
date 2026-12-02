import 'package:flutter/foundation.dart';

import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/core/services/analytics_service.dart';
import 'package:expense_manager/data/models/analytics_snapshot.dart';

/// Owns Analytics screen view state and its async snapshot lifecycle.
///
/// The widget renders this controller and forwards taps as intents; no Future,
/// revision counter or `setState` lives in the widget tree. Data changes are
/// observed through the provider notifier rather than a BuildContext.
class AnalyticsViewModel extends ChangeNotifier {
  AnalyticsViewModel(this._app) {
    _loadedRevision = _app.snapshot.dataRevision;
    _future = _load();
    // Every data refresh bumps the snapshot revision.
    _app.snapshot.addListener(_onAppDataChanged);
  }

  final AppProvider _app;

  AnalyticsRange _range = AnalyticsRange.month;
  late Future<AnalyticsSnapshot> _future;
  late int _loadedRevision;
  int? _touchedPieIndex;
  bool _showIncome = true;
  bool _showExpense = true;

  Future<AnalyticsSnapshot> get future => _future;
  AnalyticsRange get range => _range;
  int? get touchedPieIndex => _touchedPieIndex;
  bool get showIncome => _showIncome;
  bool get showExpense => _showExpense;

  Future<AnalyticsSnapshot> _load() => _app.loadAnalytics(_range);

  void _onAppDataChanged() {
    if (_app.snapshot.dataRevision == _loadedRevision) return;
    _reload();
  }

  void _reload() {
    _loadedRevision = _app.snapshot.dataRevision;
    _touchedPieIndex = null;
    _future = _load();
    notifyListeners();
  }

  void setRange(AnalyticsRange range) {
    if (range == _range) return;
    _range = range;
    _reload();
  }

  void selectPie(int? index) {
    if (index == _touchedPieIndex) return;
    _touchedPieIndex = index;
    notifyListeners();
  }

  void toggleIncome() {
    if (_showIncome && !_showExpense) return;
    _showIncome = !_showIncome;
    notifyListeners();
  }

  void toggleExpense() {
    if (_showExpense && !_showIncome) return;
    _showExpense = !_showExpense;
    notifyListeners();
  }

  /// Explicit pull-to-refresh: repaint immediately with a fresh snapshot,
  /// then ask the provider to recompute its aggregates. The notifier listener
  /// reloads once more when the revision changes.
  Future<void> refresh() async {
    _touchedPieIndex = null;
    _future = _load();
    notifyListeners();
    await _app.refreshAll();
  }

  @override
  void dispose() {
    _app.snapshot.removeListener(_onAppDataChanged);
    super.dispose();
  }
}
