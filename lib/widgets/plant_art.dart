import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/mood.dart';
import '../models/plant.dart';

/// Draws a potted plant with a face that reflects its [mood].
/// All artwork is generated in code (no image assets).
class PlantPainter extends CustomPainter {
  PlantPainter({
    required this.style,
    required this.potColor,
    required this.mood,
    this.sway = 0,
    this.showDrop = true,
    this.stage = PlantStage.grown,
    this.accessory = Accessory.none,
  });

  final PlantStyle style;
  final Color potColor;
  final Mood mood;
  final PlantStage stage;
  final Accessory accessory;

  /// -1..1, gentle idle rotation of the foliage.
  final double sway;
  final bool showDrop;

  late double u;

  Color get _leaf {
    final wilt = mood == Mood.wilting ? 0.75 : (mood == Mood.thirsty ? 0.35 : 0.0);
    return Color.lerp(const Color(0xFF3FA34D), const Color(0xFFB9A64A), wilt)!;
  }

  Color get _leafDark => Color.lerp(_leaf, Colors.black, 0.22)!;
  Color get _leafLight => Color.lerp(_leaf, Colors.white, 0.25)!;

  Offset p(double x, double y) => Offset(x * u, y * u);

  @override
  void paint(Canvas canvas, Size size) {
    u = math.min(size.width, size.height) / 100;
    // Centre a square drawing area.
    canvas.save();
    canvas.translate((size.width - 100 * u) / 2, (size.height - 100 * u) / 2);

    // Ground shadow
    canvas.drawOval(Rect.fromCenter(center: p(50, 95.5), width: 52 * u, height: 6 * u),
        Paint()..color = Colors.black.withValues(alpha: 0.10));

    final droop = mood.droop;
    final base = p(50, 59);

    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(sway * 0.04);
    canvas.scale(stage.scale);
    canvas.translate(-base.dx, -base.dy);
    switch (style) {
      case PlantStyle.leafy:
        _leafy(canvas, droop);
      case PlantStyle.snake:
        _snake(canvas, droop);
      case PlantStyle.cactus:
        _cactus(canvas, droop);
      case PlantStyle.succulent:
        _succulent(canvas, droop);
      case PlantStyle.flower:
        _flower(canvas, droop);
      case PlantStyle.trailing:
        _leafy(canvas, droop, small: true);
    }
    if (stage == PlantStage.blooming) _blossoms(canvas, droop);
    canvas.restore();

    _pot(canvas);
    if (style == PlantStyle.trailing) _vines(canvas, droop);
    _face(canvas);
    _accessory(canvas);
    if (showDrop && mood.needsWater) _waterDrop(canvas);

    canvas.restore();
  }

  // ---------------------------------------------------------------- pot
  void _pot(Canvas canvas) {
    final body = Path()
      ..moveTo(25 * u, 63 * u)
      ..lineTo(75 * u, 63 * u)
      ..lineTo(70 * u, 90 * u)
      ..quadraticBezierTo(69.5 * u, 94 * u, 65 * u, 94 * u)
      ..lineTo(35 * u, 94 * u)
      ..quadraticBezierTo(30.5 * u, 94 * u, 30 * u, 90 * u)
      ..close();
    final shade = Color.lerp(potColor, Colors.black, 0.12)!;
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(colors: [potColor, shade], begin: Alignment.centerLeft, end: Alignment.centerRight)
            .createShader(Rect.fromLTWH(25 * u, 63 * u, 50 * u, 31 * u)),
    );
    // Rim
    final rim = RRect.fromRectAndRadius(Rect.fromLTRB(21 * u, 56 * u, 79 * u, 65 * u), Radius.circular(3 * u));
    canvas.drawRRect(rim, Paint()..color = Color.lerp(potColor, Colors.white, 0.10)!);
    canvas.drawRRect(
      rim,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6 * u,
    );
    // Soil peeking over the rim
    canvas.drawOval(Rect.fromLTRB(25 * u, 54.5 * u, 75 * u, 59 * u), Paint()..color = const Color(0xFF6B4A35));
  }

  bool get _darkPot => potColor.computeLuminance() < 0.32;
  Color get _ink => _darkPot ? const Color(0xFFF7F3EE) : const Color(0xFF3A2E2A);

  // --------------------------------------------------------------- face
  void _face(Canvas canvas) {
    final ink = Paint()
      ..color = _ink
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * u;
    final fill = Paint()..color = _ink;
    const ey = 74.5, lx = 41.0, rx = 59.0;

    // Cheeks
    if (mood == Mood.happy || mood == Mood.content) {
      final blush = Paint()..color = const Color(0xFFFF8A80).withValues(alpha: mood == Mood.happy ? 0.55 : 0.35);
      canvas.drawOval(Rect.fromCenter(center: p(35.5, 80), width: 7 * u, height: 4 * u), blush);
      canvas.drawOval(Rect.fromCenter(center: p(64.5, 80), width: 7 * u, height: 4 * u), blush);
    }

    switch (mood) {
      case Mood.happy:
        for (final x in [lx, rx]) {
          canvas.drawArc(Rect.fromCenter(center: p(x, ey + 1), width: 7 * u, height: 6 * u), math.pi, math.pi, false, ink);
        }
        final smile = Path()
          ..moveTo(43 * u, 81 * u)
          ..quadraticBezierTo(50 * u, 88.5 * u, 57 * u, 81 * u);
        canvas.drawPath(smile, ink);
      case Mood.content:
        _dotEyes(canvas, fill, ey, lx, rx);
        final smile = Path()
          ..moveTo(45 * u, 82 * u)
          ..quadraticBezierTo(50 * u, 86 * u, 55 * u, 82 * u);
        canvas.drawPath(smile, ink);
      case Mood.thirstySoon:
        _dotEyes(canvas, fill, ey, lx, rx);
        canvas.drawLine(p(46, 83.5), p(54, 83), ink);
      case Mood.thirsty:
        _dotEyes(canvas, fill, ey + 0.5, lx, rx);
        // Worried brows
        canvas.drawLine(p(37.5, 71), p(43.5, 68.8), ink..strokeWidth = 1.8 * u);
        canvas.drawLine(p(62.5, 71), p(56.5, 68.8), ink);
        ink.strokeWidth = 2.2 * u;
        final frown = Path()
          ..moveTo(45.5 * u, 85 * u)
          ..quadraticBezierTo(50 * u, 81.5 * u, 54.5 * u, 85 * u);
        canvas.drawPath(frown, ink);
      case Mood.wilting:
        // Tired, half-closed eyes
        for (final x in [lx, rx]) {
          canvas.drawArc(Rect.fromCenter(center: p(x, ey - 0.5), width: 6.5 * u, height: 5 * u), 0, math.pi, false, ink);
        }
        final frown = Path()
          ..moveTo(43.5 * u, 87 * u)
          ..quadraticBezierTo(50 * u, 80.5 * u, 56.5 * u, 87 * u);
        canvas.drawPath(frown, ink);
        // Tear
        final tear = Path()
          ..moveTo(62 * u, 78 * u)
          ..quadraticBezierTo(64.5 * u, 82 * u, 62 * u, 83.5 * u)
          ..quadraticBezierTo(59.5 * u, 82 * u, 62 * u, 78 * u);
        canvas.drawPath(tear, Paint()..color = const Color(0xFF64B5F6));
    }
  }

  void _dotEyes(Canvas canvas, Paint fill, double ey, double lx, double rx) {
    for (final x in [lx, rx]) {
      canvas.drawCircle(p(x, ey), 2.6 * u, fill);
      canvas.drawCircle(p(x + 0.9, ey - 0.9), 0.8 * u, Paint()..color = (_darkPot ? Colors.black : Colors.white).withValues(alpha: 0.85));
    }
  }

  void _waterDrop(Canvas canvas) {
    final c = p(82, 22);
    final r = 6.0 * u;
    canvas.drawCircle(c, r * 1.55, Paint()..color = Colors.white.withValues(alpha: 0.92));
    canvas.drawCircle(
      c,
      r * 1.55,
      Paint()
        ..color = const Color(0xFF2B8FD6).withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * u,
    );
    final drop = Path()
      ..moveTo(c.dx, c.dy - r)
      ..cubicTo(c.dx + r * 0.9, c.dy - r * 0.05, c.dx + r * 0.75, c.dy + r * 0.85, c.dx, c.dy + r * 0.85)
      ..cubicTo(c.dx - r * 0.75, c.dy + r * 0.85, c.dx - r * 0.9, c.dy - r * 0.05, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(drop, Paint()..color = const Color(0xFF2B8FD6));
  }

  // ------------------------------------------------------------ foliage
  /// A leaf from [from] in direction [angle] (0 = straight up), [len] long.
  void _leafShape(Canvas canvas, Offset from, double angle, double len, double width, {Color? color}) {
    canvas.save();
    canvas.translate(from.dx, from.dy);
    canvas.rotate(angle);
    final l = len * u, w = width * u;
    final stemLen = l * 0.32;
    canvas.drawLine(
      Offset.zero,
      Offset(0, -stemLen),
      Paint()
        ..color = _leafDark
        ..strokeWidth = 1.6 * u
        ..strokeCap = StrokeCap.round,
    );
    final leaf = Path()
      ..moveTo(0, -stemLen)
      ..quadraticBezierTo(w, -stemLen - (l - stemLen) * 0.45, 0, -l)
      ..quadraticBezierTo(-w, -stemLen - (l - stemLen) * 0.45, 0, -stemLen)
      ..close();
    canvas.drawPath(
      leaf,
      Paint()
        ..shader = LinearGradient(colors: [color ?? _leafLight, color ?? _leaf], begin: Alignment.topLeft, end: Alignment.bottomRight)
            .createShader(Rect.fromLTRB(-w, -l, w, -stemLen)),
    );
    canvas.drawLine(
      Offset(0, -stemLen),
      Offset(0, -l * 0.92),
      Paint()
        ..color = _leafDark.withValues(alpha: 0.5)
        ..strokeWidth = 0.7 * u,
    );
    canvas.restore();
  }

  void _leafy(Canvas canvas, double droop, {bool small = false}) {
    final base = p(50, 58);
    final angles = small ? [-50.0, -18.0, 18.0, 50.0] : [-62.0, -32.0, 0.0, 30.0, 60.0];
    final lens = small ? [24.0, 28.0, 27.0, 23.0] : [28.0, 34.0, 38.0, 33.0, 27.0];
    for (var i = 0; i < angles.length; i++) {
      final a = angles[i];
      final side = a == 0 ? 1.0 : a.sign;
      final bent = a + side * droop * (a == 0 ? 35 : 50);
      final len = lens[i] * (1 - 0.18 * droop);
      _leafShape(canvas, base, bent * math.pi / 180, len, small ? 8 : 10.5);
    }
  }

  void _snake(Canvas canvas, double droop) {
    final blades = [(-16.0, 40.0), (-4.0, 47.0), (9.0, 42.0), (22.0, 33.0)];
    for (final (a, h) in blades) {
      final bent = (a + (a >= 0 ? 1 : -1) * droop * 38) * math.pi / 180;
      canvas.save();
      canvas.translate(50 * u + a * 0.25 * u, 58 * u);
      canvas.rotate(bent);
      final hh = h * (1 - 0.12 * droop) * u, w = 5.5 * u;
      final blade = Path()
        ..moveTo(-w, 0)
        ..quadraticBezierTo(-w * 1.1, -hh * 0.6, 0, -hh)
        ..quadraticBezierTo(w * 1.1, -hh * 0.6, w, 0)
        ..close();
      canvas.drawPath(blade, Paint()..color = Color.lerp(_leafDark, const Color(0xFF2E5E3A), 0.5)!);
      // Light bands
      for (var k = 1; k <= 3; k++) {
        final y = -hh * k / 4.2;
        canvas.drawLine(Offset(-w * 0.7, y), Offset(w * 0.7, y - 1.5 * u),
            Paint()
              ..color = _leafLight.withValues(alpha: 0.55)
              ..strokeWidth = 1.2 * u);
      }
      canvas.drawPath(
        blade,
        Paint()
          ..color = const Color(0xFFD7C95A).withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9 * u,
      );
      canvas.restore();
    }
  }

  void _cactus(Canvas canvas, double droop) {
    canvas.save();
    canvas.translate(50 * u, 58 * u);
    canvas.rotate(droop * 0.32);
    final c = Color.lerp(const Color(0xFF4CAF50), const Color(0xFFB9A64A), droop * 0.8)!;
    final paint = Paint()..color = c;
    final dark = Paint()
      ..color = Color.lerp(c, Colors.black, 0.25)!
      ..strokeWidth = 0.8 * u
      ..strokeCap = StrokeCap.round;
    // Body
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-8 * u, -38 * u, 8 * u, 2 * u), Radius.circular(8 * u)), paint);
    // Arms (droop lowers them)
    final armDrop = droop * 8;
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(-18 * u, (-30 + armDrop) * u, -11 * u, (-14 + armDrop) * u), Radius.circular(4 * u)),
        paint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-18 * u, (-17 + armDrop) * u, -6 * u, (-11 + armDrop) * u), Radius.circular(3 * u)), paint);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(11 * u, (-24 + armDrop) * u, 18 * u, (-10 + armDrop) * u), Radius.circular(4 * u)),
        paint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(6 * u, (-13 + armDrop) * u, 18 * u, (-7 + armDrop) * u), Radius.circular(3 * u)), paint);
    // Ribs + spines
    canvas.drawLine(Offset(0, -34 * u), Offset(0, -2 * u), dark);
    for (var y = -32.0; y < -4; y += 7) {
      canvas.drawLine(Offset(-6 * u, y * u), Offset(-8.5 * u, (y - 1.5) * u), dark);
      canvas.drawLine(Offset(6 * u, (y + 3) * u), Offset(8.5 * u, (y + 1.5) * u), dark);
    }
    if (mood == Mood.happy || stage == PlantStage.blooming) {
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * math.pi / 5;
        canvas.drawCircle(Offset(math.cos(a) * 2.6 * u, -38 * u + math.sin(a) * 2.6 * u), 2.2 * u, Paint()..color = const Color(0xFFF06292));
      }
      canvas.drawCircle(Offset(0, -38 * u), 1.6 * u, Paint()..color = const Color(0xFFFFD54F));
    }
    canvas.restore();
  }

  void _succulent(Canvas canvas, double droop) {
    final base = p(50, 55);
    final outer = Color.lerp(const Color(0xFF7FB89A), const Color(0xFFB9A64A), droop * 0.7)!;
    final inner = Color.lerp(const Color(0xFF9ED2B3), const Color(0xFFCBBE6A), droop * 0.7)!;
    void ring(int n, double len, double w, double spread, Color col) {
      for (var i = 0; i < n; i++) {
        final t = n == 1 ? 0.5 : i / (n - 1);
        final a = (-spread + 2 * spread * t) * (1 + droop * 0.35);
        canvas.save();
        canvas.translate(base.dx, base.dy);
        canvas.rotate(a * math.pi / 180);
        final l = len * u * (1 - droop * 0.12), ww = w * u;
        final petal = Path()
          ..moveTo(-ww, 0)
          ..quadraticBezierTo(-ww, -l * 0.7, 0, -l)
          ..quadraticBezierTo(ww, -l * 0.7, ww, 0)
          ..close();
        canvas.drawPath(petal, Paint()..color = col);
        canvas.drawPath(
          petal,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6 * u,
        );
        canvas.restore();
      }
    }

    ring(7, 26, 7.5, 78, outer);
    ring(5, 21, 7, 52, Color.lerp(outer, inner, 0.5)!);
    ring(3, 15, 6, 26, inner);
  }

  void _flower(Canvas canvas, double droop) {
    final stem = Paint()
      ..color = _leafDark
      ..strokeWidth = 2.2 * u
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final head = Offset((50 + droop * 18) * u, (24 + droop * 14) * u);
    final path = Path()
      ..moveTo(50 * u, 58 * u)
      ..quadraticBezierTo(47 * u, 40 * u, head.dx, head.dy);
    canvas.drawPath(path, stem);
    _leafShape(canvas, p(49.5, 50), (-55 - droop * 30) * math.pi / 180, 18 * (1 - droop * 0.15), 7);
    _leafShape(canvas, p(49, 44), (50 + droop * 30) * math.pi / 180, 16 * (1 - droop * 0.15), 6.5);
    final petal = Color.lerp(const Color(0xFFF48FB1), const Color(0xFFC9A3A8), droop)!;
    for (var k = 0; k < 6; k++) {
      final a = k * math.pi / 3 + droop * 0.6;
      canvas.drawOval(
        Rect.fromCenter(center: head + Offset(math.cos(a), math.sin(a)) * 6.2 * u, width: 8 * u, height: 8 * u),
        Paint()..color = petal,
      );
    }
    canvas.drawCircle(head, 4.2 * u, Paint()..color = const Color(0xFFFFC94D));
  }

  void _vines(Canvas canvas, double droop) {
    final vine = Paint()
      ..color = _leafDark
      ..strokeWidth = 1.3 * u
      ..style = PaintingStyle.stroke;
    for (final side in [-1.0, 1.0]) {
      final x0 = 50 + side * 26;
      final path = Path()
        ..moveTo(x0 * u, 59 * u)
        ..quadraticBezierTo(
            (x0 + side * 6) * u, 70 * u, (x0 + side * 3) * u, (59 + (27 + droop * 6) * (0.45 + 0.55 * stage.scale)) * u);
      canvas.drawPath(path, vine);
      final leaves = stage == PlantStage.sprout ? 2 : (stage == PlantStage.young ? 3 : 4);
      for (var k = 0; k < leaves; k++) {
        final t = 0.2 + k * 0.22;
        final m = path.computeMetrics().first;
        final pos = m.getTangentForOffset(m.length * t)!.position;
        canvas.drawOval(
          Rect.fromCenter(center: pos + Offset(side * (k.isEven ? 2.5 : -2.5) * u, 0), width: 6 * u, height: 4.4 * u),
          Paint()..color = k.isEven ? _leaf : _leafLight,
        );
      }
    }
  }

  /// Small flowers shown once a plant reaches the Blooming stage.
  void _blossoms(Canvas canvas, double droop) {
    final spots = switch (style) {
      PlantStyle.leafy || PlantStyle.trailing => [p(33, 31), p(50, 21), p(66, 31)],
      PlantStyle.snake => [p(45, 15), p(56, 20)],
      PlantStyle.succulent => [p(50, 34)],
      PlantStyle.flower => [p(36, 36)],
      PlantStyle.cactus => <Offset>[],
    };
    final petal = mood == Mood.wilting ? const Color(0xFFD8B4BE) : const Color(0xFFFFB3C7);
    for (final c0 in spots) {
      final c = c0 + Offset(droop * 6 * u, droop * 8 * u);
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * math.pi / 5;
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * 2.6 * u, 2.3 * u, Paint()..color = petal);
      }
      canvas.drawCircle(c, 1.7 * u, Paint()..color = const Color(0xFFFFD54F));
    }
  }

  void _accessory(Canvas canvas) {
    switch (accessory) {
      case Accessory.none:
        return;
      case Accessory.bow:
        final red = Paint()..color = const Color(0xFFE53950);
        final l = Path()
          ..moveTo(70 * u, 60.5 * u)
          ..lineTo(63 * u, 56 * u)
          ..lineTo(63 * u, 65 * u)
          ..close();
        final r = Path()
          ..moveTo(70 * u, 60.5 * u)
          ..lineTo(77 * u, 56 * u)
          ..lineTo(77 * u, 65 * u)
          ..close();
        canvas.drawPath(l, red);
        canvas.drawPath(r, red);
        canvas.drawCircle(p(70, 60.5), 2.2 * u, Paint()..color = const Color(0xFFB71C3C));
      case Accessory.sunglasses:
        final dark = Paint()..color = const Color(0xFF1E1E24);
        for (final x in [41.0, 59.0]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromCenter(center: p(x, 74.5), width: 12 * u, height: 7.5 * u), Radius.circular(3 * u)),
              dark);
          canvas.drawLine(p(x - 3.5, 72.5), p(x - 1, 72.5),
              Paint()
                ..color = Colors.white.withValues(alpha: 0.5)
                ..strokeWidth = 1 * u
                ..strokeCap = StrokeCap.round);
        }
        canvas.drawLine(p(47, 73.5), p(53, 73.5), dark..strokeWidth = 1.6 * u);
      case Accessory.scarf:
        final stripeA = Paint()..color = const Color(0xFFE53950);
        final stripeB = Paint()..color = const Color(0xFFFFF3E0);
        final band = Rect.fromLTRB(21 * u, 58 * u, 79 * u, 65 * u);
        canvas.save();
        canvas.clipRRect(RRect.fromRectAndRadius(band, Radius.circular(3 * u)));
        canvas.drawRect(band, stripeA);
        for (var x = 21.0; x < 80; x += 7) {
          canvas.drawRect(Rect.fromLTWH(x * u, 58 * u, 3 * u, 7 * u), stripeB);
        }
        canvas.restore();
        final tail = Path()
          ..moveTo(26 * u, 63 * u)
          ..lineTo(31 * u, 63 * u)
          ..lineTo(29 * u, 76 * u)
          ..lineTo(24 * u, 75 * u)
          ..close();
        canvas.drawPath(tail, stripeA);
      case Accessory.mustache:
        final m = Paint()..color = const Color(0xFF4E342E);
        final path = Path()
          ..moveTo(50 * u, 80.8 * u)
          ..cubicTo(46 * u, 78.3 * u, 42 * u, 78.8 * u, 40.5 * u, 82.3 * u)
          ..cubicTo(43 * u, 81.3 * u, 46 * u, 82.8 * u, 50 * u, 82.3 * u)
          ..cubicTo(54 * u, 82.8 * u, 57 * u, 81.3 * u, 59.5 * u, 82.3 * u)
          ..cubicTo(58 * u, 78.8 * u, 54 * u, 78.3 * u, 50 * u, 80.8 * u)
          ..close();
        canvas.drawPath(path, m);
      case Accessory.star:
        final c = p(34, 87);
        final star = Path();
        for (var k = 0; k < 10; k++) {
          final r = (k.isEven ? 5.0 : 2.3) * u;
          final a = -math.pi / 2 + k * math.pi / 5;
          final pt = c + Offset(math.cos(a), math.sin(a)) * r;
          k == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
        }
        star.close();
        canvas.drawPath(star, Paint()..color = const Color(0xFFFFC83D));
        canvas.drawPath(
          star,
          Paint()
            ..color = const Color(0xFFE0A100)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6 * u,
        );
    }
  }

  @override
  bool shouldRepaint(covariant PlantPainter old) =>
      old.style != style ||
      old.potColor != potColor ||
      old.mood != mood ||
      old.sway != sway ||
      old.showDrop != showDrop ||
      old.stage != stage ||
      old.accessory != accessory;
}

/// Static plant drawing.
class PlantAvatar extends StatelessWidget {
  const PlantAvatar({
    super.key,
    required this.style,
    required this.potColor,
    required this.mood,
    this.size = 96,
    this.showDrop = true,
    this.stage = PlantStage.grown,
    this.accessory = Accessory.none,
  });

  /// Draws a saved plant with its own stage and accessory.
  factory PlantAvatar.of(Plant p, {required Mood mood, double size = 96, bool showDrop = true}) => PlantAvatar(
        style: p.style,
        potColor: p.color,
        mood: mood,
        size: size,
        showDrop: showDrop,
        stage: p.stage,
        accessory: p.accessory,
      );

  final PlantStyle style;
  final Color potColor;
  final Mood mood;
  final double size;
  final bool showDrop;
  final PlantStage stage;
  final Accessory accessory;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${style.label} plant, feeling ${mood.label.toLowerCase()}',
      child: CustomPaint(
        size: Size.square(size),
        painter: PlantPainter(
            style: style, potColor: potColor, mood: mood, showDrop: showDrop, stage: stage, accessory: accessory),
      ),
    );
  }
}

/// Plant that sways gently and bounces when [bounceKey] changes
/// (e.g. after watering).
class AnimatedPlant extends StatefulWidget {
  const AnimatedPlant({
    super.key,
    required this.style,
    required this.potColor,
    required this.mood,
    this.size = 200,
    this.bounceKey = 0,
    this.stage = PlantStage.grown,
    this.accessory = Accessory.none,
  });

  final PlantStyle style;
  final Color potColor;
  final Mood mood;
  final double size;
  final int bounceKey;
  final PlantStage stage;
  final Accessory accessory;

  @override
  State<AnimatedPlant> createState() => _AnimatedPlantState();
}

class _AnimatedPlantState extends State<AnimatedPlant> with TickerProviderStateMixin {
  late final AnimationController _sway =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat(reverse: true);
  late final AnimationController _bounce =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didUpdateWidget(covariant AnimatedPlant old) {
    super.didUpdateWidget(old);
    if (old.bounceKey != widget.bounceKey) _bounce.forward(from: 0);
  }

  @override
  void dispose() {
    _sway.dispose();
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: '${widget.style.label} plant, feeling ${widget.mood.label.toLowerCase()}',
      child: AnimatedBuilder(
        animation: Listenable.merge([_sway, _bounce]),
        builder: (context, _) {
          final s = reduceMotion ? 0.0 : Curves.easeInOut.transform(_sway.value) * 2 - 1;
          final b = _bounce.isAnimating ? math.sin(_bounce.value * math.pi * 3) * (1 - _bounce.value) : 0.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 1 + b * 0.06,
                alignment: Alignment.bottomCenter,
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: PlantPainter(
                    style: widget.style,
                    potColor: widget.potColor,
                    mood: widget.mood,
                    sway: s,
                    stage: widget.stage,
                    accessory: widget.accessory,
                  ),
                ),
              ),
              if (_bounce.isAnimating) ..._drops(_bounce.value),
            ],
          );
        },
      ),
    );
  }

  /// Falling water drops shown right after watering.
  List<Widget> _drops(double t) {
    final out = <Widget>[];
    for (var i = 0; i < 5; i++) {
      final delay = i * 0.08;
      final v = ((t - delay) / 0.5).clamp(0.0, 1.0);
      if (v <= 0 || v >= 1) continue;
      final x = (i - 2) * widget.size * 0.09;
      final y = -widget.size * 0.45 + v * widget.size * 0.35;
      out.add(Transform.translate(
        offset: Offset(x, y),
        child: Opacity(
          opacity: 1 - v * 0.6,
          child: Icon(Icons.water_drop_rounded, color: const Color(0xFF2B8FD6), size: widget.size * 0.09),
        ),
      ));
    }
    return out;
  }
}
