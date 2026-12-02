import 'package:flutter/material.dart';

class FilterActions extends StatelessWidget {
  const FilterActions({
    super.key,
    required this.onClear,
    required this.onApply,
  });

  final VoidCallback onClear;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(onPressed: onClear, child: const Text('Clear')),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: onApply,
            child: const Text('Apply Filters'),
          ),
        ),
      ],
    );
  }
}
