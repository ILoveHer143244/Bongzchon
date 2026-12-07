import 'enums.dart';

/// One dessert line on an order, e.g. "Puto x 2 @ ₱350".
class OrderDessert {
  const OrderDessert({
    this.id,
    this.orderId,
    required this.dessert,
    required this.quantity,
    this.unitPrice = 0,
  });

  final int? id;
  final int? orderId;
  final Dessert dessert;
  final int quantity;
  final double unitPrice;

  double get subtotal => quantity * unitPrice;

  factory OrderDessert.fromMap(Map<String, Object?> m) => OrderDessert(
        id: m['id'] as int?,
        orderId: m['order_id'] as int?,
        dessert: enumFromName(Dessert.values, m['dessert'] as String?, Dessert.puto),
        quantity: m['quantity'] as int,
        unitPrice: (m['unit_price'] as num).toDouble(),
      );

  Map<String, Object?> toMap(int orderId) => {
        'order_id': orderId,
        'dessert': dessert.name,
        'quantity': quantity,
        'unit_price': unitPrice,
      };
}
