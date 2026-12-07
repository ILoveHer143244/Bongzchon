class Payment {
  const Payment({
    this.id,
    required this.orderId,
    required this.amount,
    required this.paidAt,
    this.note = '',
  });

  final int? id;
  final int orderId;
  final double amount;
  final DateTime paidAt;
  final String note;

  factory Payment.fromMap(Map<String, Object?> m) => Payment(
        id: m['id'] as int?,
        orderId: m['order_id'] as int,
        amount: (m['amount'] as num).toDouble(),
        paidAt: DateTime.parse(m['paid_at'] as String),
        note: (m['note'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'order_id': orderId,
        'amount': amount,
        'paid_at': paidAt.toIso8601String(),
        'note': note.trim(),
      };
}
