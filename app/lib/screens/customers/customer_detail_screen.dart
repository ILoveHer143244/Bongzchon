import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/customer.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../providers/customer_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/pig_provider.dart';
import '../../utils/contact_actions.dart';
import '../../utils/formatters.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/order_card.dart';
import '../../widgets/section_card.dart';
import '../orders/order_detail_screen.dart';
import '../orders/order_form_screen.dart';
import 'customer_form_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  const CustomerDetailScreen({super.key, required this.customerId});
  final int customerId;

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  List<Order>? _orders;
  int _loadedRevision = -1;

  Future<void> _loadOrders() async {
    final orders =
        await context.read<OrderProvider>().forCustomer(widget.customerId);
    if (mounted) setState(() => _orders = orders);
  }

  Future<void> _delete(Customer c) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete ${c.name}?',
      message: 'This customer will be removed from your list.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final error = await context.read<CustomerProvider>().delete(c);
    if (!mounted) return;
    if (error != null) {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Can't delete"),
          content: Text(error),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    Navigator.pop(context);
    showSnack(context, '${c.name} deleted');
  }

  void _openOrder(Order o) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id!)),
      );

  @override
  Widget build(BuildContext context) {
    final customer = context.watch<CustomerProvider>().byId(widget.customerId);
    final revision = context.watch<OrderProvider>().revision;
    final pigs = context.watch<PigProvider>().forCustomer(widget.customerId);

    if (revision != _loadedRevision) {
      _loadedRevision = revision;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadOrders());
    }

    if (customer == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
            icon: Icons.person_off, title: 'Customer not found'),
      );
    }

    final theme = Theme.of(context);
    final orders = _orders ?? const <Order>[];
    final active = orders.where((o) => o.isActive).toList()
      ..sort((a, b) => a.neededAt.compareTo(b.neededAt));
    final past = orders.where((o) => !o.isActive).toList();
    final unpaid = orders
        .where((o) => o.status != OrderStatus.cancelled)
        .fold<double>(0, (s, o) => s + o.balance);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CustomerFormScreen(customer: customer),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(customer),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(customer.name,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  if (customer.phone.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(customer.phone, style: theme.textTheme.titleMedium),
                  ],
                  if (customer.address.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.place_outlined, size: 20),
                        const SizedBox(width: 6),
                        Expanded(child: Text(customer.address)),
                      ],
                    ),
                  ],
                  if (customer.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(customer.notes,
                        style: theme.textTheme.bodyMedium?.copyWith(
                            fontStyle: FontStyle.italic)),
                  ],
                  const SizedBox(height: 12),
                  ContactButtons(phone: customer.phone),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      Text('${orders.length} order(s)'),
                      if (unpaid > 0)
                        Text('Unpaid: ${Fmt.money(unpaid)}',
                            style: TextStyle(
                                color: theme.colorScheme.error,
                                fontWeight: FontWeight.w700)),
                      Text('Customer since ${Fmt.shortDate(customer.createdAt)}'
                          ' ${customer.createdAt.year}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SectionHeader('Active orders', count: active.length),
          if (_orders == null)
            const Center(child: CircularProgressIndicator())
          else if (active.isEmpty)
            const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No active orders',
                compact: true)
          else
            for (final o in active)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OrderCard(
                    order: o, showDate: true, onTap: () => _openOrder(o)),
              ),
          if (pigs.isNotEmpty) ...[
            SectionHeader('Pig drop-offs', count: pigs.length),
            Card(
              child: Column(
                children: [
                  for (final p in pigs)
                    ListTile(
                      leading: const Icon(Icons.local_shipping_outlined),
                      title: Text('Brought by ${p.deliveredBy}'),
                      subtitle: Text(Fmt.dateTime(p.deliveredAt) +
                          (p.weightKg != null ? ' · ${Fmt.kg(p.weightKg!)}' : '')),
                    ),
                ],
              ),
            ),
          ],
          if (past.isNotEmpty) ...[
            SectionHeader('Past orders', count: past.length),
            for (final o in past)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OrderCard(
                    order: o, showDate: true, onTap: () => _openOrder(o)),
              ),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'customer_new_order',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderFormScreen(customer: customer),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('New order'),
      ),
    );
  }
}
