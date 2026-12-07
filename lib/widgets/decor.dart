import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A soft organic "pebble" shape used behind plants and in headers.
class BlobPainter extends CustomPainter {
  BlobPainter({required this.color, this.seed = 0});
  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final c = Offset(size.width / 2, size.height / 2);
    const n = 7;
    final pts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      final k = 0.82 + r.nextDouble() * 0.18;
      pts.add(c + Offset(math.cos(a) * size.width / 2 * k, math.sin(a) * size.height / 2 * k));
    }
    final path = Path();
    for (var i = 0; i < n; i++) {
      final p0 = pts[i];
      final p1 = pts[(i + 1) % n];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      if (i == 0) {
        final prev = pts[n - 1];
        path.moveTo((prev.dx + p0.dx) / 2, (prev.dy + p0.dy) / 2);
      }
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant BlobPainter old) => old.color != color || old.seed != seed;
}

class Blob extends StatelessWidget {
  const Blob({super.key, required this.color, required this.size, this.seed = 0});
  final Color color;
  final double size;
  final int seed;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: BlobPainter(color: color, seed: seed));
}

/// A wooden shelf plank with a soft shadow, drawn under a row of pots.
class ShelfPainter extends CustomPainter {
  ShelfPainter({required this.dark});
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final top = Color.lerp(AppColors.wood, Colors.white, dark ? 0.0 : 0.12)!;
    final front = Color.lerp(AppColors.wood, Colors.black, dark ? 0.35 : 0.18)!;
    final w = size.width, h = size.height;
    // Shadow on the wall
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(10, h * 0.55, w - 20, h * 0.7), const Radius.circular(10)),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.35 : 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    // Top surface
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h * 0.45), const Radius.circular(6)),
      Paint()..color = top,
    );
    // Front edge
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, h * 0.38, w, h * 0.62), const Radius.circular(6)),
      Paint()..color = front,
    );
    // Wood grain
    final grain = Paint()
      ..color = Colors.black.withValues(alpha: 0.07)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (var x = 30.0; x < w - 20; x += 70) {
      canvas.drawArc(Rect.fromLTWH(x, h * 0.48, 40, h * 0.4), math.pi, math.pi * 0.7, false, grain);
    }
  }

  @override
  bool shouldRepaint(covariant ShelfPainter old) => old.dark != dark;
}

class Shelf extends StatelessWidget {
  const Shelf({super.key, this.height = 18});
  final double height;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(double.infinity, height),
        painter: ShelfPainter(dark: Theme.of(context).brightness == Brightness.dark),
      );
}

/// Section heading in Leafmood's style: bold label with a small leaf mark.
class LeafHeading extends StatelessWidget {
  const LeafHeading(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
      child: Row(
        children: [
          Icon(Icons.eco_rounded, size: 18, color: t.colorScheme.primary.withValues(alpha: 0.8)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
