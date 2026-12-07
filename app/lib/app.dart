import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_constants.dart';
import 'config/app_theme.dart';
import 'providers/settings_provider.dart';
import 'screens/splash/splash_screen.dart';

class BongzchonApp extends StatelessWidget {
  const BongzchonApp({super.key, this.home = const SplashScreen()});

  /// First screen (tests can replace it).
  final Widget home;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      // Font resizer: scales every text in the app.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(settings.textScale)),
        child: child!,
      ),
      home: home,
    );
  }
}
