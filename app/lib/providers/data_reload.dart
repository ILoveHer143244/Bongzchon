import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../services/notification_service.dart';
import 'customer_provider.dart';
import 'order_provider.dart';
import 'pig_provider.dart';
import 'timer_provider.dart';

/// Loads all data from the database into the providers.
Future<void> reloadAllData(BuildContext context) async {
  final customers = context.read<CustomerProvider>();
  final orders = context.read<OrderProvider>();
  final pigs = context.read<PigProvider>();
  final timers = context.read<TimerProvider>();
  await Future.wait([
    customers.load(),
    orders.load(),
    pigs.load(),
    timers.load(),
  ]);
}

/// After restoring a backup: reload everything and redo all notifications.
Future<void> reloadAfterRestore(BuildContext context) async {
  final orders = context.read<OrderProvider>();
  final timers = context.read<TimerProvider>();
  await NotificationService.instance.cancelAll();
  if (!context.mounted) return;
  await reloadAllData(context);
  await orders.rescheduleAllReminders();
  await timers.rescheduleAll();
}
