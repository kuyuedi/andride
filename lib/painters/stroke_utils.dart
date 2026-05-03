import 'package:flutter/material.dart';
import '../overlay_screen.dart';

/// 绘制所有笔画（贝塞尔曲线平滑）
void drawAllStrokes(Canvas canvas, List<StrokeData> strokes, StrokeData? currentStroke) {
  for (final stroke in strokes) {
    _drawSmoothStroke(canvas, stroke);
  }
  if (currentStroke != null && currentStroke.points.length >= 2) {
    _drawSmoothStroke(canvas, currentStroke);
  }
}

void _drawSmoothStroke(Canvas canvas, StrokeData stroke) {
  if (stroke.points.length < 2) return;

  final paint = Paint()
    ..color = stroke.color
    ..strokeWidth = stroke.size
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  final path = Path();
  path.moveTo(stroke.points[0].dx, stroke.points[0].dy);

  if (stroke.points.length == 2) {
    path.lineTo(stroke.points[1].dx, stroke.points[1].dy);
  } else {
    for (int i = 1; i < stroke.points.length - 1; i++) {
      final mx = (stroke.points[i].dx + stroke.points[i + 1].dx) / 2;
      final my = (stroke.points[i].dy + stroke.points[i + 1].dy) / 2;
      path.quadraticBezierTo(stroke.points[i].dx, stroke.points[i].dy, mx, my);
    }
    path.lineTo(stroke.points.last.dx, stroke.points.last.dy);
  }

  canvas.drawPath(path, paint);
}
