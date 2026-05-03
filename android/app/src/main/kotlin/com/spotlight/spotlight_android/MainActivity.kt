package com.spotlight.spotlight_android

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * 主 Activity - 设置界面 + 权限管理
 * 
 * Flutter 界面负责显示设置 UI，
 * 原生层负责启动/停止 Overlay 服务和权限申请。
 */
class MainActivity : FlutterActivity() {

    companion object {
        const val TAG = "MainActivity"
        const val CHANNEL = "com.spotlight/overlay"
        const val REQUEST_OVERLAY_PERMISSION = 1001
    }

    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel!!.setMethodCallHandler { call, result ->
            when (call.method) {
                "checkOverlayPermission" -> {
                    result.success(hasOverlayPermission())
                }
                "requestOverlayPermission" -> {
                    requestOverlayPermission()
                    result.success(null)
                }
                "startOverlay" -> {
                    startOverlayService()
                    result.success(null)
                }
                "stopOverlay" -> {
                    stopOverlayService()
                    result.success(null)
                }
                "isOverlayRunning" -> {
                    result.success(OverlayService.instance != null)
                }
                "checkAccessibilityPermission" -> {
                    result.success(isAccessibilityEnabled())
                }
                "requestAccessibilityPermission" -> {
                    openAccessibilitySettings()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.i(TAG, "MainActivity created")
    }

    private fun hasOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            )
            startActivityForResult(intent, REQUEST_OVERLAY_PERMISSION)
        }
    }

    private fun isAccessibilityEnabled(): Boolean {
        val service = "$packageName/.KeyInputService"
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabledServices.contains(service)
    }

    private fun openAccessibilitySettings() {
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
        startActivity(intent)
    }

    private fun startOverlayService() {
        if (!hasOverlayPermission()) {
            Log.w(TAG, "No overlay permission!")
            return
        }
        val intent = Intent(this, OverlayService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }

        // 同时启动指针捕获服务
        val pointerIntent = Intent(this, PointerCaptureService::class.java)
        startService(pointerIntent)

        Log.i(TAG, "Overlay service started")
    }

    private fun stopOverlayService() {
        stopService(Intent(this, OverlayService::class.java))
        stopService(Intent(this, PointerCaptureService::class.java))
        Log.i(TAG, "Overlay service stopped")
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_OVERLAY_PERMISSION) {
            // 通知 Flutter 权限状态变化
            methodChannel?.invokeMethod("permissionChanged", hasOverlayPermission())
        }
    }
}
