import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/order_provider.dart';
import '../../providers/pig_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../orders/order_detail_screen.dart';
import 'pig_delivery_form_screen.dart';

/// Pigs that customers brought in, and orders still waiting for a pig.
class PigDeliveryListScreen extends StatelessWidget {
  const PigDeliveryListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final waiting = context.watch<OrderProvider>().waitingForPig;
    final deliveries = context.watch<PigProvider>().deliveries;

    return Scaffold(
      appBar: AppBar(title: const Text('Pig drop-offs')),
      body: waiting.isEmpty && deliveries.isEmpty
          ? const EmptyState(
              icon: Icons.local_shipping_outlined,
              title: 'No pig drop-offs yet',
              message: 'When a customer brings their own pig, record who '
                  'brought it and when.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
              children: [
                if (waiting.isNotEmpty) ...[
                  SectionHeader('Waiting for pig', count: waiting.length),
                  for (final o in waiting)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        color: theme.colorScheme.errorContainer,
                        child: ListTile(
                          leading: Icon(Icons.warning_amber_rounded,
                              color: theme.colorScheme.onErrorContainer),
                          title: Text(o.customerName,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onErrorContainer)),
                          subtitle: Text(
                            'Needed ${Fmt.dayLabel(o.neededAt)} '
                            '${Fmt.time(o.neededAt)}',
                            style: TextStyle(
                                color: theme.colorScheme.onErrorContainer),
                          ),
                          trailing: FilledButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    PigDeliveryFormScreen(order: o),
                              ),
                            ),
                            child: const Text('Received'),
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  OrderDetailScreen(orderId: o.id!),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
                SectionHeader('Received pigs', count: deliveries.length),
                if (deliveries.isEmpty)
                  const EmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'None recorded yet',
                    compact: true,
                  ),
                for (final d in deliveries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        leading: const CircleAvatar(
                            child: Icon(Icons.local_shipping)),
                        title: Text(d.customerName,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          'Brought by ${d.deliveredBy}\n'
                          '${Fmt.dayLabel(d.deliveredAt)} · ${Fmt.time(d.deliveredAt)}'
                          '${d.weightKg != null ? ' · ${Fmt.kg(d.weightKg!)}' : ''}'
                          '${d.orderNeededAt != null ? '\nFor order on ${Fmt.shortDate(d.orderNeededAt!)}' : ''}',
                        ),
                        isThreeLine: true,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PigDeliveryFormScreen(delivery: d),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'pigs_fab',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PigDeliveryFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Record pig'),
      ),
    );
  }
}
