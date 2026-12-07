import 'package:flutter/foundation.dart';

import '../models/customer.dart';
import '../services/customer_service.dart';

class CustomerProvider extends ChangeNotifier {
  CustomerProvider([CustomerService? service])
      : _service = service ?? CustomerService();
  final CustomerService _service;

  List<Customer> _customers = [];
  List<Customer> get customers => List.unmodifiable(_customers);
  bool loaded = false;

  Future<void> load() async {
    _customers = await _service.getAll();
    loaded = true;
    notifyListeners();
  }

  Customer? byId(int? id) {
    if (id == null) return null;
    for (final c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Customers whose name, phone or address contains [query].
  List<Customer> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return customers;
    final digits = q.replaceAll(RegExp(r'\D'), '');
    return _customers.where((c) {
      return c.name.toLowerCase().contains(q) ||
          c.address.toLowerCase().contains(q) ||
          (digits.isNotEmpty &&
              c.phone.replaceAll(RegExp(r'\D'), '').contains(digits));
    }).toList();
  }

  /// A customer with the same name (case-insensitive), if any.
  Customer? findByName(String name, {int? exceptId}) {
    final n = name.trim().toLowerCase();
    for (final c in _customers) {
      if (c.id != exceptId && c.name.trim().toLowerCase() == n) return c;
    }
    return null;
  }

  Future<Customer> add(Customer customer) async {
    final saved = await _service.insert(customer);
    await load();
    return byId(saved.id) ?? saved;
  }

  Future<Customer> update(Customer customer) async {
    await _service.update(customer);
    await load();
    return byId(customer.id) ?? customer;
  }

  /// Deletes the customer, or returns a message explaining why it can't.
  Future<String?> delete(Customer customer) async {
    final linked = await _service.countLinkedRecords(customer.id!);
    if (linked > 0) {
      return '${customer.name} has $linked order/pig record(s). '
          'Delete those first, or keep the customer for your history.';
    }
    await _service.delete(customer.id!);
    await load();
    return null;
  }
}
