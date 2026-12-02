import 'dart:async';

import 'package:flutter/material.dart';

import 'package:expense_manager/core/focus_utils.dart';

/// Debounces typed search text so a fast typist does not rebuild the history
/// stream and every chart on each keystroke. The visible hint and clear
/// affordance are unchanged from the original inline field.
class TransactionSearchField extends StatefulWidget {
  const TransactionSearchField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  State<TransactionSearchField> createState() => _TransactionSearchFieldState();
}

class _TransactionSearchFieldState extends State<TransactionSearchField> {
  late final TextEditingController _controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value ?? '');
  }

  @override
  void didUpdateWidget(covariant TransactionSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value ?? '';
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final value = raw.trim().isEmpty ? null : raw.trim();
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TextField(
      controller: _controller,
      onTapOutside: unfocusOnTapOutside,
      decoration: InputDecoration(
        hintText: 'Search notes, categories or amounts',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.clear, size: 18),
                tooltip: 'Clear Search',
                onPressed: () {
                  _debounce?.cancel();
                  _controller.clear();
                  _submit('');
                  // Unfocus the field itself. `FocusScope.of(context).unfocus()`
                  // unfocuses the route's scope but leaves this field as its
                  // remembered child, so returning from a pushed route (e.g.
                  // the edit form) refocused search and reopened the keyboard.
                  FocusManager.instance.primaryFocus?.unfocus();
                },
              ),
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
        ),
      ),
      onChanged: (value) {
        setState(() {});
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 250), () {
          if (mounted) _submit(value);
        });
      },
    );
  }
}
