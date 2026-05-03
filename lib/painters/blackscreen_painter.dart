import 'package:flutter/material.dart';

class BlackscreenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.black,
    );
  }

  @override
  bool shouldRepaint(covariant BlackscreenPainter old) => false;
}
