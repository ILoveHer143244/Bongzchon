import 'package:bongzchon/models/cooking_timer.dart';
import 'package:bongzchon/models/enums.dart';
import 'package:bongzchon/models/payment.dart';
import 'package:bongzchon/models/pig_delivery.dart';
import 'package:bongzchon/services/customer_service.dart';
import 'package:bongzchon/services/order_service.dart';
import 'package:bongzchon/services/payment_service.dart';
import 'package:bongzchon/services/pig_service.dart';
import 'package:bongzchon/services/report_service.dart';
import 'package:bongzchon/services/timer_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUp(useFreshTestDatabase);

  test('customers are saved and listed by name with order counts', () async {
    final b = await addCustomer('Bea');
    await addCustomer('ana');
    await addOrder(b);

    final list = await CustomerService().getAll();
    expect(list.map((c) => c.name), ['ana', 'Bea']);
    expect(list.firstWhere((c) => c.name == 'Bea').orderCount, 1);
  });

  test('order is saved with desserts, customer info and down payment',
      () async {
    final c = await addCustomer('Juan Dela Cruz');
    final id = await addOrder(c, downPayment: 2000);

    final o = (await OrderService().getById(id))!;
    expect(o.customerName, 'Juan Dela Cruz');
    expect(o.customerPhone, '09171234567');
    expect(o.desserts, hasLength(1));
    expect(o.desserts.first.dessert, Dessert.puto);
    expect(o.totalAmount, 8000 + 1500 + 700 + 300);
    expect(o.amountPaid, 2000);
    expect(o.balance, 8500);
    expect(o.organStyle, OrganStyle.bopis);
    expect(o.status, OrderStatus.pending);
  });

  test('editing an order replaces its dessert lines', () async {
    final c = await addCustomer('Maria');
    final id = await addOrder(c);
    final service = OrderService();
    final o = (await service.getById(id))!;
    await service.save(o.copyWith(desserts: const []));
    expect((await service.getById(id))!.desserts, isEmpty);
  });

  test('done orders move from active to history', () async {
    final c = await addCustomer('Pedro');
    final id = await addOrder(c);
    final service = OrderService();

    expect(await service.getActive(), hasLength(1));
    await service.updateStatus(id, OrderStatus.done);

    expect(await service.getActive(), isEmpty);
    final history = await service.getHistory();
    expect(history, hasLength(1));
    expect(history.first.completedAt, isNotNull);

    // Search in history.
    expect(await service.getHistory(search: 'ped'), hasLength(1));
    expect(await service.getHistory(search: 'nobody'), isEmpty);

    // Restoring clears completedAt.
    await service.updateStatus(id, OrderStatus.pending);
    expect((await service.getById(id))!.completedAt, isNull);
  });

  test('active orders are sorted by the time needed', () async {
    final c = await addCustomer('Sorter');
    final now = DateTime.now();
    await addOrder(c, neededAt: now.add(const Duration(days: 2)));
    await addOrder(c, neededAt: now.add(const Duration(hours: 1)));
    final active = await OrderService().getActive();
    expect(active.first.neededAt.isBefore(active.last.neededAt), isTrue);
  });

  test('payments add up and can be removed', () async {
    final c = await addCustomer('Payer');
    final id = await addOrder(c, downPayment: 1000);
    final payments = PaymentService();
    await payments.add(
        Payment(orderId: id, amount: 500, paidAt: DateTime.now(), note: 'GCash'));

    var o = (await OrderService().getById(id))!;
    expect(o.amountPaid, 1500);

    final list = await payments.getForOrder(id);
    expect(list, hasLength(2));
    await payments.delete(list.last.id!);
    o = (await OrderService().getById(id))!;
    expect(o.amountPaid, 1000);
  });

  test('recording a pig drop-off clears "waiting for pig"', () async {
    final c = await addCustomer('Own Pig');
    final id = await addOrder(c, pigSource: PigSource.own);
    expect((await OrderService().getById(id))!.isWaitingForPig, isTrue);

    await PigService().save(PigDelivery(
      customerId: c.id!,
      orderId: id,
      deliveredBy: 'Kuya Ben',
      deliveredAt: DateTime.now(),
      weightKg: 42,
      createdAt: DateTime.now(),
    ));

    final o = (await OrderService().getById(id))!;
    expect(o.isWaitingForPig, isFalse);
    final pigs = await PigService().getForOrder(id);
    expect(pigs.single.deliveredBy, 'Kuya Ben');
    expect(pigs.single.customerName, 'Own Pig');
  });

  test('customer with orders cannot be deleted; without orders can', () async {
    final service = CustomerService();
    final withOrder = await addCustomer('Busy');
    await addOrder(withOrder);
    expect(await service.countLinkedRecords(withOrder.id!), 1);

    final free = await addCustomer('Free');
    expect(await service.countLinkedRecords(free.id!), 0);
    await service.delete(free.id!);
    expect((await service.getAll()).map((c) => c.name), ['Busy']);
  });

  test('deleting an order also deletes its desserts and payments', () async {
    final c = await addCustomer('Gone');
    final id = await addOrder(c, downPayment: 100);
    await OrderService().delete(id);
    expect(await OrderService().getById(id), isNull);
    expect(await PaymentService().getForOrder(id), isEmpty);
  });

  test('timers are saved and joined with customer name', () async {
    final c = await addCustomer('Timer Customer');
    final now = DateTime.now();
    final service = TimerService();
    final id = await service.insert(CookingTimer(
      customerId: c.id!,
      label: 'Lechon 1',
      durationMinutes: 240,
      status: TimerStatus.running,
      startedAt: now,
      endsAt: now.add(const Duration(hours: 4)),
      createdAt: now,
    ));
    final t = (await service.getById(id))!;
    expect(t.customerName, 'Timer Customer');
    expect(t.status, TimerStatus.running);

    await service.update(t.copyWith(
        status: TimerStatus.finished, finishedAt: now, clearEndsAt: true));
    await service.deleteFinished();
    expect(await service.getAll(), isEmpty);
  });

  test('report totals count done orders in the period', () async {
    final c = await addCustomer('Report');
    final a = await addOrder(c, downPayment: 1000);
    await addOrder(c, fulfillment: Fulfillment.pickup, package: 0);
    final cancelled = await addOrder(c);
    final orders = OrderService();
    await orders.updateStatus(a, OrderStatus.done);
    await orders.updateStatus(cancelled, OrderStatus.cancelled);

    final now = DateTime.now();
    final s = await ReportService().summary(
      from: DateTime(now.year, now.month, now.day),
      to: DateTime(now.year, now.month, now.day + 1),
    );
    expect(s.ordersDone, 1);
    expect(s.ordersCancelled, 1);
    expect(s.sales, 10500);
    expect(s.paymentsReceived, 1000);
    expect(s.deliveries, 1);
    expect(s.packages, {1500: 1});
    expect(s.desserts[Dessert.puto], 2);
    expect(s.organs[OrganStyle.bopis], 1);
    // Unpaid: done order (9,500) + active pick-up order (8,700).
    expect(s.unpaidOrders, 2);
    expect(s.unpaidTotal, 9500 + 8700);
  });
}
