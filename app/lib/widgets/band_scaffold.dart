import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// A screen with a colored header band (the app bar) and the page on a
/// sheet with rounded top corners below it.
class BandScaffold extends StatelessWidget {
  const BandScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
    this.endDrawer,
    this.bottomNavigationBar,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? endDrawer;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sheet = theme.scaffoldBackgroundColor;
    final bottom = bottomNavigationBar;
    return Scaffold(
      backgroundColor: AppTheme.band(theme.brightness),
      appBar: appBar,
      endDrawer: endDrawer,
      floatingActionButton: floatingActionButton,
      // The band color must not show behind the bottom bar.
      // (Material, not a plain color, so taps still show their ripple.)
      bottomNavigationBar: bottom == null
          ? null
          : Material(color: sheet, child: bottom),
      body: Material(
        color: sheet,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusSheet),
          ),
        ),
        child: Padding(padding: const EdgeInsets.only(top: 8), child: body),
      ),
    );
  }
}
