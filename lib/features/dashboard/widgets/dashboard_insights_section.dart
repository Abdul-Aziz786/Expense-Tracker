import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:expense_manager/providers/snapshot_view_model.dart';
import 'package:expense_manager/core/services/insights_service.dart';
import 'package:expense_manager/features/common/widgets/section_header.dart';

class DashboardInsightsSection extends StatelessWidget {
  const DashboardInsightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final insights = context.select<SnapshotViewModel, List<Insight>>(
      (snapshot) => snapshot.insights,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Smart Insights'),
        const SizedBox(height: 8),
        if (insights.isEmpty)
          const Text('Add a few transactions to unlock insights.')
        else
          for (final insight in insights)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(_iconForInsight(insight.icon)),
                ),
                title: Text(insight.title),
                subtitle: Text(insight.detail),
              ),
            ),
      ],
    );
  }

  static IconData _iconForInsight(String key) => switch (key) {
    'trending_up' => Icons.trending_up,
    'trending_down' => Icons.trending_down,
    'category' => Icons.category,
    'warning' => Icons.warning_amber,
    'savings' => Icons.savings,
    _ => Icons.calendar_month,
  };
}
