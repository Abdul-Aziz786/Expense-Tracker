part of '../analytics_screen.dart';

class _TrendLineChart extends StatelessWidget {
  const _TrendLineChart({
    required this.trend,
    required this.labelEvery,
    required this.maxY,
    required this.gridStep,
    required this.currencyCode,
    required this.series,
  });

  final List<TrendPoint> trend;
  final int labelEvery;
  final double maxY;
  final double gridStep;
  final String currencyCode;
  final List<_AnalyticsSeries> series;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 230,
      child: LineChart(
        LineChartData(
          lineTouchData: LineTouchData(
            touchSpotThreshold: 12,
            getTouchedSpotIndicator: (bar, indexes) => [
              for (final _ in indexes)
                TouchedSpotIndicatorData(
                  FlLine(
                    color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                  FlDotData(
                    getDotPainter: (spot, percent, bar, index) =>
                        FlDotCirclePainter(
                          radius: 5,
                          color: bar.color ?? theme.colorScheme.primary,
                          strokeColor: theme.colorScheme.surface,
                          strokeWidth: 2.5,
                        ),
                  ),
                ),
            ],
            touchTooltipData: LineTouchTooltipData(
              tooltipBorderRadius: ChartStyles.tooltipRadius,
              tooltipPadding: ChartStyles.tooltipPadding,
              tooltipMargin: 12,
              maxContentWidth: 160,
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => theme.colorScheme.inverseSurface,
              tooltipBorder: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.5),
              ),
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  LineTooltipItem(
                    '${series[spot.barIndex].label} · ${trend[spot.spotIndex].label}\n'
                    '${AppFormatters.money(spot.y.round(), currencyCode: currencyCode)}',
                    ChartStyles.tooltipText(theme.colorScheme.onInverseSurface),
                  ),
              ],
            ),
          ),
          gridData: ChartStyles.grid(theme.dividerColor, interval: gridStep),
          borderData: FlBorderData(show: false),
          minY: 0,
          maxY: maxY,
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                interval: gridStep,
                getTitlesWidget: (value, meta) {
                  // maxY carries headroom, so its label is not a grid step.
                  if (value == meta.max && value % gridStep != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      value == 0
                          ? '0'
                          : AppFormatters.compactMoney(
                              value.round(),
                              currencyCode: currencyCode,
                            ),
                      maxLines: 1,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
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
                reservedSize: 28,
                interval: labelEvery.toDouble(),
                getTitlesWidget: (value, meta) {
                  final i = value.round();
                  if (i < 0 || i >= trend.length || i % labelEvery != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      trend[i].label,
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            for (final entry in series)
              _AnalyticsChartData.line(
                entry,
                showDots: trend.length <= 12,
                dotStroke: theme.colorScheme.surface,
              ),
          ],
        ),
      ),
    );
  }
}
