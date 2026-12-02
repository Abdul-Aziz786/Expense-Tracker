import 'package:flutter/material.dart';

import 'package:expense_manager/core/formatters.dart';

/// Date and time buttons. The dialogs are UI-only; picked values are forwarded
/// to the screen through callbacks.
class TransactionDateTimeFields extends StatelessWidget {
  const TransactionDateTimeFields({
    super.key,
    required this.date,
    required this.time,
    required this.onDatePicked,
    required this.onTimePicked,
  });

  final DateTime date;
  final TimeOfDay time;
  final ValueChanged<DateTime> onDatePicked;
  final ValueChanged<TimeOfDay> onTimePicked;

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) onDatePicked(picked);
  }

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(context: context, initialTime: time);
    if (picked != null) onTimePicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickDate(context),
            icon: const Icon(Icons.calendar_today),
            label: Text(
              AppFormatters.date(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickTime(context),
            icon: const Icon(Icons.access_time),
            label: Text(
              time.format(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}
