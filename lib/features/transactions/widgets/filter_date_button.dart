import 'package:flutter/material.dart';

class FilterDateButton extends StatelessWidget {
  const FilterDateButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.date_range),
      label: Text(label),
    );
  }
}
