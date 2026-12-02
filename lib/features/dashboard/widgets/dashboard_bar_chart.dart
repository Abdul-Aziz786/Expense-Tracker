import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/features/common/chart_styles.dart';

/// The chart itself. All tooltip and grid styling is presentation-only.
class DashboardBarChart extends StatelessWidget {
  const DashboardBarChart({
    super.key,
    required this.currency,
    required this.monthIncome,
    required this.monthExpense,
    required this.touchedBar,
    required this.onBarTouch,
  });

  final String currency;
  final int monthIncome;
  final int monthExpense;
  final int? touchedBar;
  final void Function(FlTouchEvent, BarTouchResponse?) onBarTouch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chartMax = (monthIncome > monthExpense ? monthIncome : monthExpense)
        .toDouble();
    return SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          barTouchData: BarTouchData(
            touchCallback: onBarTouch,
            touchTooltipData: BarTouchTooltipData(
              tooltipBorderRadius: ChartStyles.tooltipRadius,
              tooltipPadding: ChartStyles.tooltipPadding,
              tooltipMargin: 12,
              maxContentWidth: 160,
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => theme.colorScheme.surfaceContainerHighest,
              tooltipBorder: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.5),
              ),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final isIncome = group.x == 0;
                final label = isIncome ? 'Income' : 'Expenses';
                final value = AppFormatters.money(
                  rod.toY.round(),
                  currencyCode: currency,
                );
                return BarTooltipItem(
                  '$label\n$value',
                  ChartStyles.tooltipText(
                    isIncome ? Colors.green.shade600 : theme.colorScheme.error,
                  ),
                );
              },
            ),
          ),
          gridData: ChartStyles.grid(
            theme.dividerColor,
            interval: ChartStyles.gridInterval(chartMax),
          ),
          borderData: ChartStyles.border(theme.dividerColor),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    value == 0 ? 'Income' : 'Expenses',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ),
          ),
          barGroups: [
            _bar(
              0,
              monthIncome.toDouble(),
              Colors.green.shade500,
              selected: touchedBar == 0,
            ),
            _bar(
              1,
              monthExpense.toDouble(),
              theme.colorScheme.error,
              selected: touchedBar == 1,
            ),
          ],
        ),
      ),
    );
  }

  static BarChartGroupData _bar(
    int x,
    double value,
    Color color, {
    bool selected = false,
  }) => BarChartGroupData(
    x: x,
    barRods: [
      BarChartRodData(
        toY: value < 0 ? 0 : value,
        gradient: ChartStyles.gradient(
          color,
          startAlpha: selected ? 1 : 0.9,
          endAlpha: selected ? 0.85 : 0.55,
        ),
        width: selected ? 32 : 28,
        borderRadius: BorderRadius.circular(10),
        borderSide: selected
            ? BorderSide(color: color.withValues(alpha: 0.6), width: 2)
            : BorderSide.none,
      ),
    ],
  );
}
