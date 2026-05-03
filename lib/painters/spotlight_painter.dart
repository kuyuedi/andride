import 'package:flutter/material.dart';
import '../overlay_screen.dart';
import 'stroke_utils.dart';

class SpotlightPainter extends CustomPainter {
  final Offset position;
  final double radius;
  final List<StrokeData> strokes;
  final StrokeData? currentStroke;

  SpotlightPainter({
    required this.position,
    required this.radius,
    required this.strokes,
    this.currentStroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    drawAllStrokes(canvas, strokes, currentStroke);

    // 黑色遮罩
    final maskPaint = Paint()..color = const Color.fromRGBO(0, 0, 0, 0.75);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), maskPaint);

    // 挖出圆形透明区域
    final clearPaint = Paint()..blendMode = BlendMode.clear;
    canvas.drawCircle(position, radius, clearPaint);

    // 白色边框
    final borderPaint = Paint()
      ..color = const Color.fromRGBO(255, 255, 255, 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(position, radius, borderPaint);
  }

  @override
  bool shouldRepaint(covariant SpotlightPainter old) => true;
}
