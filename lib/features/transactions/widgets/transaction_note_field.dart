import 'package:flutter/material.dart';

import 'package:expense_manager/core/focus_utils.dart';

/// Two-line note input bound to the screen's controller.
class TransactionNoteField extends StatelessWidget {
  const TransactionNoteField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      onTapOutside: unfocusOnTapOutside,
      controller: controller,
      maxLines: 2,
      decoration: const InputDecoration(
        labelText: 'Note',
        prefixIcon: Icon(Icons.note),
      ),
    );
  }
}
