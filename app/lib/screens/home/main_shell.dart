import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cooking_timer.dart';
import '../../providers/order_provider.dart';
import '../../providers/timer_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/lechon_logo.dart';
import '../customers/customer_list_screen.dart';
import '../orders/order_detail_screen.dart';
import '../orders/order_list_screen.dart';
import '../timers/timer_list_screen.dart';
import 'home_screen.dart';

/// The main screen with the bottom tabs: Home, Orders, Timers, Customers.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  StreamSubscription<CookingTimer>? _timerSub;
  final _notifications = NotificationService.instance;

  @override
  void initState() {
    super.initState();
    _timerSub =
        context.read<TimerProvider>().onFinished.listen(_showTimerDone);
    _notifications.tappedPayload.addListener(_openFromNotification);
    // The app may have been opened by tapping a notification.
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _openFromNotification());
  }

  @override
  void dispose() {
    _timerSub?.cancel();
    _notifications.tappedPayload.removeListener(_openFromNotification);
    super.dispose();
  }

  void _go(int index) => setState(() => _index = index);

  void _openFromNotification() {
    final payload = _notifications.tappedPayload.value;
    if (payload == null || !mounted) return;
    _notifications.tappedPayload.value = null;

    final parts = payload.split(':');
    final id = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (parts.first == 'timer') {
      Navigator.of(context).popUntil((r) => r.isFirst);
      _go(2);
    } else if (parts.first == 'order' && id != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: id)),
      );
    }
  }

  void _showTimerDone(CookingTimer t) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const LechonLogo(size: 72),
        title: const Text('Lechon is done!'),
        content: Text(
          '${t.customerName} – ${t.title}\n'
          'The ${Fmt.durationShort(t.durationMinutes)} timer has finished.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              this.context.read<TimerProvider>().addMinutes(t, 10);
            },
            child: const Text('Cook 10 min more'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeOrders = context.watch<OrderProvider>().active.length;
    final running = context.watch<TimerProvider>().runningCount;

    Widget badge(int count, IconData icon) => Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          child: Icon(icon),
        );

    return PopScope(
      // Back button on another tab goes to Home first.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            HomeScreen(onNavigate: _go),
            const OrderListScreen(),
            const TimerListScreen(),
            const CustomerListScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _go,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: badge(activeOrders, Icons.receipt_long_outlined),
              selectedIcon: badge(activeOrders, Icons.receipt_long),
              label: 'Orders',
            ),
            NavigationDestination(
              icon: badge(running, Icons.timer_outlined),
              selectedIcon: badge(running, Icons.timer),
              label: 'Timers',
            ),
            const NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Customers',
            ),
          ],
        ),
      ),
    );
  }
}
