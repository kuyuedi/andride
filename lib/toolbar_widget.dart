import 'package:flutter/material.dart';
import 'tool_type.dart';

class ToolbarWidget extends StatelessWidget {
  final ToolType currentTool;
  final ValueChanged<ToolType> onToolSelected;

  const ToolbarWidget({
    super.key,
    required this.currentTool,
    required this.onToolSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(30, 30, 50, 0.92),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 20)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(ToolType.laser, '🔴', '激光笔'),
          _btn(ToolType.pen, '✏️', '画笔'),
          _btn(ToolType.eraser, '🧹', '橡皮擦'),
          _btn(ToolType.spotlight, '🔦', '聚光灯'),
          _btn(ToolType.magnifier, '🔍', '放大镜'),
          _sep(),
          _btn(ToolType.clear, '🗑️', '清除'),
          _btn(ToolType.blackscreen, '⬛', '黑屏'),
          _btn(ToolType.off, '✕', '关闭'),
        ],
      ),
    );
  }

  Widget _btn(ToolType tool, String icon, String tooltip) {
    final isActive = tool == currentTool;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: () => onToolSelected(tool),
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF0078D4) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(icon, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
  }

  Widget _sep() {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: const Color.fromRGBO(255, 255, 255, 0.15),
    );
  }
}
