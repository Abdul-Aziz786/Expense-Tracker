part of 'analytics_screen.dart';

/// A prepared line series. Widgets only draw the values they are given.
class _AnalyticsSeries {
  const _AnalyticsSeries({
    required this.label,
    required this.color,
    required this.spots,
  });

  final String label;
  final Color color;
  final List<FlSpot> spots;
}

/// Presentation-only preparation of the already-computed analytics read model.
/// No domain rules, IO or async work lives here.
abstract final class _AnalyticsChartData {
  static List<PieChartSectionData> pieSections(
    Map<String, int> totals, {
    int? selectedIndex,
  }) {
    final total = totals.values.fold<int>(0, (sum, value) => sum + value);
    if (total == 0) return [];
    var index = 0;
    return totals.entries.map((entry) {
      final i = index++;
      final color = ChartStyles.color(i);
      final selected = selectedIndex == i;
      return PieChartSectionData(
        value: entry.value.toDouble(),
        color: color,
        gradient: ChartStyles.gradient(
          color,
          startAlpha: selected ? 1 : 0.92,
          endAlpha: selected ? 0.92 : 0.65,
        ),
        radius: selected ? 68 : 60,
        title: '${AnalyticsService.percentOf(entry.value, total)}%',
        titleStyle: TextStyle(
          color: color.computeLuminance() > 0.45
              ? Colors.black87
              : Colors.white,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          fontSize: selected ? 13 : 11,
        ),
        borderSide: BorderSide(
          color: color.withValues(alpha: selected ? 1 : 0.5),
          width: selected ? 3 : 1,
        ),
        cornerRadius: 10,
      );
    }).toList();
  }

  static List<PieLegendEntry> legendEntries(
    Map<String, int> totals,
    Map<String, String> categoryNames,
  ) => [
    for (final indexed in totals.entries.toList().asMap().entries)
      PieLegendEntry(
        index: indexed.key,
        categoryName: categoryNames[indexed.value.key] ?? 'Other',
        value: indexed.value.value,
      ),
  ];

  static List<_AnalyticsSeries> series({
    required List<TrendPoint> trend,
    required bool showIncome,
    required bool showExpense,
    required Color expenseColor,
    required Color incomeColor,
  }) => [
    if (showExpense)
      _AnalyticsSeries(
        label: 'Expenses',
        color: expenseColor,
        spots: [
          for (var i = 0; i < trend.length; i++)
            FlSpot(i.toDouble(), trend[i].expense.toDouble()),
        ],
      ),
    if (showIncome)
      _AnalyticsSeries(
        label: 'Income',
        color: incomeColor,
        spots: [
          for (var i = 0; i < trend.length; i++)
            FlSpot(i.toDouble(), trend[i].income.toDouble()),
        ],
      ),
  ];

  static LineChartBarData line(
    _AnalyticsSeries series, {
    required bool showDots,
    required Color dotStroke,
  }) => LineChartBarData(
    spots: series.spots,
    isCurved: true,
    curveSmoothness: 0.35,
    preventCurveOverShooting: true,
    color: series.color,
    barWidth: 3,
    isStrokeCapRound: true,
    shadow: Shadow(
      color: series.color.withValues(alpha: 0.35),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
    // Dense ranges read better as a clean line; sparse ones need the points.
    dotData: FlDotData(
      show: showDots,
      getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
        radius: 3.5,
        color: series.color,
        strokeColor: dotStroke,
        strokeWidth: 2,
      ),
    ),
    belowBarData: BarAreaData(
      show: true,
      gradient: LinearGradient(
        colors: [
          series.color.withValues(alpha: 0.22),
          series.color.withValues(alpha: 0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    ),
  );
}
