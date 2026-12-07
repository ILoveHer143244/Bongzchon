import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/order.dart';
import '../../providers/order_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_badge.dart';
import '../orders/order_detail_screen.dart';

/// Orders that were marked Done (or cancelled).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';
  bool _showCancelled = true;
  List<Order>? _orders;
  int _loadedRevision = -1;
  Timer? _debounce;

  Future<void> _load() async {
    final list = await context.read<OrderProvider>().history(search: _query);
    if (mounted) setState(() => _orders = list);
  }

  void _onSearch(String v) {
    _query = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final revision = context.watch<OrderProvider>().revision;
    if (revision != _loadedRevision) {
      _loadedRevision = revision;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }

    final all = _orders;
    final orders = all
        ?.where((o) => _showCancelled || o.status != OrderStatus.cancelled)
        .toList();

    final groups = <DateTime, List<Order>>{};
    for (final o in orders ?? const <Order>[]) {
      groups
          .putIfAbsent(Fmt.dateOnly(o.completedAt ?? o.neededAt), () => [])
          .add(o);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search customer, number, notes',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: _onSearch,
            ),
          ),
          SwitchListTile(
            title: const Text('Show cancelled orders'),
            value: _showCancelled,
            onChanged: (v) => setState(() => _showCancelled = v),
          ),
          Expanded(
            child: orders == null
                ? const Center(child: CircularProgressIndicator())
                : orders.isEmpty
                    ? const EmptyState(
                        icon: Icons.history,
                        title: 'Nothing here yet',
                        message: 'Orders you mark as DONE will show up here.',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
                        children: [
                          for (final e in groups.entries) ...[
                            SectionHeader(Fmt.dayLabel(e.key),
                                count: e.value.length),
                            for (final o in e.value) _tile(o),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _tile(Order o) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          title: Text(o.customerName,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
            'Needed ${Fmt.shortDate(o.neededAt)} ${Fmt.time(o.neededAt)} · '
            '${o.fulfillment.label}\n'
            'Total ${Fmt.money(o.totalAmount)}'
            '${o.balance > 0 ? ' · Unpaid ${Fmt.money(o.balance)}' : ''}',
            style: o.balance > 0 && o.status == OrderStatus.done
                ? TextStyle(color: theme.colorScheme.error)
                : null,
          ),
          isThreeLine: true,
          trailing: StatusBadge.order(o.status),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => OrderDetailScreen(orderId: o.id!)),
          ),
        ),
      ),
    );
  }
}
