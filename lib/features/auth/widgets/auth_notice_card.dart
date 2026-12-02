import 'package:flutter/material.dart';

class AuthNoticeCard extends StatelessWidget {
  const AuthNoticeCard({
    super.key,
    required this.message,
    this.padding = const EdgeInsets.all(12),
  });

  final String message;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(padding: padding, child: Text(message)),
    );
  }
}
