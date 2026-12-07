import 'enums.dart';
import 'order_dessert.dart';

/// A lechon order. Linked to a [customerId]; the customer's name/phone/address
/// are joined in by queries for display.
class Order {
  const Order({
    this.id,
    required this.customerId,
    required this.neededAt,
    required this.fulfillment,
    this.deliveryAddress = '',
    this.deliveryFee = 0,
    required this.pigSource,
    this.pigWeightKg,
    this.lechonQty = 1,
    this.lechonPrice = 0,
    this.organStyle = OrganStyle.fried,
    this.packagePrice = 0,
    this.notes = '',
    this.status = OrderStatus.pending,
    this.totalAmount = 0,
    required this.createdAt,
    this.completedAt,
    this.desserts = const [],
    this.customerName = '',
    this.customerPhone = '',
    this.customerAddress = '',
    this.amountPaid = 0,
    this.pigReceivedCount = 0,
  });

  final int? id;
  final int customerId;

  /// The date and time the customer needs the lechon.
  final DateTime neededAt;
  final Fulfillment fulfillment;
  final String deliveryAddress;
  final double deliveryFee;

  final PigSource pigSource;

  /// Size of the pig (mostly for pigs from us).
  final double? pigWeightKg;
  final int lechonQty;

  /// Price per lechon. For a customer's own pig this is the cooking fee.
  final double lechonPrice;
  final OrganStyle organStyle;

  /// Food package: 0 (none), 1500, 2500 or 3500.
  final int packagePrice;
  final String notes;
  final OrderStatus status;
  final double totalAmount;
  final DateTime createdAt;
  final DateTime? completedAt;

  final List<OrderDessert> desserts;

  // Joined, read-only fields.
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final double amountPaid;
  final int pigReceivedCount;

  double get balance {
    final b = totalAmount - amountPaid;
    return b > 0.005 ? b : 0;
  }

  bool get isFullyPaid => balance == 0;
  bool get isActive => status.isActive;

  /// The customer brings their own pig but nobody has recorded receiving it.
  bool get isWaitingForPig =>
      pigSource == PigSource.own && pigReceivedCount == 0 && isActive;

  bool get isOverdue => isActive && neededAt.isBefore(DateTime.now());

  String get addressToShow =>
      deliveryAddress.trim().isNotEmpty ? deliveryAddress : customerAddress;

  int get dessertCount => desserts.fold(0, (sum, d) => sum + d.quantity);

  /// Grand total of an order from its parts.
  static double computeTotal({
    required int lechonQty,
    required double lechonPrice,
    required int packagePrice,
    required Iterable<OrderDessert> desserts,
    required Fulfillment fulfillment,
    required double deliveryFee,
  }) {
    final dessertTotal = desserts.fold<double>(0, (s, d) => s + d.subtotal);
    return lechonQty * lechonPrice +
        packagePrice +
        dessertTotal +
        (fulfillment == Fulfillment.delivery ? deliveryFee : 0);
  }

  factory Order.fromMap(Map<String, Object?> m,
          {List<OrderDessert> desserts = const []}) =>
      Order(
        id: m['id'] as int?,
        customerId: m['customer_id'] as int,
        neededAt: DateTime.parse(m['needed_at'] as String),
        fulfillment: enumFromName(
            Fulfillment.values, m['fulfillment'] as String?, Fulfillment.pickup),
        deliveryAddress: (m['delivery_address'] as String?) ?? '',
        deliveryFee: (m['delivery_fee'] as num?)?.toDouble() ?? 0,
        pigSource:
            enumFromName(PigSource.values, m['pig_source'] as String?, PigSource.ours),
        pigWeightKg: (m['pig_weight_kg'] as num?)?.toDouble(),
        lechonQty: (m['lechon_qty'] as int?) ?? 1,
        lechonPrice: (m['lechon_price'] as num?)?.toDouble() ?? 0,
        organStyle: enumFromName(
            OrganStyle.values, m['organ_style'] as String?, OrganStyle.none),
        packagePrice: (m['package_price'] as int?) ?? 0,
        notes: (m['notes'] as String?) ?? '',
        status: enumFromName(
            OrderStatus.values, m['status'] as String?, OrderStatus.pending),
        totalAmount: (m['total_amount'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.parse(m['created_at'] as String),
        completedAt: m['completed_at'] == null
            ? null
            : DateTime.parse(m['completed_at'] as String),
        desserts: desserts,
        customerName: (m['customer_name'] as String?) ?? '',
        customerPhone: (m['customer_phone'] as String?) ?? '',
        customerAddress: (m['customer_address'] as String?) ?? '',
        amountPaid: (m['amount_paid'] as num?)?.toDouble() ?? 0,
        pigReceivedCount: (m['pig_received_count'] as int?) ?? 0,
      );

  /// Only the columns of the `orders` table.
  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'customer_id': customerId,
        'needed_at': neededAt.toIso8601String(),
        'fulfillment': fulfillment.name,
        'delivery_address': deliveryAddress.trim(),
        'delivery_fee': fulfillment == Fulfillment.delivery ? deliveryFee : 0,
        'pig_source': pigSource.name,
        'pig_weight_kg': pigWeightKg,
        'lechon_qty': lechonQty,
        'lechon_price': lechonPrice,
        'organ_style': organStyle.name,
        'package_price': packagePrice,
        'notes': notes.trim(),
        'status': status.name,
        'total_amount': totalAmount,
        'created_at': createdAt.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
      };

  Order copyWith({
    int? id,
    OrderStatus? status,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    List<OrderDessert>? desserts,
  }) =>
      Order(
        id: id ?? this.id,
        customerId: customerId,
        neededAt: neededAt,
        fulfillment: fulfillment,
        deliveryAddress: deliveryAddress,
        deliveryFee: deliveryFee,
        pigSource: pigSource,
        pigWeightKg: pigWeightKg,
        lechonQty: lechonQty,
        lechonPrice: lechonPrice,
        organStyle: organStyle,
        packagePrice: packagePrice,
        notes: notes,
        status: status ?? this.status,
        totalAmount: totalAmount,
        createdAt: createdAt,
        completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
        desserts: desserts ?? this.desserts,
        customerName: customerName,
        customerPhone: customerPhone,
        customerAddress: customerAddress,
        amountPaid: amountPaid,
        pigReceivedCount: pigReceivedCount,
      );
}
