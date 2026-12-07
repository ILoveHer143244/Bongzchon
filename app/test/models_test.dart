import 'package:bongzchon/models/cooking_timer.dart';
import 'package:bongzchon/models/enums.dart';
import 'package:bongzchon/models/order.dart';
import 'package:bongzchon/models/order_dessert.dart';
import 'package:bongzchon/utils/formatters.dart';
import 'package:bongzchon/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Order total', () {
    test('adds lechon, package, desserts and delivery fee', () {
      final total = Order.computeTotal(
        lechonQty: 2,
        lechonPrice: 7500,
        packagePrice: 2500,
        desserts: const [
          OrderDessert(dessert: Dessert.puto, quantity: 2, unitPrice: 350),
          OrderDessert(dessert: Dessert.maja, quantity: 1, unitPrice: 400),
        ],
        fulfillment: Fulfillment.delivery,
        deliveryFee: 300,
      );
      expect(total, 15000 + 2500 + 700 + 400 + 300);
    });

    test('ignores delivery fee for pick-up', () {
      final total = Order.computeTotal(
        lechonQty: 1,
        lechonPrice: 8000,
        packagePrice: 0,
        desserts: const [],
        fulfillment: Fulfillment.pickup,
        deliveryFee: 300,
      );
      expect(total, 8000);
    });

    test('balance and waiting-for-pig flags', () {
      final o = Order(
        customerId: 1,
        neededAt: DateTime.now().add(const Duration(days: 1)),
        fulfillment: Fulfillment.pickup,
        pigSource: PigSource.own,
        totalAmount: 5000,
        amountPaid: 2000,
        createdAt: DateTime.now(),
      );
      expect(o.balance, 3000);
      expect(o.isFullyPaid, isFalse);
      expect(o.isWaitingForPig, isTrue);
      expect(o.isOverdue, isFalse);
    });

    test('status flow goes pending → cooking → ready → done', () {
      expect(OrderStatus.pending.next, OrderStatus.cooking);
      expect(OrderStatus.cooking.next, OrderStatus.ready);
      expect(OrderStatus.ready.next, OrderStatus.done);
      expect(OrderStatus.done.next, isNull);
      expect(OrderStatus.done.isActive, isFalse);
    });
  });

  group('Cooking timer', () {
    final now = DateTime(2026, 12, 8, 10);

    test('running timer counts down from its end time', () {
      final t = CookingTimer(
        customerId: 1,
        durationMinutes: 240,
        status: TimerStatus.running,
        startedAt: now,
        endsAt: now.add(const Duration(hours: 4)),
        createdAt: now,
      );
      final later = now.add(const Duration(hours: 1));
      expect(t.remaining(later), const Duration(hours: 3));
      expect(t.progress(later), closeTo(0.25, 0.001));
      expect(t.remaining(now.add(const Duration(hours: 5))), Duration.zero);
    });

    test('paused timer keeps its remaining seconds', () {
      final t = CookingTimer(
        customerId: 1,
        durationMinutes: 60,
        status: TimerStatus.paused,
        remainingSeconds: 1800,
        createdAt: now,
      );
      expect(t.remaining(now), const Duration(minutes: 30));
      expect(t.progress(now), closeTo(0.5, 0.001));
    });
  });

  group('Formatting', () {
    test('money', () {
      expect(Fmt.money(1500), '₱1,500');
      expect(Fmt.money(1500.5), '₱1,500.50');
      expect(Fmt.money(0), '₱0');
    });

    test('countdown and durations', () {
      expect(Fmt.countdown(const Duration(hours: 3, minutes: 5, seconds: 9)),
          '03:05:09');
      expect(Fmt.durationShort(210), '3h 30m');
      expect(Fmt.durationShort(45), '45m');
      expect(Fmt.durationShort(120), '2h');
      expect(Fmt.reminderLabel(60), 'in 1 hour');
      expect(Fmt.reminderLabel(120), 'in 2 hours');
      expect(Fmt.reminderLabel(30), 'in 30 minutes');
      expect(Fmt.reminderLabel(1440), 'in 1 day');
    });

    test('input values drop trailing zeros', () {
      expect(Fmt.input(1500.0), '1500');
      expect(Fmt.input(12.5), '12.5');
      expect(Fmt.input(0), '');
    });
  });

  group('Validators', () {
    test('phone', () {
      expect(Validators.phone(''), isNull);
      expect(Validators.phone('0917 123 4567'), isNull);
      expect(Validators.phone('+63 917-123-4567'), isNull);
      expect(Validators.phone('123'), isNotNull);
      expect(Validators.phone('abc'), isNotNull);
    });

    test('money', () {
      expect(Validators.money(''), isNull);
      expect(Validators.money('', required: true), isNotNull);
      expect(Validators.money('1,500'), isNull);
      expect(Validators.parseMoney('1,500.50'), 1500.5);
      expect(Validators.money('-1'), isNotNull);
      expect(Validators.money('abc'), isNotNull);
    });
  });
}
