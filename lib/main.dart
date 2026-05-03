import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // 全屏沉浸模式
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const SpotlightApp());
}

class SpotlightApp extends StatelessWidget {
  const SpotlightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpotlightTool',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  bool _overlayActive = false;

  void _toggleOverlay() {
    setState(() => _overlayActive = !_overlayActive);
  }

  @override
  Widget build(BuildContext context) {
    // TV/投影仪版：设置界面是 Flutter，overlay 效果由原生悬浮窗实现
    return SettingsScreen(
      onStartOverlay: _toggleOverlay,
      overlayActive: _overlayActive,
    );
  }
}
