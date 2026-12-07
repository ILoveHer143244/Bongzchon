import 'package:flutter/foundation.dart';

import '../models/pig_delivery.dart';
import '../services/pig_service.dart';
import 'order_provider.dart';

/// Pigs brought in by customers (who brought them and when).
class PigProvider extends ChangeNotifier {
  PigProvider(this._orders, [PigService? service])
      : _service = service ?? PigService();
  final OrderProvider _orders;
  final PigService _service;

  List<PigDelivery> _deliveries = [];
  List<PigDelivery> get deliveries => List.unmodifiable(_deliveries);

  Future<void> load() async {
    _deliveries = await _service.getAll();
    notifyListeners();
  }

  List<PigDelivery> forOrder(int orderId) =>
      _deliveries.where((d) => d.orderId == orderId).toList();

  List<PigDelivery> forCustomer(int customerId) =>
      _deliveries.where((d) => d.customerId == customerId).toList();

  Future<void> save(PigDelivery delivery) async {
    await _service.save(delivery);
    await load();
    await _orders.load(); // updates "waiting for pig"
  }

  Future<void> delete(PigDelivery delivery) async {
    await _service.delete(delivery.id!);
    await load();
    await _orders.load();
  }
}
