import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/customer_provider.dart';
import 'providers/order_provider.dart';
import 'providers/pig_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/timer_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load settings first so the right theme and font size show immediately.
  final settings = SettingsProvider();
  await settings.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => CustomerProvider()),
        ChangeNotifierProvider(
            create: (context) => OrderProvider(context.read<SettingsProvider>())),
        ChangeNotifierProvider(
            create: (context) => PigProvider(context.read<OrderProvider>())),
        ChangeNotifierProvider(create: (_) => TimerProvider()),
      ],
      child: const BongzchonApp(),
    ),
  );
}
