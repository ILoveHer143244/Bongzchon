import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../models/order.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';

/// Summary of one order in a list.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    this.onTap,
    this.showDate = false,
  });

  final Order order;
  final VoidCallback? onTap;

  /// Show the day as well as the time (for lists not grouped by day).
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final o = order;
    final late = o.isOverdue;
    final dessertText = o.desserts
        .where((d) => d.quantity > 0)
        .map((d) => '${d.dessert.label} ×${d.quantity}')
        .join(', ');

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.customerName,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          showDate
                              ? '${Fmt.dayLabel(o.neededAt)} · ${Fmt.time(o.neededAt)}'
                              : Fmt.time(o.neededAt),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: late ? theme.colorScheme.error : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge.order(o.status),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    label: o.fulfillment.label,
                    color: o.fulfillment == Fulfillment.delivery
                        ? Colors.indigo
                        : Colors.brown,
                    icon: o.fulfillment == Fulfillment.delivery
                        ? Icons.delivery_dining
                        : Icons.storefront,
                  ),
                  StatusBadge(
                    label: o.lechonQty > 1
                        ? '${o.lechonQty} lechon'
                        : (o.pigSource == PigSource.own ? 'Own pig' : 'Our pig'),
                    color: Colors.orange,
                    icon: Icons.restaurant,
                  ),
                  if (o.isWaitingForPig)
                    const StatusBadge(
                      label: 'Waiting for pig',
                      color: Colors.red,
                      icon: Icons.warning_amber_rounded,
                    ),
                  if (late)
                    const StatusBadge(
                      label: 'Late',
                      color: Colors.red,
                      icon: Icons.schedule,
                    ),
                  if (o.balance > 0)
                    StatusBadge(
                      label: 'Balance ${Fmt.money(o.balance)}',
                      color: Colors.amber,
                    )
                  else if (o.totalAmount > 0)
                    const StatusBadge(
                      label: 'Paid',
                      color: Colors.green,
                      icon: Icons.check,
                    ),
                ],
              ),
              if (o.packagePrice > 0 ||
                  dessertText.isNotEmpty ||
                  o.organStyle != OrganStyle.none) ...[
                const SizedBox(height: 8),
                Text(
                  [
                    if (o.organStyle != OrganStyle.none)
                      'Lamang-loob: ${o.organStyle.label}',
                    if (o.packagePrice > 0)
                      'Package ${Fmt.money(o.packagePrice)}',
                    if (dessertText.isNotEmpty) dessertText,
                  ].join(' · '),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (o.fulfillment == Fulfillment.delivery &&
                  o.addressToShow.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.place_outlined,
                        size: 18, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        o.addressToShow,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
