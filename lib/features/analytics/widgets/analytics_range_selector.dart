part of '../analytics_screen.dart';

/// Full-width pill switcher: a tinted track with a raised thumb that slides
/// to the selected range, so all four ranges always fit on one line.
class _AnalyticsRangeSelector extends StatelessWidget {
  const _AnalyticsRangeSelector({
    required this.selected,
    required this.onSelected,
  });

  final AnalyticsRange selected;
  final ValueChanged<AnalyticsRange> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const ranges = AnalyticsRange.values;
    final index = ranges.indexOf(selected);
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment(-1 + 2 * index / (ranges.length - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / ranges.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final range in ranges)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: range == selected,
                    label: range.label,
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelected(range),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: range == selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: range == selected
                                ? colors.onPrimary
                                : colors.onSurfaceVariant,
                          ),
                          child: Text(
                            range.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
