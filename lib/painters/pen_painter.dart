import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../overlay_screen.dart';
import '../tool_type.dart';
import 'stroke_utils.dart';

class PenPainter extends CustomPainter {
  final Offset position;
  final List<StrokeData> strokes;
  final StrokeData? currentStroke;
  final ToolType tool;
  final Color penColor;
  final double penSize;

  PenPainter({
    required this.position,
    required this.strokes,
    this.currentStroke,
    required this.tool,
    required this.penColor,
    required this.penSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    drawAllStrokes(canvas, strokes, currentStroke);

    if (tool == ToolType.pen) {
      _drawPenCursor(canvas);
    } else if (tool == ToolType.eraser) {
      _drawEraserCursor(canvas);
    }
  }

  void _drawPenCursor(Canvas canvas) {
    canvas.save();
    canvas.translate(position.dx, position.dy);

    const angle = -math.pi / 4;
    final cosA = math.cos(angle), sinA = math.sin(angle);
    final dx = cosA, dy = sinA;
    final nx = -dy, ny = dx;

    const penW = 1.8;
    const tipLen = 4.0;
    const bodyLen = 12.0;

    // 笔尖
    final tipPath = Path()
      ..moveTo(0, 0)
      ..lineTo(dx * tipLen + nx * penW, dy * tipLen + ny * penW)
      ..lineTo(dx * tipLen - nx * penW, dy * tipLen - ny * penW)
      ..close();
    canvas.drawPath(tipPath, Paint()..color = penColor..style = PaintingStyle.fill);

    // 笔身
    final bx1 = dx * tipLen, by1 = dy * tipLen;
    final bx2 = dx * (tipLen + bodyLen), by2 = dy * (tipLen + bodyLen);

    final bodyPath = Path()
      ..moveTo(bx1 + nx * penW, by1 + ny * penW)
      ..lineTo(bx2 + nx * penW, by2 + ny * penW)
      ..lineTo(bx2 - nx * penW, by2 - ny * penW)
      ..lineTo(bx1 - nx * penW, by1 - ny * penW)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = Colors.white..style = PaintingStyle.fill);
    canvas.drawPath(bodyPath, Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8);

    // 笔尾圆弧
    final tailRect = Rect.fromCircle(center: Offset(bx2, by2), radius: penW);
    canvas.drawArc(tailRect, angle - math.pi / 2, math.pi, false,
        Paint()..color = Colors.white..style = PaintingStyle.fill);
    canvas.drawArc(tailRect, angle - math.pi / 2, math.pi, false,
        Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 0.8);

    canvas.restore();
  }

  void _drawEraserCursor(Canvas canvas) {
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(-30 * math.pi / 180);

    const w = 14.0, h = 10.0;
    final rect = Rect.fromLTWH(-w / 2, -h, w, h);

    canvas.drawRect(rect, Paint()..color = Colors.white..style = PaintingStyle.fill);
    canvas.drawLine(Offset(-w / 2, 0), Offset(w / 2, -h),
        Paint()..color = const Color(0xFF333333)..strokeWidth = 0.8);
    canvas.drawRect(rect, Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PenPainter old) => true;
}
