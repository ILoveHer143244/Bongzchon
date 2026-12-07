import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The Bongzchon logo: a happy cartoon lechon head.
class LechonLogo extends StatelessWidget {
  const LechonLogo({super.key, this.size = 96, this.withBackground = true});

  final double size;

  /// Draws the round orange badge behind the head.
  final bool withBackground;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: LechonLogoPainter(withBackground: withBackground),
        ),
      );
}

/// Paints the logo into any square area. Also used to render the app icon.
class LechonLogoPainter extends CustomPainter {
  const LechonLogoPainter({this.withBackground = true});

  final bool withBackground;

  static const _outline = Color(0xFF5A260B);
  static const _earOuter = Color(0xFF9C4317);
  static const _earInner = Color(0xFFCF6E2C);
  static const _skinLight = Color(0xFFF4A85A);
  static const _skinMid = Color(0xFFD5691F);
  static const _skinDark = Color(0xFFA84A14);
  static const _snout = Color(0xFFE99052);
  static const _cheek = Color(0xFFFF6B5B);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);

    Offset o(double x, double y) => Offset(x * s, y * s);
    Rect r(double l, double t, double rt, double b) =>
        Rect.fromLTRB(l * s, t * s, rt * s, b * s);

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.022 * s
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = _outline;

    // Badge background.
    if (withBackground) {
      final bg = Rect.fromCircle(center: o(0.5, 0.5), radius: 0.5 * s);
      canvas.drawCircle(
        o(0.5, 0.5),
        0.5 * s,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFFF1DC), Color(0xFFFFC478)],
            stops: [0.3, 1],
          ).createShader(bg),
      );
      canvas.drawCircle(
        o(0.5, 0.5),
        0.485 * s,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.03 * s
          ..color = const Color(0xFFE0711F),
      );
    }

    // Ears (behind the head).
    Path ear(bool left) {
      double x(double v) => left ? v : 1 - v;
      return Path()
        ..moveTo(x(0.23) * s, 0.47 * s)
        ..quadraticBezierTo(x(0.10) * s, 0.25 * s, x(0.15) * s, 0.13 * s)
        ..quadraticBezierTo(x(0.31) * s, 0.15 * s, x(0.45) * s, 0.30 * s)
        ..close();
    }

    Path innerEar(bool left) {
      double x(double v) => left ? v : 1 - v;
      return Path()
        ..moveTo(x(0.25) * s, 0.40 * s)
        ..quadraticBezierTo(x(0.17) * s, 0.27 * s, x(0.19) * s, 0.19 * s)
        ..quadraticBezierTo(x(0.30) * s, 0.21 * s, x(0.38) * s, 0.30 * s)
        ..close();
    }

    for (final left in [true, false]) {
      canvas.drawPath(ear(left), Paint()..color = _earOuter);
      canvas.drawPath(innerEar(left), Paint()..color = _earInner);
      canvas.drawPath(ear(left), outline);
    }

    // Head: glossy roasted skin.
    final head = r(0.17, 0.27, 0.83, 0.85);
    canvas.drawOval(
      head,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.45),
          radius: 0.95,
          colors: [_skinLight, _skinMid, _skinDark],
          stops: [0, 0.55, 1],
        ).createShader(head),
    );
    canvas.drawOval(head, outline);

    // Crispy shine.
    final shine = Paint()..color = Colors.white.withValues(alpha: 0.55);
    canvas.save();
    canvas.translate(0.35 * s, 0.37 * s);
    canvas.rotate(-25 * math.pi / 180);
    canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 0.13 * s, height: 0.05 * s),
        shine);
    canvas.restore();
    canvas.drawCircle(o(0.45, 0.33), 0.016 * s, shine);

    // Happy closed eyes.
    final eyes = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.028 * s
      ..strokeCap = StrokeCap.round
      ..color = _outline;
    for (final cx in [0.37, 0.63]) {
      canvas.drawPath(
        Path()
          ..moveTo((cx - 0.055) * s, 0.53 * s)
          ..quadraticBezierTo(cx * s, 0.455 * s, (cx + 0.055) * s, 0.53 * s),
        eyes,
      );
    }

    // Rosy cheeks.
    final cheek = Paint()..color = _cheek.withValues(alpha: 0.5);
    canvas.drawOval(
        Rect.fromCenter(center: o(0.27, 0.62), width: 0.11 * s, height: 0.065 * s),
        cheek);
    canvas.drawOval(
        Rect.fromCenter(center: o(0.73, 0.62), width: 0.11 * s, height: 0.065 * s),
        cheek);

    // Snout.
    final snout = r(0.355, 0.565, 0.645, 0.745);
    canvas.drawOval(snout, Paint()..color = _snout);
    canvas.drawOval(snout, outline);
    final nostril = Paint()..color = _outline;
    canvas.drawOval(
        Rect.fromCenter(center: o(0.448, 0.655), width: 0.045 * s, height: 0.075 * s),
        nostril);
    canvas.drawOval(
        Rect.fromCenter(center: o(0.552, 0.655), width: 0.045 * s, height: 0.075 * s),
        nostril);

    // Smile.
    canvas.drawPath(
      Path()
        ..moveTo(0.42 * s, 0.785 * s)
        ..quadraticBezierTo(0.5 * s, 0.84 * s, 0.58 * s, 0.785 * s),
      eyes,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(LechonLogoPainter old) =>
      old.withBackground != withBackground;
}

/// Logo plus the "Bongzchon" name.
class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.logoSize = 32});
  final double logoSize;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LechonLogo(size: logoSize),
          const SizedBox(width: 10),
          const Flexible(
            child: Text(
              'Bongzchon',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      );
}
