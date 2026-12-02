import 'package:flutter/material.dart';

import 'package:expense_manager/providers/goals_view_model.dart';
import 'package:expense_manager/data/local/app_database.dart';
import 'package:expense_manager/features/goals/widgets/goal_editor_form_fields.dart';

Future<void> showGoalEditor(
  BuildContext context,
  GoalsViewModel goals,
  String currencyCode,
  Goal? goal,
) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) =>
        _GoalEditorSheet(goals: goals, currencyCode: currencyCode, goal: goal),
  );
}

class _GoalEditorSheet extends StatefulWidget {
  const _GoalEditorSheet({
    required this.goals,
    required this.currencyCode,
    required this.goal,
  });

  final GoalsViewModel goals;
  final String currencyCode;
  final Goal? goal;

  @override
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
  static const _goalIcons = <String, IconData>{
    'savings': Icons.savings,
    'work': Icons.work,
    'flight': Icons.flight_takeoff,
    'home': Icons.home,
    'trophy': Icons.emoji_events,
  };

  late final TextEditingController _name;
  late final TextEditingController _target;
  late final TextEditingController _saved;
  DateTime? _targetDate;
  late String _iconName;

  GoalsViewModel get _goals => widget.goals;
  Goal? get _goal => widget.goal;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _goal?.name ?? '');
    _target = TextEditingController(
      text: _goal == null ? '' : _goals.goalAmountText(_goal!.targetCents),
    );
    _saved = TextEditingController(
      text: _goal == null ? '0' : _goals.goalAmountText(_goal!.savedCents),
    );
    _targetDate = _goal?.targetDate;
    _iconName = _goal?.iconName ?? 'savings';
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _saved.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => _targetDate = picked);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    await _goals.saveGoalFromText(
      id: _goal?.id,
      name: _name.text.trim(),
      targetText: _target.text,
      savedText: _saved.text,
      targetDate: _targetDate,
      iconName: _iconName,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: GoalEditorFormFields(
        currencyCode: widget.currencyCode,
        goal: _goal,
        nameController: _name,
        targetController: _target,
        savedController: _saved,
        targetDate: _targetDate,
        iconName: _iconName,
        goalIcons: _goalIcons,
        onPickDate: _pickDate,
        onIconChanged: (value) => setState(() => _iconName = value),
        onSave: _save,
      ),
    );
  }
}
