part of '../analytics_screen.dart';

class _AnalyticsSeriesSelector extends StatelessWidget {
  const _AnalyticsSeriesSelector({
    required this.showExpense,
    required this.showIncome,
    required this.expenseColor,
    required this.incomeColor,
    required this.onToggleExpense,
    required this.onToggleIncome,
  });

  final bool showExpense;
  final bool showIncome;
  final Color expenseColor;
  final Color incomeColor;
  final VoidCallback onToggleExpense;
  final VoidCallback onToggleIncome;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _SeriesPill(
          label: 'Expenses',
          color: expenseColor,
          selected: showExpense,
          onTap: onToggleExpense,
        ),
        _SeriesPill(
          label: 'Income',
          color: incomeColor,
          selected: showIncome,
          onTap: onToggleIncome,
        ),
      ],
    );
  }
}

/// Legend entry that doubles as a toggle: tinted with its series colour when
/// shown, muted when hidden.
class _SeriesPill extends StatelessWidget {
  const _SeriesPill({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FilterChip(
      avatar: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: selected ? color : colors.outline,
          shape: BoxShape.circle,
        ),
      ),
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? color : colors.onSurfaceVariant,
      ),
      selected: selected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      shape: const StadiumBorder(),
      backgroundColor: Colors.transparent,
      selectedColor: color.withValues(alpha: 0.12),
      side: BorderSide(
        color: selected ? color.withValues(alpha: 0.35) : colors.outlineVariant,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
