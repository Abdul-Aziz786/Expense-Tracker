import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/app_provider.dart';
import 'package:expense_manager/providers/categories_view_model.dart';
import 'package:expense_manager/providers/preferences_view_model.dart';

import 'package:expense_manager/core/services/analytics_service.dart';
import 'package:expense_manager/features/common/chart_styles.dart';
import 'package:expense_manager/features/analytics/widgets/pie_legend.dart';
import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/data/models/analytics_snapshot.dart';
import 'package:expense_manager/providers/analytics_view_model.dart';
import 'package:expense_manager/features/common/widgets/empty_state.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';
import 'package:expense_manager/features/analytics/widgets/pie_center.dart';
import 'package:expense_manager/features/common/widgets/summary_card.dart';

part 'analytics_chart_data.dart';
part 'analytics_content.dart';
part 'widgets/analytics_category_card.dart';
part 'widgets/analytics_pie_chart.dart';
part 'widgets/analytics_range_selector.dart';
part 'widgets/analytics_series_selector.dart';
part 'widgets/analytics_summary_cards.dart';
part 'widgets/analytics_trend_card.dart';
part 'widgets/analytics_trend_chart.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late final AnalyticsViewModel _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnalyticsViewModel(context.read<AppProvider>());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.select<PreferencesViewModel, String>(
      (preferences) => preferences.currencyCode,
    );
    final categories = context.select<CategoriesViewModel, List<Category>>(
      (controller) => controller.categories,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => _AnalyticsContent(
          controller: _controller,
          currency: currency,
          categories: categories,
        ),
      ),
    );
  }
}
