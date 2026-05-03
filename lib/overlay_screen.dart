import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tool_type.dart';
import 'painters/laser_painter.dart';
import 'painters/pen_painter.dart';
import 'painters/spotlight_painter.dart';
import 'painters/magnifier_painter.dart';
import 'painters/blackscreen_painter.dart';
import 'toolbar_widget.dart';

class OverlayScreen extends StatefulWidget {
  const OverlayScreen({super.key});

  @override
  State<OverlayScreen> createState() => _OverlayScreenState();
}

class _OverlayScreenState extends State<OverlayScreen> {
  ToolType _currentTool = ToolType.off;
  Offset _mousePos = Offset.zero;
  bool _isPenDown = false;

  // 画笔笔画
  List<StrokeData> _strokes = [];
  StrokeData? _currentStroke;

  // 设置
  double _laserSize = 12;
  double _spotlightRadius = 150;
  double _magnifierSize = 200;
  double _magnifierZoom = 2;
  double _penSize = 2;
  Color _penColor = Colors.red;

  // 键盘焦点
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _activateTool(ToolType tool) {
    setState(() {
      // 和 Windows 版一致的切换逻辑
      if (tool != ToolType.off &&
          tool != ToolType.clear &&
          tool != ToolType.magnifier &&
          tool != ToolType.spotlight) {
        if (tool == _currentTool) {
          tool = ToolType.off;
        }
      }

      if (tool == ToolType.clear) {
        _strokes = [];
        _currentStroke = null;
        _currentTool = ToolType.off;
      } else if (tool == ToolType.blackscreen) {
        _currentTool = ToolType.blackscreen;
      } else {
        _currentTool = tool;
      }
    });
  }

  void _onPointerDown(PointerDownEvent event) {
    setState(() {
      _mousePos = event.localPosition;
      if (_currentTool == ToolType.pen) {
        _isPenDown = true;
        _currentStroke = StrokeData(
          points: [_mousePos],
          color: _penColor,
          size: _penSize,
        );
      } else if (_currentTool == ToolType.eraser) {
        _isPenDown = true;
        _eraseAt(_mousePos);
      } else if (_currentTool == ToolType.blackscreen) {
        _activateTool(ToolType.off);
      }
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    setState(() {
      _mousePos = event.localPosition;
      if (_currentTool == ToolType.pen && _isPenDown && _currentStroke != null) {
        _currentStroke!.points.add(_mousePos);
      } else if (_currentTool == ToolType.eraser && _isPenDown) {
        _eraseAt(_mousePos);
      }
    });
  }

  void _onPointerUp(PointerUpEvent event) {
    setState(() {
      if (_isPenDown && _currentStroke != null && _currentStroke!.points.isNotEmpty) {
        _strokes.add(_currentStroke!);
      }
      _currentStroke = null;
      _isPenDown = false;
    });
  }

  void _eraseAt(Offset pos) {
    const hitRadius = 14.0;
    _strokes.removeWhere((stroke) {
      for (int i = 1; i < stroke.points.length; i++) {
        if (_distToSegment(pos, stroke.points[i - 1], stroke.points[i]) <=
            hitRadius + stroke.size / 2) {
          return true;
        }
      }
      if (stroke.points.length == 1 &&
          (stroke.points[0] - pos).distance <= hitRadius) {
        return true;
      }
      return false;
    });
  }

  double _distToSegment(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx, dy = b.dy - a.dy;
    final lenSq = dx * dx + dy * dy;
    if (lenSq == 0) return (p - a).distance;
    final t = ((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / lenSq;
    final clamped = t.clamp(0.0, 1.0);
    return (p - Offset(a.dx + clamped * dx, a.dy + clamped * dy)).distance;
  }

  // 键盘事件处理（翻页笔在安卓上是蓝牙键盘）
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;
    final ctrl = HardwareKeyboard.instance.isControlPressed;
    final meta = HardwareKeyboard.instance.isMetaPressed;
    final hasMod = ctrl || meta;

    if (hasMod) {
      if (key == LogicalKeyboardKey.keyL || key == LogicalKeyboardKey.keyR) {
        _activateTool(ToolType.laser);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyP) {
        _activateTool(ToolType.pen);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyE) {
        _activateTool(ToolType.eraser);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyG) {
        _activateTool(ToolType.magnifier);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyT) {
        _activateTool(ToolType.spotlight);
        return KeyEventResult.handled;
      }
    }

    // 无修饰键的单键（工具激活时）
    if (!hasMod && _currentTool != ToolType.off) {
      if (key == LogicalKeyboardKey.keyE) {
        _activateTool(ToolType.clear);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyB) {
        _activateTool(ToolType.blackscreen);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _onKeyEvent,
      child: Listener(
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        child: Stack(
          children: [
            // 绘制层
            Positioned.fill(
              child: CustomPaint(
                painter: _buildPainter(),
                size: Size.infinite,
              ),
            ),
            // 工具栏
            if (_currentTool != ToolType.off)
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Center(
                  child: ToolbarWidget(
                    currentTool: _currentTool,
                    onToolSelected: _activateTool,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  CustomPainter _buildPainter() {
    switch (_currentTool) {
      case ToolType.laser:
        return LaserPainter(
          position: _mousePos,
          size: _laserSize,
          strokes: _strokes,
          currentStroke: _currentStroke,
        );
      case ToolType.pen:
      case ToolType.eraser:
        return PenPainter(
          position: _mousePos,
          strokes: _strokes,
          currentStroke: _currentStroke,
          tool: _currentTool,
          penColor: _penColor,
          penSize: _penSize,
        );
      case ToolType.spotlight:
        return SpotlightPainter(
          position: _mousePos,
          radius: _spotlightRadius,
          strokes: _strokes,
          currentStroke: _currentStroke,
        );
      case ToolType.magnifier:
        return MagnifierPainter(
          position: _mousePos,
          size: _magnifierSize,
          zoom: _magnifierZoom,
          strokes: _strokes,
          currentStroke: _currentStroke,
        );
      case ToolType.blackscreen:
        return BlackscreenPainter();
      default:
        return PenPainter(
          position: _mousePos,
          strokes: _strokes,
          currentStroke: _currentStroke,
          tool: ToolType.off,
          penColor: _penColor,
          penSize: _penSize,
        );
    }
  }
}

/// 笔画数据
class StrokeData {
  final List<Offset> points;
  final Color color;
  final double size;

  StrokeData({
    required this.points,
    required this.color,
    required this.size,
  });
}
