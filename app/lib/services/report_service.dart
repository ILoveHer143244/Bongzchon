import '../database/database_helper.dart';
import '../models/enums.dart';

/// Totals for the Reports screen.
class ReportSummary {
  const ReportSummary({
    required this.ordersDone,
    required this.ordersCancelled,
    required this.lechonCount,
    required this.sales,
    required this.paymentsReceived,
    required this.deliveries,
    required this.pickups,
    required this.ownPigs,
    required this.ourPigs,
    required this.packages,
    required this.desserts,
    required this.organs,
    required this.unpaidOrders,
    required this.unpaidTotal,
  });

  /// Orders marked Done in the period.
  final int ordersDone;
  final int ordersCancelled;
  final int lechonCount;

  /// Total amount of the orders marked Done in the period.
  final double sales;

  /// Money recorded as payments in the period.
  final double paymentsReceived;
  final int deliveries;
  final int pickups;
  final int ownPigs;
  final int ourPigs;

  /// Package price -> number sold.
  final Map<int, int> packages;
  final Map<Dessert, int> desserts;
  final Map<OrganStyle, int> organs;

  /// Unpaid balances across all non-cancelled orders (not limited to period).
  final int unpaidOrders;
  final double unpaidTotal;
}

class ReportService {
  ReportService([DatabaseHelper? helper])
      : _helper = helper ?? DatabaseHelper.instance;
  final DatabaseHelper _helper;

  /// [from] is inclusive, [to] exclusive. Null means no limit.
  Future<ReportSummary> summary({DateTime? from, DateTime? to}) async {
    final db = await _helper.database;

    String range(String column) {
      final parts = <String>[];
      if (from != null) parts.add("$column >= '${from.toIso8601String()}'");
      if (to != null) parts.add("$column < '${to.toIso8601String()}'");
      return parts.isEmpty ? '1 = 1' : parts.join(' AND ');
    }

    final doneWhere = "o.status = 'done' AND ${range('o.completed_at')}";

    final totals = (await db.rawQuery('''
      SELECT COUNT(*) AS n,
        COALESCE(SUM(o.lechon_qty), 0) AS qty,
        COALESCE(SUM(o.total_amount), 0) AS sales,
        COALESCE(SUM(CASE WHEN o.fulfillment = 'delivery' THEN 1 ELSE 0 END), 0) AS deliveries,
        COALESCE(SUM(CASE WHEN o.fulfillment = 'pickup' THEN 1 ELSE 0 END), 0) AS pickups,
        COALESCE(SUM(CASE WHEN o.pig_source = 'own' THEN 1 ELSE 0 END), 0) AS own_pigs,
        COALESCE(SUM(CASE WHEN o.pig_source = 'ours' THEN 1 ELSE 0 END), 0) AS our_pigs
      FROM orders o WHERE $doneWhere
    ''')).first;

    final cancelled = (await db.rawQuery('''
      SELECT COUNT(*) AS n FROM orders o
      WHERE o.status = 'cancelled' AND ${range('o.completed_at')}
    ''')).first['n'] as int;

    final paid = (await db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) AS total FROM payments
      WHERE ${range('paid_at')}
    ''')).first['total'] as num;

    final packageRows = await db.rawQuery('''
      SELECT o.package_price AS price, COUNT(*) AS n FROM orders o
      WHERE $doneWhere AND o.package_price > 0
      GROUP BY o.package_price ORDER BY o.package_price
    ''');

    final organRows = await db.rawQuery('''
      SELECT o.organ_style AS style, COUNT(*) AS n FROM orders o
      WHERE $doneWhere GROUP BY o.organ_style
    ''');

    final dessertRows = await db.rawQuery('''
      SELECT d.dessert AS dessert, SUM(d.quantity) AS qty
      FROM order_desserts d JOIN orders o ON o.id = d.order_id
      WHERE $doneWhere GROUP BY d.dessert
    ''');

    final unpaid = (await db.rawQuery('''
      SELECT COUNT(*) AS n, COALESCE(SUM(bal), 0) AS total FROM (
        SELECT o.total_amount -
          (SELECT COALESCE(SUM(p.amount), 0) FROM payments p WHERE p.order_id = o.id)
          AS bal
        FROM orders o WHERE o.status != 'cancelled'
      ) WHERE bal > 0.005
    ''')).first;

    return ReportSummary(
      ordersDone: totals['n'] as int,
      ordersCancelled: cancelled,
      lechonCount: (totals['qty'] as num).toInt(),
      sales: (totals['sales'] as num).toDouble(),
      paymentsReceived: paid.toDouble(),
      deliveries: (totals['deliveries'] as num).toInt(),
      pickups: (totals['pickups'] as num).toInt(),
      ownPigs: (totals['own_pigs'] as num).toInt(),
      ourPigs: (totals['our_pigs'] as num).toInt(),
      packages: {
        for (final r in packageRows) r['price'] as int: r['n'] as int,
      },
      organs: {
        for (final r in organRows)
          enumFromName(OrganStyle.values, r['style'] as String?,
              OrganStyle.none): r['n'] as int,
      },
      desserts: {
        for (final r in dessertRows)
          enumFromName(Dessert.values, r['dessert'] as String?, Dessert.puto):
              (r['qty'] as num).toInt(),
      },
      unpaidOrders: unpaid['n'] as int,
      unpaidTotal: (unpaid['total'] as num).toDouble(),
    );
  }
}
