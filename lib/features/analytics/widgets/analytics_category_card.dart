part of '../analytics_screen.dart';

class _AnalyticsCategoryCard extends StatelessWidget {
  const _AnalyticsCategoryCard({
    required this.hasExpenses,
    required this.sections,
    required this.legendEntries,
    required this.centerLabel,
    required this.centerValue,
    required this.currencyCode,
    required this.selectedIndex,
    required this.onSelected,
  });

  final bool hasExpenses;
  final List<PieChartSectionData> sections;
  final List<PieLegendEntry> legendEntries;
  final String centerLabel;
  final int centerValue;
  final String currencyCode;
  final int? selectedIndex;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'Spending by Category'),
            const SizedBox(height: 12),
            if (!hasExpenses)
              const EmptyState(
                icon: Icons.pie_chart,
                title: 'No Expenses',
                message: 'Category breakdown appears here.',
              )
            else
              Column(
                children: [
                  _AnalyticsPieChart(
                    sections: sections,
                    centerLabel: centerLabel,
                    centerValue: centerValue,
                    currencyCode: currencyCode,
                    onSelected: onSelected,
                  ),
                  const SizedBox(height: 12),
                  PieLegend(
                    entries: legendEntries,
                    currencyCode: currencyCode,
                    selectedIndex: selectedIndex,
                    onSelected: onSelected,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
