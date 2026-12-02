import 'package:flutter/material.dart';

class AppDialogHeader extends StatelessWidget {
  const AppDialogHeader({
    super.key,
    required this.title,
    required this.icon,
    required this.iconContainerColor,
    required this.iconForegroundColor,
  });

  final String title;
  final IconData? icon;
  final Color iconContainerColor;
  final Color iconForegroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleLarge?.copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w700,
    );
    final dialogIcon = icon;
    if (dialogIcon == null) return Text(title, style: titleStyle);

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: iconContainerColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Icon(dialogIcon, color: iconForegroundColor, size: 24),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(child: Text(title, style: titleStyle)),
      ],
    );
  }
}
