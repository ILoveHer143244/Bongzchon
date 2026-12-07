class Customer {
  const Customer({
    this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
    required this.createdAt,
    this.orderCount = 0,
  });

  final int? id;
  final String name;
  final String phone;
  final String address;
  final String notes;
  final DateTime createdAt;

  /// Number of orders (filled in by list queries only).
  final int orderCount;

  factory Customer.fromMap(Map<String, Object?> m) => Customer(
        id: m['id'] as int?,
        name: m['name'] as String,
        phone: (m['phone'] as String?) ?? '',
        address: (m['address'] as String?) ?? '',
        notes: (m['notes'] as String?) ?? '',
        createdAt: DateTime.parse(m['created_at'] as String),
        orderCount: (m['order_count'] as int?) ?? 0,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'notes': notes.trim(),
        'created_at': createdAt.toIso8601String(),
      };

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    String? address,
    String? notes,
  }) =>
      Customer(
        id: id ?? this.id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        address: address ?? this.address,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        orderCount: orderCount,
      );

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}
