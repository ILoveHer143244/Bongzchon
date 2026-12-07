import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../providers/data_reload.dart';
import '../../providers/order_provider.dart';
import '../../providers/timer_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/lechon_logo.dart';
import '../../widgets/order_card.dart';
import '../../widgets/section_card.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/timer_card.dart';
import '../orders/order_detail_screen.dart';
import '../orders/order_form_screen.dart';
import '../pigs/pig_delivery_form_screen.dart';
import '../pigs/pig_delivery_list_screen.dart';
import '../timers/timer_form_screen.dart';

/// Today at a glance: quick buttons, numbers, timers and today's orders.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onNavigate});

  /// Switches the bottom tab (1 = Orders, 2 = Timers, 3 = Customers).
  final ValueChanged<int> onNavigate;

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final orders = context.watch<OrderProvider>();
    final timers = context.watch<TimerProvider>();

    final now = DateTime.now();
    final today = Fmt.dateOnly(now);
    final tomorrow = today.add(const Duration(days: 1));
    final active = orders.active;
    final late = active.where((o) => o.neededAt.isBefore(now)).toList();
    final laterToday = active
        .where((o) => !o.neededAt.isBefore(now) && o.neededAt.isBefore(tomorrow))
        .toList();
    final upcoming =
        active.where((o) => !o.neededAt.isBefore(tomorrow)).take(5).toList();
    final dueToday =
        active.where((o) => Fmt.dateOnly(o.neededAt) == today).length;
    final cooking = timers.active;
    final waitingPig = orders.waitingForPig.length;
    final unpaid = orders.unpaidActiveTotal;

    Widget orderTile(Order o, {bool showDate = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OrderCard(
            order: o,
            showDate: showDate,
            onTap: () => _push(context, OrderDetailScreen(orderId: o.id!)),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const BrandTitle()),
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        onRefresh: () => reloadAllData(context),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(Fmt.date(now),
                  style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
            ),
            const SizedBox(height: 12),
            // Quick actions.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => _push(context, const OrderFormScreen()),
                  icon: const Icon(Icons.add),
                  label: const Text('New order'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52)),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _push(context, const TimerFormScreen()),
                  icon: const Icon(Icons.timer),
                  label: const Text('New timer'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52)),
                ),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      _push(context, const PigDeliveryFormScreen()),
                  icon: const Icon(Icons.local_shipping),
                  label: const Text('Pig received'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Numbers.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatTile(
                  label: 'Due today',
                  value: '$dueToday',
                  icon: Icons.today,
                  onTap: () => onNavigate(1),
                ),
                StatTile(
                  label: 'Cooking now',
                  value: '${timers.runningCount}',
                  icon: Icons.local_fire_department,
                  onTap: () => onNavigate(2),
                ),
                StatTile(
                  label: 'Waiting for pig',
                  value: '$waitingPig',
                  icon: Icons.local_shipping_outlined,
                  highlight: waitingPig > 0,
                  onTap: () => _push(context, const PigDeliveryListScreen()),
                ),
                StatTile(
                  label: 'Unpaid (active orders)',
                  value: Fmt.money(unpaid),
                  icon: Icons.account_balance_wallet_outlined,
                  highlight: unpaid > 0,
                  onTap: () => onNavigate(1),
                ),
              ],
            ),
            if (cooking.isNotEmpty) ...[
              SectionHeader('Cooking now', count: cooking.length),
              for (final t in cooking)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () => onNavigate(2),
                    child: TimerCard(timer: t, compact: true),
                  ),
                ),
            ],
            if (late.isNotEmpty) ...[
              SectionHeader('Late', count: late.length),
              for (final o in late) orderTile(o, showDate: true),
            ],
            SectionHeader('Later today', count: laterToday.length),
            if (laterToday.isEmpty)
              const EmptyState(
                icon: Icons.event_available,
                title: 'No more orders for today',
                compact: true,
              )
            else
              for (final o in laterToday) orderTile(o),
            if (upcoming.isNotEmpty) ...[
              SectionHeader(
                'Coming up',
                trailing: TextButton(
                  onPressed: () => onNavigate(1),
                  child: const Text('See all'),
                ),
              ),
              for (final o in upcoming) orderTile(o, showDate: true),
            ],
          ],
        ),
      ),
    );
  }
}
