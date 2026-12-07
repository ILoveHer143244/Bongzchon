import 'package:bongzchon/database/database_helper.dart';
import 'package:bongzchon/models/customer.dart';
import 'package:bongzchon/models/enums.dart';
import 'package:bongzchon/models/order.dart';
import 'package:bongzchon/models/order_dessert.dart';
import 'package:bongzchon/services/customer_service.dart';
import 'package:bongzchon/services/order_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Points the app's database at a fresh in-memory SQLite database.
Future<void> useFreshTestDatabase() async {
  sqfliteFfiInit();
  final helper = DatabaseHelper.instance;
  await helper.close();
  // No isolate, so it also works inside widget tests' fake async zone.
  helper.factoryOverride = databaseFactoryFfiNoIsolate;
  helper.pathOverride = inMemoryDatabasePath;
}

Future<Customer> addCustomer(String name,
        {String phone = '09171234567', String address = 'Brgy. Uno'}) =>
    CustomerService().insert(Customer(
      name: name,
      phone: phone,
      address: address,
      createdAt: DateTime.now(),
    ));

Future<int> addOrder(
  Customer c, {
  DateTime? neededAt,
  double price = 8000,
  int package = 1500,
  PigSource pigSource = PigSource.ours,
  Fulfillment fulfillment = Fulfillment.delivery,
  double deliveryFee = 300,
  double downPayment = 0,
  List<OrderDessert> desserts = const [
    OrderDessert(dessert: Dessert.puto, quantity: 2, unitPrice: 350),
  ],
}) {
  final total = Order.computeTotal(
    lechonQty: 1,
    lechonPrice: price,
    packagePrice: package,
    desserts: desserts,
    fulfillment: fulfillment,
    deliveryFee: deliveryFee,
  );
  return OrderService().save(
    Order(
      customerId: c.id!,
      neededAt: neededAt ?? DateTime.now().add(const Duration(hours: 5)),
      fulfillment: fulfillment,
      deliveryFee: deliveryFee,
      pigSource: pigSource,
      lechonPrice: price,
      organStyle: OrganStyle.bopis,
      packagePrice: package,
      totalAmount: total,
      createdAt: DateTime.now(),
      desserts: desserts,
    ),
    downPayment: downPayment,
  );
}
