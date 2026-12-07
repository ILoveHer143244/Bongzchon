import '../database/database_helper.dart';
import '../models/enums.dart';
import '../models/order.dart';
import '../models/order_dessert.dart';
import '../models/payment.dart';

class OrderService {
  OrderService([DatabaseHelper? helper])
      : _helper = helper ?? DatabaseHelper.instance;
  final DatabaseHelper _helper;

  static const _select = '''
    SELECT o.*,
      c.name AS customer_name,
      c.phone AS customer_phone,
      c.address AS customer_address,
      (SELECT COALESCE(SUM(p.amount), 0) FROM payments p WHERE p.order_id = o.id)
        AS amount_paid,
      (SELECT COUNT(*) FROM pig_deliveries pd WHERE pd.order_id = o.id)
        AS pig_received_count
    FROM orders o
    JOIN customers c ON c.id = o.customer_id
  ''';

  String _inList(List<String> values) =>
      values.map((v) => "'$v'").join(', ');

  /// Orders not yet done or cancelled, earliest first.
  Future<List<Order>> getActive() => _query(
      'WHERE o.status IN (${_inList(OrderStatus.activeNames)}) '
      'ORDER BY o.needed_at ASC');

  /// Done and cancelled orders, newest first.
  Future<List<Order>> getHistory({String search = '', int limit = 300}) {
    final args = <Object?>[];
    var where = 'WHERE o.status IN (${_inList(OrderStatus.historyNames)})';
    if (search.trim().isNotEmpty) {
      where += ' AND (c.name LIKE ? OR c.phone LIKE ? OR o.notes LIKE ?)';
      final like = '%${search.trim()}%';
      args.addAll([like, like, like]);
    }
    return _query(
      '$where ORDER BY COALESCE(o.completed_at, o.needed_at) DESC LIMIT $limit',
      args,
    );
  }

  Future<List<Order>> getByCustomer(int customerId) => _query(
      'WHERE o.customer_id = ? ORDER BY o.needed_at DESC', [customerId]);

  Future<Order?> getById(int id) async {
    final list = await _query('WHERE o.id = ?', [id]);
    return list.isEmpty ? null : list.first;
  }

  Future<List<Order>> _query(String tail, [List<Object?> args = const []]) async {
    final db = await _helper.database;
    final rows = await db.rawQuery('$_select $tail', args);
    if (rows.isEmpty) return [];

    // Load all dessert lines for these orders in one query.
    final ids = rows.map((r) => r['id'] as int).toList();
    final dessertRows = await db.query(
      'order_desserts',
      where: 'order_id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'id',
    );
    final byOrder = <int, List<OrderDessert>>{};
    for (final r in dessertRows) {
      final d = OrderDessert.fromMap(r);
      byOrder.putIfAbsent(d.orderId!, () => []).add(d);
    }
    return rows
        .map((r) => Order.fromMap(r, desserts: byOrder[r['id']] ?? const []))
        .toList();
  }

  /// Inserts or updates an order with its dessert lines. A [downPayment] is
  /// recorded as a payment. Returns the order id.
  Future<int> save(Order order, {double downPayment = 0}) async {
    final db = await _helper.database;
    return db.transaction((txn) async {
      int id;
      if (order.id == null) {
        id = await txn.insert('orders', order.toMap()..remove('id'));
      } else {
        id = order.id!;
        await txn.update('orders', order.toMap(),
            where: 'id = ?', whereArgs: [id]);
        await txn.delete('order_desserts',
            where: 'order_id = ?', whereArgs: [id]);
      }
      for (final d in order.desserts) {
        if (d.quantity > 0) await txn.insert('order_desserts', d.toMap(id));
      }
      if (downPayment > 0) {
        await txn.insert(
          'payments',
          Payment(
            orderId: id,
            amount: downPayment,
            paidAt: DateTime.now(),
            note: 'Down payment',
          ).toMap(),
        );
      }
      return id;
    });
  }

  Future<void> updateStatus(int id, OrderStatus status) async {
    final db = await _helper.database;
    await db.update(
      'orders',
      {
        'status': status.name,
        'completed_at':
            status.isActive ? null : DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    final db = await _helper.database;
    await db.delete('orders', where: 'id = ?', whereArgs: [id]);
  }
}
