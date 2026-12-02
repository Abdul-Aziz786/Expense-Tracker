import 'package:flutter/material.dart';

import 'package:expense_manager/features/shell/widgets/bottom_nav_add_action.dart';
import 'package:expense_manager/features/shell/widgets/bottom_nav_destination.dart';
import 'package:expense_manager/features/shell/widgets/bottom_nav_item.dart';

export 'package:expense_manager/features/shell/widgets/bottom_nav_destination.dart';

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onAdd,
  });

  final List<BottomNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // A floating rounded dock over the page; BottomAppBar keeps the safe area.
    return BottomAppBar(
      color: colors.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 84,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.4),
          ),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++) ...[
                if (i == 2) BottomNavAddAction(onTap: onAdd),
                Expanded(
                  child: BottomNavItem(
                    destination: destinations[i],
                    selected: selectedIndex == i,
                    onTap: () => onDestinationSelected(i),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
