part of 'analytics_screen.dart';

/// Renders the controller's snapshot and forwards every intent to it.
class _AnalyticsContent extends StatelessWidget {
  const _AnalyticsContent({
    required this.controller,
    required this.currency,
    required this.categories,
  });

  final AnalyticsViewModel controller;
  final String currency;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final categoryNames = {for (final c in categories) c.id: c.name};

    return FutureBuilder<AnalyticsSnapshot>(
      future: controller.future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final analytics = snapshot.data!;
        final theme = Theme.of(context);
        final range = controller.range;
        final touched = controller.touchedPieIndex;
        final totals = analytics.categoryTotals;
        final trend = analytics.trend;
        final selectedEntry = touched != null && touched < totals.length
            ? totals.entries.elementAt(touched)
            : null;
        final pieLabel = selectedEntry == null
            ? 'Total'
            : (categoryNames[selectedEntry.key] ?? 'Other');
        final pieValue = selectedEntry?.value ?? analytics.categoryTotalCents;
        final maxTrend = analytics.trendMax(
          showIncome: controller.showIncome,
          showExpense: controller.showExpense,
        );
        final expenseColor = theme.colorScheme.error;
        final incomeColor = Colors.green.shade600;

        return RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              _AnalyticsRangeSelector(
                selected: range,
                onSelected: controller.setRange,
              ),
              const SizedBox(height: 16),
              _AnalyticsSummaryCards(
                income: AppFormatters.money(
                  analytics.incomeCents(TransactionType.income),
                  currencyCode: currency,
                ),
                expenses: AppFormatters.money(
                  analytics.expenseCents,
                  currencyCode: currency,
                ),
                savings: AppFormatters.money(
                  analytics.balanceCents,
                  currencyCode: currency,
                ),
                savingsRate: AppFormatters.percent(analytics.savingsRate),
              ),
              const SizedBox(height: 20),
              _AnalyticsCategoryCard(
                hasExpenses: totals.isNotEmpty,
                sections: _AnalyticsChartData.pieSections(
                  totals,
                  selectedIndex: touched,
                ),
                legendEntries: _AnalyticsChartData.legendEntries(
                  totals,
                  categoryNames,
                ),
                centerLabel: pieLabel,
                centerValue: pieValue,
                currencyCode: currency,
                selectedIndex: touched,
                onSelected: controller.selectPie,
              ),
              const SizedBox(height: 20),
              _AnalyticsTrendCard(
                title:
                    'Trend • ${AppFormatters.date(range.start(DateTime.now()))} – Now',
                trend: trend,
                labelEvery: analytics.labelEvery,
                maxY: maxTrend * 1.15,
                gridStep: ChartStyles.gridInterval(maxTrend),
                currencyCode: currency,
                series: _AnalyticsChartData.series(
                  trend: trend,
                  showIncome: controller.showIncome,
                  showExpense: controller.showExpense,
                  expenseColor: expenseColor,
                  incomeColor: incomeColor,
                ),
                showExpense: controller.showExpense,
                showIncome: controller.showIncome,
                expenseColor: expenseColor,
                incomeColor: incomeColor,
                onToggleExpense: controller.toggleExpense,
                onToggleIncome: controller.toggleIncome,
              ),
            ],
          ),
        );
      },
    );
  }
}
