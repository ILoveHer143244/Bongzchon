import '../database/database_helper.dart';
import '../models/cooking_timer.dart';

class TimerService {
  TimerService([DatabaseHelper? helper])
      : _helper = helper ?? DatabaseHelper.instance;
  final DatabaseHelper _helper;

  static const _select = '''
    SELECT t.*, c.name AS customer_name
    FROM cooking_timers t
    JOIN customers c ON c.id = t.customer_id
  ''';

  /// Unfinished timers, plus finished ones that haven't been cleared.
  Future<List<CookingTimer>> getAll() async {
    final db = await _helper.database;
    final rows = await db.rawQuery('$_select ORDER BY t.id');
    return rows.map(CookingTimer.fromMap).toList();
  }

  Future<CookingTimer?> getById(int id) async {
    final db = await _helper.database;
    final rows = await db.rawQuery('$_select WHERE t.id = ?', [id]);
    return rows.isEmpty ? null : CookingTimer.fromMap(rows.first);
  }

  Future<int> insert(CookingTimer timer) async {
    final db = await _helper.database;
    return db.insert('cooking_timers', timer.toMap()..remove('id'));
  }

  Future<void> update(CookingTimer timer) async {
    final db = await _helper.database;
    await db.update('cooking_timers', timer.toMap(),
        where: 'id = ?', whereArgs: [timer.id]);
  }

  Future<void> delete(int id) async {
    final db = await _helper.database;
    await db.delete('cooking_timers', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteFinished() async {
    final db = await _helper.database;
    await db.delete('cooking_timers', where: "status = 'finished'");
  }
}
