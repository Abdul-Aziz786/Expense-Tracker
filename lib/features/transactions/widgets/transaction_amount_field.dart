import 'package:flutter/material.dart';

import 'package:expense_manager/core/focus_utils.dart';

/// Amount input. Validation is supplied by the screen so the form flow stays
/// in one place; this widget only renders the passed controller and validator.
class TransactionAmountField extends StatelessWidget {
  const TransactionAmountField({
    super.key,
    required this.controller,
    required this.currencyCode,
    required this.validator,
  });

  final TextEditingController controller;
  final String currencyCode;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      onTapOutside: unfocusOnTapOutside,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: 'Amount ($currencyCode)',
        prefixIcon: const Icon(Icons.attach_money),
      ),
      validator: validator,
    );
  }
}
