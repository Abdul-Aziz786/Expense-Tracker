part of '../analytics_screen.dart';

class _AnalyticsPieChart extends StatelessWidget {
  const _AnalyticsPieChart({
    required this.sections,
    required this.centerLabel,
    required this.centerValue,
    required this.currencyCode,
    required this.onSelected,
  });

  final List<PieChartSectionData> sections;
  final String centerLabel;
  final int centerValue;
  final String currencyCode;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sections: sections,
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  final index = response?.touchedSection?.touchedSectionIndex;
                  onSelected(index == null || index < 0 ? null : index);
                },
              ),
              centerSpaceRadius: 52,
              sectionsSpace: 3,
              startDegreeOffset: -90,
            ),
          ),
          IgnorePointer(
            child: SizedBox(
              width: 104,
              height: 104,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: PieCenter(
                  key: ValueKey(centerLabel),
                  label: centerLabel,
                  value: centerValue,
                  currencyCode: currencyCode,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
