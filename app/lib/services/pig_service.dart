import '../database/database_helper.dart';
import '../models/pig_delivery.dart';

class PigService {
  PigService([DatabaseHelper? helper])
      : _helper = helper ?? DatabaseHelper.instance;
  final DatabaseHelper _helper;

  static const _select = '''
    SELECT pd.*, c.name AS customer_name, o.needed_at AS order_needed_at
    FROM pig_deliveries pd
    JOIN customers c ON c.id = pd.customer_id
    LEFT JOIN orders o ON o.id = pd.order_id
  ''';

  Future<List<PigDelivery>> getAll() async {
    final db = await _helper.database;
    final rows = await db.rawQuery('$_select ORDER BY pd.delivered_at DESC');
    return rows.map(PigDelivery.fromMap).toList();
  }

  Future<List<PigDelivery>> getForOrder(int orderId) async {
    final db = await _helper.database;
    final rows = await db.rawQuery(
        '$_select WHERE pd.order_id = ? ORDER BY pd.delivered_at', [orderId]);
    return rows.map(PigDelivery.fromMap).toList();
  }

  Future<List<PigDelivery>> getForCustomer(int customerId) async {
    final db = await _helper.database;
    final rows = await db.rawQuery(
        '$_select WHERE pd.customer_id = ? ORDER BY pd.delivered_at DESC',
        [customerId]);
    return rows.map(PigDelivery.fromMap).toList();
  }

  Future<void> save(PigDelivery delivery) async {
    final db = await _helper.database;
    if (delivery.id == null) {
      await db.insert('pig_deliveries', delivery.toMap()..remove('id'));
    } else {
      await db.update('pig_deliveries', delivery.toMap(),
          where: 'id = ?', whereArgs: [delivery.id]);
    }
  }

  Future<void> delete(int id) async {
    final db = await _helper.database;
    await db.delete('pig_deliveries', where: 'id = ?', whereArgs: [id]);
  }
}
