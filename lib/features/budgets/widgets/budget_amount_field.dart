import 'package:flutter/material.dart';

import 'package:expense_manager/core/focus_utils.dart';

class BudgetAmountField extends StatefulWidget {
  const BudgetAmountField({
    super.key,
    required this.initialText,
    required this.currencyCode,
    required this.onSaved,
  });

  final String initialText;
  final String currencyCode;
  final Future<void> Function(String text) onSaved;

  @override
  State<BudgetAmountField> createState() => _BudgetAmountFieldState();
}

class _BudgetAmountFieldState extends State<BudgetAmountField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    _controller = TextEditingController(text: widget.initialText);
    super.initState();
  }

  @override
  void didUpdateWidget(covariant BudgetAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialText != oldWidget.initialText &&
        _controller.text != widget.initialText) {
      _controller.text = widget.initialText;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onTapOutside: unfocusOnTapOutside,
          controller: _controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Budget Amount (${widget.currencyCode})',
            prefixIcon: const Icon(Icons.money),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => widget.onSaved(_controller.text),
          child: const Text('Save Budget'),
        ),
      ],
    );
  }
}
