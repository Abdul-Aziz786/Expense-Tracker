import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'package:expense_manager/providers/app_provider.dart';

/// App-wide session plus every feature controller, for `MultiProvider`.
///
/// Screens watch the controller of the feature they render (for example
/// `context.watch<AccountsViewModel>()`) instead of the whole app state.
List<SingleChildWidget> appStateProviders(AppProvider app) => [
  ChangeNotifierProvider<AppProvider>.value(value: app),
  ChangeNotifierProvider.value(value: app.preferences),
  ChangeNotifierProvider.value(value: app.accounts),
  ChangeNotifierProvider.value(value: app.categories),
  ChangeNotifierProvider.value(value: app.goals),
  ChangeNotifierProvider.value(value: app.budgets),
  ChangeNotifierProvider.value(value: app.recurring),
  ChangeNotifierProvider.value(value: app.transactions),
  ChangeNotifierProvider.value(value: app.backup),
  ChangeNotifierProvider.value(value: app.snapshot),
];
