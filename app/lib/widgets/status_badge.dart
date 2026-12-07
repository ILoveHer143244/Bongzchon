import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/enums.dart';

/// Small colored pill, e.g. "Cooking" or "Unpaid ₱500".
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  StatusBadge.order(OrderStatus status, {super.key})
      : label = status.label,
        color = AppTheme.orderStatusColor(status),
        icon = null;

  StatusBadge.timer(TimerStatus status, {super.key})
      : label = status.label,
        color = AppTheme.timerStatusColor(status),
        icon = null;

  final String label;
  final MaterialColor color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) =
        AppTheme.statusColors(color, Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
