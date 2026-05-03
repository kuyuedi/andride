package com.spotlight.spotlight_android

import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.util.Log
import android.view.*

/**
 * 鼠标指针捕获服务
 * 
 * 创建一个透明的全屏悬浮窗来捕获鼠标移动事件（hover）。
 * 翻页笔的空鼠功能在 Android 上产生的是鼠标 hover 事件，
 * 通过这个透明层来获取坐标，然后传递给 OverlayService。
 * 
 * 注意：这个窗口需要能接收 hover 事件但不拦截点击。
 * 使用 FLAG_NOT_TOUCH_MODAL 让点击穿透，但保留 hover 监听。
 */
class PointerCaptureService : Service() {

    companion object {
        const val TAG = "PointerCapture"
        var instance: PointerCaptureService? = null
    }

    private var windowManager: WindowManager? = null
    private var captureView: View? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        setupCaptureView()
        Log.i(TAG, "PointerCaptureService created")
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        removeCaptureView()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun setupCaptureView() {
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager

        captureView = object : View(this) {
            override fun onGenericMotionEvent(event: MotionEvent): Boolean {
                // 捕获鼠标移动（hover）事件
                if (event.source and InputDevice.SOURCE_MOUSE != 0 ||
                    event.source and InputDevice.SOURCE_TOUCHPAD != 0) {
                    
                    when (event.actionMasked) {
                        MotionEvent.ACTION_HOVER_MOVE,
                        MotionEvent.ACTION_HOVER_ENTER -> {
                            val x = event.rawX
                            val y = event.rawY
                            OverlayService.instance?.updateCursor(x, y)
                            KeyInputService.instance?.onCursorMoved(x, y)
                            return true
                        }
                        MotionEvent.ACTION_MOVE -> {
                            val x = event.rawX
                            val y = event.rawY
                            OverlayService.instance?.updateCursor(x, y)
                            KeyInputService.instance?.onCursorMoved(x, y)
                            return true
                        }
                    }
                }
                return super.onGenericMotionEvent(event)
            }

            override fun onHoverEvent(event: MotionEvent): Boolean {
                val x = event.rawX
                val y = event.rawY
                OverlayService.instance?.updateCursor(x, y)
                KeyInputService.instance?.onCursorMoved(x, y)
                return true
            }
        }

        val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_SYSTEM_OVERLAY
        }

        // 这个窗口的关键：
        // - 全屏透明
        // - NOT_TOUCH_MODAL: 不拦截触摸/点击，让它们穿透到底层
        // - 但能接收 hover 事件（鼠标移动）
        // - WATCH_OUTSIDE_TOUCH: 监听窗口外的触摸
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )

        // 设置为完全透明，不影响显示
        captureView!!.alpha = 0.01f  // 几乎不可见但能接收事件

        windowManager!!.addView(captureView, params)
        Log.i(TAG, "Capture view added")
    }

    private fun removeCaptureView() {
        captureView?.let {
            windowManager?.removeView(it)
            captureView = null
        }
    }
}
