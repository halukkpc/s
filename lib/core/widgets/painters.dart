import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Izgara iç çizgileri; her [boxEvery] çizgide bir kalın çizgi.
class GridLinesPainter extends CustomPainter {
  GridLinesPainter({
    required this.divisions,
    this.boxEvery = 3,
    Color? thinColor,
    Color? thickColor,
    this.thinWidth = 1,
    this.thickWidth = 2.5,
  }) : thinColor = thinColor ?? AppColors.gridLine,
       thickColor = thickColor ?? AppColors.ink;

  final int divisions;
  final int boxEvery;
  final Color thinColor;
  final Color thickColor;
  final double thinWidth;
  final double thickWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final thin = Paint()
      ..color = thinColor
      ..strokeWidth = thinWidth;
    final thick = Paint()
      ..color = thickColor
      ..strokeWidth = thickWidth;
    final cw = size.width / divisions;
    final ch = size.height / divisions;

    bool isThick(int i) => boxEvery > 0 && i % boxEvery == 0;

    for (final pass in [false, true]) {
      for (var i = 1; i < divisions; i++) {
        if (isThick(i) != pass) continue;
        final p = pass ? thick : thin;
        canvas.drawLine(Offset(i * cw, 0), Offset(i * cw, size.height), p);
        canvas.drawLine(Offset(0, i * ch), Offset(size.width, i * ch), p);
      }
    }
  }

  @override
  bool shouldRepaint(GridLinesPainter old) =>
      old.divisions != divisions ||
      old.boxEvery != boxEvery ||
      old.thinColor != thinColor ||
      old.thickColor != thickColor ||
      old.thinWidth != thinWidth ||
      old.thickWidth != thickWidth;
}

/// Kesikli, köşeleri yuvarlak çerçeve ("Kaçırıldı" günleri).
class DashedBorderPainter extends CustomPainter {
  DashedBorderPainter({
    Color? color,
    this.strokeWidth = 1.5,
    this.radius = 5,
    this.dash = 4,
    this.gap = 3,
  }) : color = color ?? AppColors.ink;

  final Color color;
  final double strokeWidth;
  final double radius;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + dash, metric.length)),
          paint,
        );
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.radius != radius ||
      old.dash != dash ||
      old.gap != gap;
}
