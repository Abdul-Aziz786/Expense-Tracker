import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_bar_chart.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_chart_amount_label.dart';
import 'package:expense_manager/features/dashboard/widgets/dashboard_chart_type_chips.dart';

/// Interactive monthly income/expense chart. Touch state is local to the chart
/// so the surrounding screen never rebuilds when a bar is selected.
class DashboardIncomeExpenseChart extends StatefulWidget {
  const DashboardIncomeExpenseChart({
    super.key,
    required this.currency,
    required this.monthIncome,
    required this.monthExpense,
    required this.onOpenType,
  });

  final String currency;
  final int monthIncome;
  final int monthExpense;
  final ValueChanged<TransactionType> onOpenType;

  @override
  State<DashboardIncomeExpenseChart> createState() =>
      _DashboardIncomeExpenseChartState();
}

class _DashboardIncomeExpenseChartState
    extends State<DashboardIncomeExpenseChart> {
  int? _touchedBar;

  void _onBarTouch(FlTouchEvent event, BarTouchResponse? response) {
    final index = response?.spot?.touchedBarGroupIndex;
    if (index != _touchedBar && mounted) {
      setState(() => _touchedBar = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = widget.currency;
    final monthIncome = widget.monthIncome;
    final monthExpense = widget.monthExpense;
    final touchedBar = _touchedBar;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'Income vs Expenses'),
            const SizedBox(height: 16),
            DashboardBarChart(
              currency: currency,
              monthIncome: monthIncome,
              monthExpense: monthExpense,
              touchedBar: touchedBar,
              onBarTouch: _onBarTouch,
            ),
            const SizedBox(height: 8),
            DashboardChartAmountLabel(
              touchedBar: touchedBar,
              monthIncome: monthIncome,
              monthExpense: monthExpense,
              currency: currency,
            ),
            const SizedBox(height: 12),
            DashboardChartTypeChips(
              monthIncome: monthIncome,
              monthExpense: monthExpense,
              currency: currency,
              selectedIndex: touchedBar,
              onOpenType: widget.onOpenType,
            ),
          ],
        ),
      ),
    );
  }
}
