package com.spotlight.spotlight_android

import android.app.*
import android.content.Context
import android.content.Intent
import android.graphics.*
import android.os.Build
import android.os.IBinder
import android.util.Log
import android.view.*
import android.view.WindowManager.LayoutParams
import androidx.core.app.NotificationCompat

/**
 * 悬浮窗 Overlay 服务
 * 在所有应用上方绘制激光笔/聚光灯/画笔效果
 * 监听翻页笔的鼠标移动和按键事件
 */
class OverlayService : Service() {

    companion object {
        const val TAG = "OverlayService"
        const val CHANNEL_ID = "spotlight_overlay"
        const val NOTIFICATION_ID = 1001

        // 工具类型
        const val TOOL_OFF = 0
        const val TOOL_LASER = 1
        const val TOOL_PEN = 2
        const val TOOL_ERASER = 3
        const val TOOL_SPOTLIGHT = 4
        const val TOOL_MAGNIFIER = 5
        const val TOOL_BLACKSCREEN = 6

        var instance: OverlayService? = null
    }

    private var windowManager: WindowManager? = null
    private var overlayView: OverlayView? = null
    private var currentTool = TOOL_OFF
    private var cursorX = 0f
    private var cursorY = 0f
    private var screenWidth = 1920
    private var screenHeight = 1080

    override fun onCreate() {
        super.onCreate()
        instance = this
        Log.i(TAG, "OverlayService created")
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
        setupOverlay()
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        removeOverlay()
        Log.i(TAG, "OverlayService destroyed")
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        intent?.let {
            when (it.getStringExtra("action")) {
                "activate_tool" -> {
                    val tool = it.getIntExtra("tool", TOOL_OFF)
                    activateTool(tool)
                }
                "stop" -> {
                    stopSelf()
                }
            }
        }
        return START_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "SpotlightTool Overlay",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "演示辅助工具悬浮窗"
                setShowBadge(false)
            }
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val stopIntent = Intent(this, OverlayService::class.java).apply {
            putExtra("action", "stop")
        }
        val stopPending = PendingIntent.getService(
            this, 0, stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("SpotlightTool 运行中")
            .setContentText("翻页笔就绪，等待操作")
            .setSmallIcon(android.R.drawable.ic_menu_compass)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "停止", stopPending)
            .setOngoing(true)
            .build()
    }

    private fun setupOverlay() {
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager

        // 获取屏幕尺寸
        val display = windowManager!!.defaultDisplay
        val size = Point()
        display.getRealSize(size)
        screenWidth = size.x
        screenHeight = size.y
        cursorX = screenWidth / 2f
        cursorY = screenHeight / 2f

        // 创建 overlay view
        overlayView = OverlayView(this)

        val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            LayoutParams.TYPE_SYSTEM_OVERLAY
        }

        val params = LayoutParams(
            LayoutParams.MATCH_PARENT,
            LayoutParams.MATCH_PARENT,
            layoutType,
            // 关键 flags：
            // NOT_FOCUSABLE - 不抢焦点，按键事件还是传给底层应用
            // NOT_TOUCHABLE - 不拦截触摸，鼠标点击穿透
            // LAYOUT_IN_SCREEN - 全屏包含状态栏
            LayoutParams.FLAG_NOT_FOCUSABLE or
                LayoutParams.FLAG_NOT_TOUCHABLE or
                LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        )

        windowManager!!.addView(overlayView, params)
        Log.i(TAG, "Overlay view added, screen: ${screenWidth}x${screenHeight}")
    }

    private fun removeOverlay() {
        overlayView?.let {
            windowManager?.removeView(it)
            overlayView = null
        }
    }

    fun activateTool(tool: Int) {
        if (tool == currentTool && tool != TOOL_OFF) {
            // 再次按同一个工具 = 关闭
            currentTool = TOOL_OFF
        } else {
            currentTool = tool
        }
        overlayView?.invalidate()
        Log.i(TAG, "Tool activated: $currentTool")
    }

    fun updateCursor(x: Float, y: Float) {
        cursorX = x.coerceIn(0f, screenWidth.toFloat())
        cursorY = y.coerceIn(0f, screenHeight.toFloat())
        if (currentTool != TOOL_OFF) {
            overlayView?.invalidate()
        }
    }

    fun getCurrentTool() = currentTool
    fun getCursorX() = cursorX
    fun getCursorY() = cursorY
    fun getScreenW() = screenWidth
    fun getScreenH() = screenHeight

    // 画笔笔画数据
    private val strokes = mutableListOf<StrokeData>()
    private var currentStroke: StrokeData? = null

    fun getStrokes(): List<StrokeData> = strokes
    fun getCurrentStroke(): StrokeData? = currentStroke

    fun startStroke(x: Float, y: Float, color: Int, size: Float) {
        currentStroke = StrokeData(color, size).apply { points.add(PointF(x, y)) }
        overlayView?.invalidate()
    }

    fun addStrokePoint(x: Float, y: Float) {
        currentStroke?.points?.add(PointF(x, y))
        overlayView?.invalidate()
    }

    fun endStroke() {
        currentStroke?.let {
            if (it.points.isNotEmpty()) strokes.add(it)
        }
        currentStroke = null
        overlayView?.invalidate()
    }

    fun clearStrokes() {
        strokes.clear()
        currentStroke = null
        overlayView?.invalidate()
    }

    fun eraseAt(x: Float, y: Float) {
        val hitRadius = 20f
        strokes.removeAll { stroke ->
            stroke.points.any { p ->
                val dx = p.x - x
                val dy = p.y - y
                dx * dx + dy * dy <= (hitRadius + stroke.strokeSize / 2) * (hitRadius + stroke.strokeSize / 2)
            }
        }
        overlayView?.invalidate()
    }
}

data class StrokeData(
    val color: Int,
    val strokeSize: Float,
    val points: MutableList<PointF> = mutableListOf()
)
