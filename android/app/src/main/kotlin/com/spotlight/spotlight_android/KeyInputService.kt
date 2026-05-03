package com.spotlight.spotlight_android

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Intent
import android.graphics.Color
import android.util.Log
import android.view.KeyEvent
import android.view.accessibility.AccessibilityEvent

/**
 * 无障碍服务 - 全局拦截按键事件
 * 
 * 翻页笔在 Android 上表现为蓝牙键盘/鼠标，
 * 通过 AccessibilityService 可以全局拦截按键，
 * 即使焦点在其他应用上也能响应。
 * 
 * 按键映射（与 Windows 版一致）：
 * - F5 / 长按上翻页: 激光笔
 * - Ctrl+P: 画笔
 * - Ctrl+E: 橡皮擦
 * - Ctrl+T: 聚光灯
 * - Ctrl+G: 放大镜
 * - B: 黑屏
 * - Escape: 关闭当前工具
 */
class KeyInputService : AccessibilityService() {

    companion object {
        const val TAG = "KeyInputService"
        var instance: KeyInputService? = null
    }

    // 画笔状态
    private var isPenDown = false
    private var penColor = Color.RED
    private var penSize = 4f

    override fun onCreate() {
        super.onCreate()
        instance = this
        Log.i(TAG, "KeyInputService created")
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        Log.i(TAG, "KeyInputService destroyed")
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        val info = AccessibilityServiceInfo().apply {
            // 监听所有事件类型
            eventTypes = AccessibilityEvent.TYPES_ALL_MASK
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            // 请求过滤按键事件
            flags = AccessibilityServiceInfo.FLAG_REQUEST_FILTER_KEY_EVENTS or
                    AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS
            notificationTimeout = 100
        }
        serviceInfo = info
        Log.i(TAG, "AccessibilityService connected, key filtering enabled")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // 不需要处理无障碍事件，只用按键拦截
    }

    override fun onInterrupt() {
        Log.w(TAG, "AccessibilityService interrupted")
    }

    override fun onKeyEvent(event: KeyEvent): Boolean {
        val service = OverlayService.instance ?: return false

        if (event.action == KeyEvent.ACTION_DOWN) {
            return handleKeyDown(event, service)
        } else if (event.action == KeyEvent.ACTION_UP) {
            return handleKeyUp(event, service)
        }
        return false
    }

    private fun handleKeyDown(event: KeyEvent, service: OverlayService): Boolean {
        val keyCode = event.keyCode
        val ctrl = event.isCtrlPressed
        val meta = event.isMetaPressed
        val hasMod = ctrl || meta

        Log.d(TAG, "KeyDown: code=$keyCode, ctrl=$ctrl, meta=$meta")

        // Ctrl/Meta + 字母键 = 工具切换
        if (hasMod) {
            when (keyCode) {
                KeyEvent.KEYCODE_L, KeyEvent.KEYCODE_R -> {
                    service.activateTool(OverlayService.TOOL_LASER)
                    return true
                }
                KeyEvent.KEYCODE_P -> {
                    service.activateTool(OverlayService.TOOL_PEN)
                    return true
                }
                KeyEvent.KEYCODE_E -> {
                    service.activateTool(OverlayService.TOOL_ERASER)
                    return true
                }
                KeyEvent.KEYCODE_T -> {
                    service.activateTool(OverlayService.TOOL_SPOTLIGHT)
                    return true
                }
                KeyEvent.KEYCODE_G -> {
                    service.activateTool(OverlayService.TOOL_MAGNIFIER)
                    return true
                }
            }
        }

        // F5 = 激光笔（很多翻页笔的"演示"键发 F5）
        if (keyCode == KeyEvent.KEYCODE_F5) {
            service.activateTool(OverlayService.TOOL_LASER)
            return true
        }

        // Escape = 关闭工具
        if (keyCode == KeyEvent.KEYCODE_ESCAPE) {
            service.activateTool(OverlayService.TOOL_OFF)
            return true
        }

        // B = 黑屏（工具激活时）
        if (keyCode == KeyEvent.KEYCODE_B && !hasMod && service.getCurrentTool() != OverlayService.TOOL_OFF) {
            service.activateTool(OverlayService.TOOL_BLACKSCREEN)
            return true
        }

        // 画笔模式下，鼠标左键按下 = 开始画
        // 注意：翻页笔的空鼠点击在 Android 上是 KEYCODE_ENTER 或 BUTTON_PRIMARY
        if (keyCode == KeyEvent.KEYCODE_ENTER || keyCode == KeyEvent.KEYCODE_BUTTON_A) {
            val tool = service.getCurrentTool()
            if (tool == OverlayService.TOOL_PEN) {
                isPenDown = true
                service.startStroke(service.getCursorX(), service.getCursorY(), penColor, penSize)
                return true
            } else if (tool == OverlayService.TOOL_ERASER) {
                isPenDown = true
                service.eraseAt(service.getCursorX(), service.getCursorY())
                return true
            }
        }

        return false
    }

    private fun handleKeyUp(event: KeyEvent, service: OverlayService): Boolean {
        if ((event.keyCode == KeyEvent.KEYCODE_ENTER || event.keyCode == KeyEvent.KEYCODE_BUTTON_A) && isPenDown) {
            isPenDown = false
            service.endStroke()
            return true
        }
        return false
    }

    /**
     * 由 PointerTrackingView 或 MotionEvent 回调调用
     * 更新光标位置
     */
    fun onCursorMoved(x: Float, y: Float) {
        val service = OverlayService.instance ?: return
        service.updateCursor(x, y)

        // 如果正在画笔画，添加点
        if (isPenDown && service.getCurrentTool() == OverlayService.TOOL_PEN) {
            service.addStrokePoint(x, y)
        } else if (isPenDown && service.getCurrentTool() == OverlayService.TOOL_ERASER) {
            service.eraseAt(x, y)
        }
    }
}
