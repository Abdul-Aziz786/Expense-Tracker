part of '../analytics_screen.dart';

class _AnalyticsTrendCard extends StatelessWidget {
  const _AnalyticsTrendCard({
    required this.title,
    required this.trend,
    required this.labelEvery,
    required this.maxY,
    required this.gridStep,
    required this.currencyCode,
    required this.series,
    required this.showExpense,
    required this.showIncome,
    required this.expenseColor,
    required this.incomeColor,
    required this.onToggleExpense,
    required this.onToggleIncome,
  });

  final String title;
  final List<TrendPoint> trend;
  final int labelEvery;
  final double maxY;
  final double gridStep;
  final String currencyCode;
  final List<_AnalyticsSeries> series;
  final bool showExpense;
  final bool showIncome;
  final Color expenseColor;
  final Color incomeColor;
  final VoidCallback onToggleExpense;
  final VoidCallback onToggleIncome;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: title),
            const SizedBox(height: 12),
            _AnalyticsSeriesSelector(
              showExpense: showExpense,
              showIncome: showIncome,
              expenseColor: expenseColor,
              incomeColor: incomeColor,
              onToggleExpense: onToggleExpense,
              onToggleIncome: onToggleIncome,
            ),
            const SizedBox(height: 20),
            if (trend.isEmpty)
              const EmptyState(
                icon: Icons.show_chart,
                title: 'No Data',
                message: 'Add transactions to see trends.',
              )
            else
              _TrendLineChart(
                trend: trend,
                labelEvery: labelEvery,
                maxY: maxY,
                gridStep: gridStep,
                currencyCode: currencyCode,
                series: series,
              ),
          ],
        ),
      ),
    );
  }
}
