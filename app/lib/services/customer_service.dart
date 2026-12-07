import '../database/database_helper.dart';
import '../models/customer.dart';

class CustomerService {
  CustomerService([DatabaseHelper? helper])
      : _helper = helper ?? DatabaseHelper.instance;
  final DatabaseHelper _helper;

  Future<List<Customer>> getAll() async {
    final db = await _helper.database;
    final rows = await db.rawQuery('''
      SELECT c.*,
        (SELECT COUNT(*) FROM orders o WHERE o.customer_id = c.id) AS order_count
      FROM customers c
      ORDER BY c.name COLLATE NOCASE
    ''');
    return rows.map(Customer.fromMap).toList();
  }

  Future<Customer?> getById(int id) async {
    final db = await _helper.database;
    final rows = await db.rawQuery('''
      SELECT c.*,
        (SELECT COUNT(*) FROM orders o WHERE o.customer_id = c.id) AS order_count
      FROM customers c WHERE c.id = ?
    ''', [id]);
    return rows.isEmpty ? null : Customer.fromMap(rows.first);
  }

  Future<Customer> insert(Customer customer) async {
    final db = await _helper.database;
    final id = await db.insert('customers', customer.toMap()..remove('id'));
    return customer.copyWith(id: id);
  }

  Future<void> update(Customer customer) async {
    final db = await _helper.database;
    await db.update('customers', customer.toMap(),
        where: 'id = ?', whereArgs: [customer.id]);
  }

  /// Orders + pig deliveries that point to this customer. A customer with
  /// records can't be deleted (so the history stays correct).
  Future<int> countLinkedRecords(int id) async {
    final db = await _helper.database;
    final rows = await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM orders WHERE customer_id = ?) +
        (SELECT COUNT(*) FROM pig_deliveries WHERE customer_id = ?) AS n
    ''', [id, id]);
    return rows.first['n'] as int;
  }

  Future<void> delete(int id) async {
    final db = await _helper.database;
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }
}
