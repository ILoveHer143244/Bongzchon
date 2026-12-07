// Renders the Bongzchon logo (lib/widgets/lechon_logo.dart) into the Android
// launcher icons and assets/images/logo.png.
//
// Run after changing the logo:   flutter test tool/render_icons_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bongzchon/widgets/lechon_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';

/// Launcher icon (legacy), adaptive-icon layer and launch-screen logo sizes
/// in pixels, per density.
const _densities = {
  'mdpi': (48, 108, 128),
  'hdpi': (72, 162, 192),
  'xhdpi': (96, 216, 256),
  'xxhdpi': (144, 324, 384),
  'xxxhdpi': (192, 432, 512),
};

Future<void> _render(
  String path,
  int size, {
  required bool badge,
  double scale = 1,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final s = size * scale;
  canvas.translate((size - s) / 2, (size - s) / 2);
  LechonLogoPainter(withBackground: badge).paint(canvas, Size(s, s));
  final image = await recorder.endRecording().toImage(size, size);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  testWidgets('render app icons', (tester) async {
    await tester.runAsync(() async {
      for (final MapEntry(key: d, value: (legacy, layer, launch))
          in _densities.entries) {
        // Older Android: the round badge.
        await _render('$_res/mipmap-$d/ic_launcher.png', legacy, badge: true);
        // Android 8+: the head alone, inside the adaptive icon's safe zone.
        await _render('$_res/mipmap-$d/ic_launcher_foreground.png', layer,
            badge: false, scale: 0.58);
        // Shown while the app starts.
        await _render('$_res/drawable-$d/launch_logo.png', launch, badge: true);
      }
      await _render('assets/images/logo.png', 1024, badge: true);
    });
  });
}
