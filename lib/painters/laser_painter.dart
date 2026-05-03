import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../overlay_screen.dart';
import 'stroke_utils.dart';

class LaserPainter extends CustomPainter {
  final Offset position;
  final double size;
  final List<StrokeData> strokes;
  final StrokeData? currentStroke;

  LaserPainter({
    required this.position,
    required this.size,
    required this.strokes,
    this.currentStroke,
  });

  @override
  void paint(Canvas canvas, Size canvasSize) {
    drawAllStrokes(canvas, strokes, currentStroke);

    // 红色光点
    final paint = Paint()
      ..color = const Color.fromRGBO(255, 0, 0, 0.9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(position, size, paint);

    // 发光效果
    final glowPaint = Paint()
      ..shader = ui.Gradient.radial(
        position,
        size * 2,
        [const Color.fromRGBO(255, 0, 0, 0.4), const Color.fromRGBO(255, 0, 0, 0)],
        [0.25, 1.0],
      );
    canvas.drawCircle(position, size * 2, glowPaint);
  }

  @override
  bool shouldRepaint(covariant LaserPainter old) => true;
}
