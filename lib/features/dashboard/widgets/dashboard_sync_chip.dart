import 'package:flutter/material.dart';

/// Compact sync status control shown in the Dashboard app bar.
class DashboardSyncChip extends StatelessWidget {
  const DashboardSyncChip({
    super.key,
    required this.statusLabel,
    required this.synced,
    required this.onSync,
  });

  final String statusLabel;
  final bool synced;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 180),
        child: ActionChip(
          avatar: Icon(synced ? Icons.cloud_done : Icons.cloud_off, size: 18),
          label: Text(
            statusLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: onSync,
        ),
      ),
    );
  }
}
