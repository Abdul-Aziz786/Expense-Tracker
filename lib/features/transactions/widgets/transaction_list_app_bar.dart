import 'package:flutter/material.dart';

/// Renders the transaction list's title and export action.
class TransactionListAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const TransactionListAppBar({super.key, required this.onExport});

  final VoidCallback onExport;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Transactions'),
      actions: [
        IconButton(
          tooltip: 'Export Filtered CSV',
          icon: const Icon(Icons.file_download),
          onPressed: onExport,
        ),
      ],
    );
  }
}
