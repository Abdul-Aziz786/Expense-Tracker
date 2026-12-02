import 'package:flutter/material.dart';

import 'package:expense_manager/core/focus_utils.dart';

class FilterAmountFields extends StatelessWidget {
  const FilterAmountFields({
    super.key,
    required this.minController,
    required this.maxController,
  });

  final TextEditingController minController;
  final TextEditingController maxController;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            onTapOutside: unfocusOnTapOutside,
            controller: minController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Min Amount'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            onTapOutside: unfocusOnTapOutside,
            controller: maxController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Max Amount'),
          ),
        ),
      ],
    );
  }
}
