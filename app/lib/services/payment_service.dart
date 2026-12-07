import '../database/database_helper.dart';
import '../models/payment.dart';

class PaymentService {
  PaymentService([DatabaseHelper? helper])
      : _helper = helper ?? DatabaseHelper.instance;
  final DatabaseHelper _helper;

  Future<List<Payment>> getForOrder(int orderId) async {
    final db = await _helper.database;
    final rows = await db.query('payments',
        where: 'order_id = ?', whereArgs: [orderId], orderBy: 'paid_at');
    return rows.map(Payment.fromMap).toList();
  }

  Future<void> add(Payment payment) async {
    final db = await _helper.database;
    await db.insert('payments', payment.toMap()..remove('id'));
  }

  Future<void> delete(int id) async {
    final db = await _helper.database;
    await db.delete('payments', where: 'id = ?', whereArgs: [id]);
  }
}
