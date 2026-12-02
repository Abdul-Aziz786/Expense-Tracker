import 'package:flutter/material.dart';

import 'package:expense_manager/core/formatters.dart';
import 'package:expense_manager/features/common/chart_styles.dart';

class PieLegendEntry {
  const PieLegendEntry({
    required this.index,
    required this.categoryName,
    required this.value,
  });

  final int index;
  final String categoryName;
  final int value;
}

class PieLegend extends StatelessWidget {
  const PieLegend({
    super.key,
    required this.entries,
    required this.currencyCode,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<PieLegendEntry> entries;
  final String currencyCode;
  final int? selectedIndex;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final entry in entries)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: Tooltip(
              message: AppFormatters.money(
                entry.value,
                currencyCode: currencyCode,
              ),
              child: FilterChip(
                avatar: CircleAvatar(
                  radius: 5,
                  backgroundColor: ChartStyles.color(entry.index),
                ),
                label: SizedBox(
                  width: 120,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          AppFormatters.money(
                            entry.value,
                            currencyCode: currencyCode,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                selected: selectedIndex == entry.index,
                showCheckmark: false,
                onSelected: (_) {
                  final next = selectedIndex == entry.index
                      ? null
                      : entry.index;
                  onSelected(next);
                },
              ),
            ),
          ),
      ],
    );
  }
}
