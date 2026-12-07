import 'package:bongzchon/app.dart';
import 'package:bongzchon/models/cooking_timer.dart';
import 'package:bongzchon/models/enums.dart';
import 'package:bongzchon/models/pig_delivery.dart';
import 'package:bongzchon/providers/customer_provider.dart';
import 'package:bongzchon/providers/order_provider.dart';
import 'package:bongzchon/providers/pig_provider.dart';
import 'package:bongzchon/providers/settings_provider.dart';
import 'package:bongzchon/providers/timer_provider.dart';
import 'package:bongzchon/screens/history/history_screen.dart';
import 'package:bongzchon/screens/home/main_shell.dart';
import 'package:bongzchon/screens/orders/order_form_screen.dart';
import 'package:bongzchon/screens/pigs/pig_delivery_list_screen.dart';
import 'package:bongzchon/screens/reports/reports_screen.dart';
import 'package:bongzchon/screens/settings/settings_screen.dart';
import 'package:bongzchon/services/order_service.dart';
import 'package:bongzchon/services/pig_service.dart';
import 'package:bongzchon/services/timer_service.dart';
import 'package:bongzchon/widgets/customer_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers.dart';

/// Builds the app with all providers loaded from the test database.
Future<Widget> buildApp({double textScale = 1.0, Widget? home}) async {
  final settings = SettingsProvider()..textScale = textScale;
  final customers = CustomerProvider();
  final orders = OrderProvider(settings);
  final pigs = PigProvider(orders);
  final timers = TimerProvider();
  await Future.wait(
      [customers.load(), orders.load(), pigs.load(), timers.load()]);
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: customers),
      ChangeNotifierProvider.value(value: orders),
      ChangeNotifierProvider.value(value: pigs),
      ChangeNotifierProvider.value(value: timers),
    ],
    child: BongzchonApp(home: home ?? const MainShell()),
  );
}

/// Pumps a few frames (pumpAndSettle never ends while spinners animate).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// A typical phone screen: 360 × 800.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Removes the app so periodic countdown timers are disposed.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Future<void> seedData() async {
  final juan = await addCustomer('Juan Dela Cruz',
      address: 'Purok 3, Barangay San Isidro, near the chapel');
  final maria = await addCustomer('Maria Clara Santos-Villanueva');
  final now = DateTime.now();
  await addOrder(juan, downPayment: 2000);
  final own = await addOrder(maria,
      pigSource: PigSource.own,
      fulfillment: Fulfillment.pickup,
      neededAt: now.add(const Duration(days: 1)));
  await addOrder(juan, neededAt: now.subtract(const Duration(hours: 2)));
  await PigService().save(PigDelivery(
    customerId: maria.id!,
    orderId: own,
    deliveredBy: 'Kuya Ben',
    deliveredAt: now,
    weightKg: 40,
    createdAt: now,
  ));
  await TimerService().insert(CookingTimer(
    customerId: juan.id!,
    label: 'Lechon 1',
    durationMinutes: 240,
    scheduledStart: now.add(const Duration(hours: 1)),
    status: TimerStatus.scheduled,
    createdAt: now,
  ));
  final done = await addOrder(maria);
  await OrderService().updateStatus(done, OrderStatus.done);
}

void main() {
  setUp(useFreshTestDatabase);

  testWidgets('home screen shows logo, quick actions and empty day',
      (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(await buildApp());
    await settle(tester);

    expect(find.text('Bongzchon'), findsOneWidget);
    expect(find.text('New order'), findsOneWidget);
    expect(find.text('New timer'), findsOneWidget);
    expect(find.text('Pig received'), findsOneWidget);
    expect(find.text('No more orders for today'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('create a customer and an order, then mark it done',
      (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(await buildApp());
    await settle(tester);

    // Open the order form.
    await tester.tap(find.text('New order'));
    await settle(tester);
    expect(find.byType(OrderFormScreen), findsOneWidget);

    // Saving empty shows errors.
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Choose a customer'), findsOneWidget);
    expect(find.text('Choose the date and time needed'), findsOneWidget);

    // Add a new customer from the picker.
    await tester.tap(find.byType(CustomerPickerField));
    await settle(tester);
    await tester.tap(find.text('Add new customer'));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'), 'Pedro Penduko');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone number'), '0917 555 1234');
    await tester.tap(find.text('Save customer'));
    await settle(tester);
    expect(find.text('Pedro Penduko'), findsOneWidget);

    // Date and time.
    await tester.tap(find.text('Pick date'));
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tester.tap(find.text('OK')); // time picker opens next
    await settle(tester);

    // Price, organs, package and a dessert.
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Price (each)'), '8000');
    final formList = find
        .descendant(
            of: find.byType(OrderFormScreen),
            matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.text('Bopis'), 200,
        scrollable: formList);
    await tester.tap(find.text('Bopis'));
    await tester.scrollUntilVisible(find.text('₱2,500'), 200,
        scrollable: formList);
    await tester.tap(find.text('₱2,500'));
    await settle(tester);
    expect(find.text('₱10,500'), findsOneWidget); // live total

    await tester.tap(find.text('Save'));
    await settle(tester);
    if (find.text('Save anyway').evaluate().isNotEmpty) {
      await tester.tap(find.text('Save anyway'));
      await settle(tester);
    }

    // Order page.
    expect(find.text('Order #1'), findsOneWidget);
    expect(find.text('Pedro Penduko'), findsOneWidget);
    final saved = (await OrderService().getById(1))!;
    expect(saved.organStyle, OrganStyle.bopis);
    expect(saved.packagePrice, 2500);
    expect(saved.totalAmount, 10500);

    // DONE moves it to history.
    await tester.ensureVisible(find.text('DONE'));
    await tester.tap(find.text('DONE'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Done'));
    await settle(tester);
    expect(await OrderService().getActive(), isEmpty);
    expect(await OrderService().getHistory(), hasLength(1));
    await unmount(tester);
  });

  group('biggest font size fits on a phone screen', () {
    Future<void> openWithBigText(WidgetTester tester, {Widget? home}) async {
      usePhoneScreen(tester);
      await seedData();
      await tester.pumpWidget(await buildApp(textScale: 1.6, home: home));
      await settle(tester);
    }

    testWidgets('all tabs', (tester) async {
      await openWithBigText(tester);
      for (final tab in ['Orders', 'Timers', 'Customers', 'Home']) {
        await tester.tap(find.text(tab).last);
        await settle(tester);
      }
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('order page', (tester) async {
      await openWithBigText(tester);
      await tester.tap(find.text('Orders').last);
      await settle(tester);
      await tester.tap(find.text('Juan Dela Cruz').first);
      await settle(tester);
      expect(find.textContaining('Order #'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    testWidgets('order form', (tester) async {
      await openWithBigText(tester, home: const OrderFormScreen());
      await tester.drag(find.byType(ListView).first, const Offset(0, -6000));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    for (final (name, screen) in [
      ('settings', const SettingsScreen()),
      ('reports', const ReportsScreen()),
      ('history', const HistoryScreen()),
      ('pig drop-offs', const PigDeliveryListScreen()),
    ]) {
      testWidgets(name, (tester) async {
        await openWithBigText(tester, home: screen);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
        await settle(tester);
        expect(tester.takeException(), isNull);
        await unmount(tester);
      });
    }
  });
}
