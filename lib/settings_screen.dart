import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onStartOverlay;
  final bool overlayActive;

  const SettingsScreen({
    super.key,
    required this.onStartOverlay,
    required this.overlayActive,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const platform = MethodChannel('com.spotlight/overlay');

  bool _hasOverlayPermission = false;
  bool _hasAccessibilityPermission = false;
  bool _isOverlayRunning = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();

    // 监听权限变化回调
    platform.setMethodCallHandler((call) async {
      if (call.method == 'permissionChanged') {
        _checkPermissions();
      }
    });
  }

  Future<void> _checkPermissions() async {
    try {
      final overlay = await platform.invokeMethod<bool>('checkOverlayPermission') ?? false;
      final accessibility = await platform.invokeMethod<bool>('checkAccessibilityPermission') ?? false;
      final running = await platform.invokeMethod<bool>('isOverlayRunning') ?? false;
      setState(() {
        _hasOverlayPermission = overlay;
        _hasAccessibilityPermission = accessibility;
        _isOverlayRunning = running;
      });
    } on PlatformException catch (e) {
      debugPrint('Permission check failed: $e');
    }
  }

  Future<void> _requestOverlayPermission() async {
    await platform.invokeMethod('requestOverlayPermission');
  }

  Future<void> _requestAccessibilityPermission() async {
    await platform.invokeMethod('requestAccessibilityPermission');
  }

  Future<void> _startOverlay() async {
    await platform.invokeMethod('startOverlay');
    setState(() => _isOverlayRunning = true);
  }

  Future<void> _stopOverlay() async {
    await platform.invokeMethod('stopOverlay');
    setState(() => _isOverlayRunning = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 标题
              const Text(
                'SpotlightTool',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '演示辅助工具 - TV/投影仪版',
                style: TextStyle(fontSize: 14, color: Colors.white54),
              ),
              const SizedBox(height: 32),

              // 权限状态
              _buildSectionTitle('权限设置'),
              const SizedBox(height: 12),
              _buildPermissionCard(
                icon: Icons.layers,
                title: '悬浮窗权限',
                subtitle: '允许在其他应用上方显示效果',
                granted: _hasOverlayPermission,
                onRequest: _requestOverlayPermission,
              ),
              const SizedBox(height: 8),
              _buildPermissionCard(
                icon: Icons.keyboard,
                title: '无障碍服务',
                subtitle: '监听翻页笔按键，全局切换工具',
                granted: _hasAccessibilityPermission,
                onRequest: _requestAccessibilityPermission,
              ),

              const SizedBox(height: 32),

              // 服务控制
              _buildSectionTitle('服务状态'),
              const SizedBox(height: 12),
              _buildServiceControl(),

              const SizedBox(height: 32),

              // 使用说明
              _buildSectionTitle('快捷键说明'),
              const SizedBox(height: 12),
              _buildHotkeyList(),

              const Spacer(),

              // 刷新按钮
              Center(
                child: TextButton.icon(
                  onPressed: _checkPermissions,
                  icon: const Icon(Icons.refresh, color: Colors.white54),
                  label: const Text('刷新状态', style: TextStyle(color: Colors.white54)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.white70,
      ),
    );
  }

  Widget _buildPermissionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool granted,
    required VoidCallback onRequest,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: granted ? Colors.green.withOpacity(0.3) : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: granted ? Colors.green : Colors.orange, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 14)),
                Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
          if (granted)
            const Icon(Icons.check_circle, color: Colors.green, size: 20)
          else
            ElevatedButton(
              onPressed: onRequest,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.withOpacity(0.2),
                foregroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
              ),
              child: const Text('授权', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _buildServiceControl() {
    final allPermissions = _hasOverlayPermission && _hasAccessibilityPermission;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isOverlayRunning ? Colors.green.withOpacity(0.3) : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isOverlayRunning ? Colors.green : Colors.grey,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _isOverlayRunning ? '悬浮窗已启动，翻页笔就绪' : '悬浮窗未启动',
              style: TextStyle(
                color: _isOverlayRunning ? Colors.white : Colors.white54,
                fontSize: 14,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: allPermissions
                ? (_isOverlayRunning ? _stopOverlay : _startOverlay)
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _isOverlayRunning
                  ? Colors.red.withOpacity(0.2)
                  : Colors.blue.withOpacity(0.3),
              foregroundColor: _isOverlayRunning ? Colors.red : Colors.blue,
            ),
            child: Text(_isOverlayRunning ? '停止' : '启动'),
          ),
        ],
      ),
    );
  }

  Widget _buildHotkeyList() {
    final hotkeys = [
      ('F5 / Ctrl+L', '激光笔'),
      ('Ctrl+P', '画笔'),
      ('Ctrl+E', '橡皮擦'),
      ('Ctrl+T', '聚光灯'),
      ('B', '黑屏'),
      ('Esc', '关闭工具'),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: hotkeys.map((h) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  h.$1,
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              Text(h.$2, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        )).toList(),
      ),
    );
  }
}
