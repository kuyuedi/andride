import 'package:flutter/material.dart';
import '../overlay_screen.dart';
import 'stroke_utils.dart';

class MagnifierPainter extends CustomPainter {
  final Offset position;
  final double size;
  final double zoom;
  final List<StrokeData> strokes;
  final StrokeData? currentStroke;

  MagnifierPainter({
    required this.position,
    required this.size,
    required this.zoom,
    required this.strokes,
    this.currentStroke,
  });

  @override
  void paint(Canvas canvas, Size canvasSize) {
    drawAllStrokes(canvas, strokes, currentStroke);

    final r = size / 2;

    // 放大镜圆形区域（安卓上用缩放 canvas 实现）
    canvas.save();
    final clipPath = Path()..addOval(Rect.fromCircle(center: position, radius: r));
    canvas.clipPath(clipPath);

    // 缩放绘制（以鼠标位置为中心放大）
    canvas.translate(position.dx, position.dy);
    canvas.scale(zoom);
    canvas.translate(-position.dx, -position.dy);

    // 重新绘制笔画（放大效果）
    drawAllStrokes(canvas, strokes, currentStroke);
    canvas.restore();

    // 白色边框
    final borderPaint = Paint()
      ..color = const Color.fromRGBO(255, 255, 255, 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(position, r, borderPaint);
  }

  @override
  bool shouldRepaint(covariant MagnifierPainter old) => true;
}
