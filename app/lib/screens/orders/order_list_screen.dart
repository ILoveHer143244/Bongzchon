import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/order.dart';
import '../../providers/order_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/order_card.dart';
import '../../widgets/section_card.dart';
import '../history/history_screen.dart';
import 'order_detail_screen.dart';
import 'order_form_screen.dart';

enum _Filter {
  all('All'),
  pending('Pending'),
  cooking('Cooking'),
  ready('Ready'),
  delivery('Delivery'),
  pickup('Pick-up'),
  unpaid('Unpaid'),
  waitingPig('Waiting for pig');

  const _Filter(this.label);
  final String label;

  bool matches(Order o) => switch (this) {
        all => true,
        pending => o.status == OrderStatus.pending,
        cooking => o.status == OrderStatus.cooking,
        ready => o.status == OrderStatus.ready,
        delivery => o.fulfillment == Fulfillment.delivery,
        pickup => o.fulfillment == Fulfillment.pickup,
        unpaid => o.balance > 0,
        waitingPig => o.isWaitingForPig,
      };
}

/// All active orders, grouped by the day they're needed.
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  String _query = '';
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final q = _query.trim().toLowerCase();
    final orders = provider.active.where((o) {
      if (!_filter.matches(o)) return false;
      if (q.isEmpty) return true;
      return o.customerName.toLowerCase().contains(q) ||
          o.customerPhone.contains(q) ||
          o.addressToShow.toLowerCase().contains(q) ||
          o.notes.toLowerCase().contains(q);
    }).toList();

    // Group by day.
    final groups = <DateTime, List<Order>>{};
    for (final o in orders) {
      groups.putIfAbsent(Fmt.dateOnly(o.neededAt), () => []).add(o);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HistoryScreen())),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search customer, number, address',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          // Sizes itself to the chips, so big fonts don't get cut off.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                for (final f in _Filter.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: !provider.loaded
                ? const Center(child: CircularProgressIndicator())
                : orders.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: provider.active.isEmpty
                            ? 'No orders yet'
                            : 'No orders match',
                        message: provider.active.isEmpty
                            ? 'Tap "New order" to add your first lechon order.'
                            : 'Try another search or filter.',
                      )
                    : RefreshIndicator(
                        onRefresh: provider.load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                          children: [
                            for (final entry in groups.entries) ...[
                              SectionHeader(Fmt.dayLabel(entry.key),
                                  count: entry.value.length),
                              for (final o in entry.value)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: OrderCard(
                                    order: o,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            OrderDetailScreen(orderId: o.id!),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'orders_fab',
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const OrderFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('New order'),
      ),
    );
  }
}
