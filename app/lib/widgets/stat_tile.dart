import 'package:flutter/material.dart';

/// Big number with a label, two per row on a phone.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  /// Uses warning colors (e.g. unpaid, waiting for pig).
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = highlight
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.secondaryContainer;
    final fg = highlight
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onSecondaryContainer;
    // Two per row: screen width minus list padding (24) and the gap (8).
    final width = (MediaQuery.sizeOf(context).width - 24 - 8) / 2;

    return SizedBox(
      width: width,
      child: Card(
        color: bg,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: fg),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800, color: fg),
                  ),
                ),
                Text(label,
                    style: theme.textTheme.bodyMedium?.copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
