import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../services/notification_service.dart';
import '../services/order_service.dart';
import '../services/payment_service.dart';
import 'settings_provider.dart';

class OrderProvider extends ChangeNotifier {
  OrderProvider(
    this._settings, {
    OrderService? service,
    PaymentService? payments,
    NotificationService? notifications,
  })  : _service = service ?? OrderService(),
        _payments = payments ?? PaymentService(),
        _notifications = notifications ?? NotificationService.instance;

  final SettingsProvider _settings;
  final OrderService _service;
  final PaymentService _payments;
  final NotificationService _notifications;

  List<Order> _active = [];

  /// Orders not yet done/cancelled, earliest first.
  List<Order> get active => List.unmodifiable(_active);
  bool loaded = false;

  /// Goes up on every change so open screens know to refresh.
  int revision = 0;

  Future<void> load() async {
    _active = await _service.getActive();
    loaded = true;
    revision++;
    notifyListeners();
  }

  List<Order> get waitingForPig =>
      _active.where((o) => o.isWaitingForPig).toList();

  List<Order> activeFor(int customerId) =>
      _active.where((o) => o.customerId == customerId).toList();

  double get unpaidActiveTotal =>
      _active.fold(0, (sum, o) => sum + o.balance);

  Future<Order?> fetch(int id) => _service.getById(id);
  Future<List<Order>> history({String search = ''}) =>
      _service.getHistory(search: search);
  Future<List<Order>> forCustomer(int customerId) =>
      _service.getByCustomer(customerId);
  Future<List<Payment>> paymentsFor(int orderId) =>
      _payments.getForOrder(orderId);

  /// Saves a new or edited order. Returns its id.
  Future<int> save(Order order, {double downPayment = 0}) async {
    final id = await _service.save(order, downPayment: downPayment);
    await load();
    await _syncReminder(id);
    return id;
  }

  Future<void> setStatus(Order order, OrderStatus status) async {
    await _service.updateStatus(order.id!, status);
    await load();
    await _syncReminder(order.id!);
  }

  Future<void> addPayment(Payment payment) async {
    await _payments.add(payment);
    await load();
  }

  Future<void> deletePayment(Payment payment) async {
    await _payments.delete(payment.id!);
    await load();
  }

  Future<void> delete(Order order) async {
    await _service.delete(order.id!);
    await _notifications.cancelOrderReminder(order.id!);
    await load();
  }

  Future<void> _syncReminder(int id) async {
    final o = await _service.getById(id);
    if (o == null) return;
    await _notifications.syncOrderReminder(o, _settings.reminderMinutes);
  }

  /// Re-creates reminders for every active order (after a settings change
  /// or a restore).
  Future<void> rescheduleAllReminders() async {
    for (final o in _active) {
      await _notifications.syncOrderReminder(o, _settings.reminderMinutes);
    }
  }
}
