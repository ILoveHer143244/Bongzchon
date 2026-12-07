import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/data_reload.dart';
import '../../providers/settings_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/lechon_logo.dart';
import '../home/main_shell.dart';

/// Shows the logo while the database and notifications get ready.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Object? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _error = null);
    final started = DateTime.now();
    try {
      final settings = context.read<SettingsProvider>();
      final notifications = NotificationService.instance;
      await notifications.init();
      if (!mounted) return;
      await reloadAllData(context);

      // Ask once for notification permission (Android 13+).
      if (!settings.askedNotificationPermission) {
        await notifications.requestPermission();
        await settings.markAskedNotificationPermission();
      }

      // Keep the logo up for a moment so it doesn't just flash.
      final shown = DateTime.now().difference(started);
      const minimum = Duration(milliseconds: 900);
      if (shown < minimum) await Future<void>.delayed(minimum - shown);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, _, _) => const MainShell(),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LechonLogo(size: 160),
              const SizedBox(height: 20),
              Text('Bongzchon',
                  style: theme.textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.w900)),
              Text('Lechon orders', style: theme.textTheme.titleMedium),
              const SizedBox(height: 32),
              if (_error == null)
                const CircularProgressIndicator()
              else ...[
                Text('Something went wrong while opening the app.\n$_error',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 12),
                FilledButton(onPressed: _start, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
