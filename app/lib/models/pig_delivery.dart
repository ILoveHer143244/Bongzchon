/// A record of a customer's own pig being dropped off: who brought it and when.
class PigDelivery {
  const PigDelivery({
    this.id,
    required this.customerId,
    this.orderId,
    required this.deliveredBy,
    required this.deliveredAt,
    this.weightKg,
    this.notes = '',
    required this.createdAt,
    this.customerName = '',
    this.orderNeededAt,
  });

  final int? id;
  final int customerId;
  final int? orderId;

  /// Name of the person who brought the pig.
  final String deliveredBy;
  final DateTime deliveredAt;
  final double? weightKg;
  final String notes;
  final DateTime createdAt;

  // Joined fields (read-only).
  final String customerName;
  final DateTime? orderNeededAt;

  factory PigDelivery.fromMap(Map<String, Object?> m) => PigDelivery(
        id: m['id'] as int?,
        customerId: m['customer_id'] as int,
        orderId: m['order_id'] as int?,
        deliveredBy: m['delivered_by'] as String,
        deliveredAt: DateTime.parse(m['delivered_at'] as String),
        weightKg: (m['weight_kg'] as num?)?.toDouble(),
        notes: (m['notes'] as String?) ?? '',
        createdAt: DateTime.parse(m['created_at'] as String),
        customerName: (m['customer_name'] as String?) ?? '',
        orderNeededAt: m['order_needed_at'] == null
            ? null
            : DateTime.parse(m['order_needed_at'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'customer_id': customerId,
        'order_id': orderId,
        'delivered_by': deliveredBy.trim(),
        'delivered_at': deliveredAt.toIso8601String(),
        'weight_kg': weightKg,
        'notes': notes.trim(),
        'created_at': createdAt.toIso8601String(),
      };
}
