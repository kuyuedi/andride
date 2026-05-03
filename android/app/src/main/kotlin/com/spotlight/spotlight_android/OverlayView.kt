package com.spotlight.spotlight_android

import android.content.Context
import android.graphics.*
import android.view.View

/**
 * 悬浮窗绘制 View
 * 在透明背景上绘制激光笔、聚光灯、画笔等效果
 */
class OverlayView(context: Context) : View(context) {

    private val laserPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.FILL
    }

    private val laserGlowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.FILL
    }

    private val spotlightDimPaint = Paint().apply {
        color = Color.argb(180, 0, 0, 0)
        style = Paint.Style.FILL
    }

    private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }

    private val blackPaint = Paint().apply {
        color = Color.BLACK
        style = Paint.Style.FILL
    }

    // 激光笔参数
    private val laserRadius = 12f
    private val laserColor = Color.RED

    // 聚光灯参数
    private val spotlightRadius = 150f

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)

        val service = OverlayService.instance ?: return
        val tool = service.getCurrentTool()
        val cx = service.getCursorX()
        val cy = service.getCursorY()

        when (tool) {
            OverlayService.TOOL_OFF -> {
                // 只画已有笔画（如果有的话）
                drawStrokes(canvas, service)
            }
            OverlayService.TOOL_LASER -> {
                drawStrokes(canvas, service)
                drawLaser(canvas, cx, cy)
            }
            OverlayService.TOOL_PEN, OverlayService.TOOL_ERASER -> {
                drawStrokes(canvas, service)
                drawCursor(canvas, cx, cy, tool)
            }
            OverlayService.TOOL_SPOTLIGHT -> {
                drawSpotlight(canvas, cx, cy)
                drawStrokes(canvas, service)
            }
            OverlayService.TOOL_BLACKSCREEN -> {
                canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), blackPaint)
            }
        }
    }

    private fun drawLaser(canvas: Canvas, x: Float, y: Float) {
        // 外发光
        laserGlowPaint.shader = RadialGradient(
            x, y, laserRadius * 3,
            intArrayOf(
                Color.argb(80, 255, 0, 0),
                Color.argb(30, 255, 0, 0),
                Color.TRANSPARENT
            ),
            floatArrayOf(0f, 0.5f, 1f),
            Shader.TileMode.CLAMP
        )
        canvas.drawCircle(x, y, laserRadius * 3, laserGlowPaint)

        // 内核
        laserPaint.shader = RadialGradient(
            x, y, laserRadius,
            intArrayOf(
                Color.WHITE,
                laserColor,
                Color.argb(200, 255, 0, 0)
            ),
            floatArrayOf(0f, 0.4f, 1f),
            Shader.TileMode.CLAMP
        )
        canvas.drawCircle(x, y, laserRadius, laserPaint)
    }

    private fun drawSpotlight(canvas: Canvas, x: Float, y: Float) {
        // 画全屏半透明黑色，中间挖一个圆形亮区
        val saved = canvas.saveLayer(0f, 0f, width.toFloat(), height.toFloat(), null)

        // 先画全屏暗色
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), spotlightDimPaint)

        // 用 CLEAR 模式挖出圆形
        val clearPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            xfermode = PorterDuffXfermode(PorterDuff.Mode.CLEAR)
        }

        // 带羽化边缘的聚光灯
        val gradient = RadialGradient(
            x, y, spotlightRadius,
            intArrayOf(Color.BLACK, Color.BLACK, Color.TRANSPARENT),
            floatArrayOf(0f, 0.7f, 1f),
            Shader.TileMode.CLAMP
        )
        clearPaint.shader = gradient
        canvas.drawCircle(x, y, spotlightRadius, clearPaint)

        canvas.restoreToCount(saved)
    }

    private fun drawStrokes(canvas: Canvas, service: OverlayService) {
        // 画已完成的笔画
        for (stroke in service.getStrokes()) {
            drawSingleStroke(canvas, stroke)
        }
        // 画当前正在画的笔画
        service.getCurrentStroke()?.let { drawSingleStroke(canvas, it) }
    }

    private fun drawSingleStroke(canvas: Canvas, stroke: StrokeData) {
        if (stroke.points.size < 2) {
            // 单点画一个圆
            if (stroke.points.size == 1) {
                val p = stroke.points[0]
                val dotPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = stroke.color
                    style = Paint.Style.FILL
                }
                canvas.drawCircle(p.x, p.y, stroke.strokeSize / 2, dotPaint)
            }
            return
        }

        strokePaint.color = stroke.color
        strokePaint.strokeWidth = stroke.strokeSize

        val path = Path()
        path.moveTo(stroke.points[0].x, stroke.points[0].y)
        for (i in 1 until stroke.points.size) {
            // 使用二次贝塞尔曲线平滑
            val prev = stroke.points[i - 1]
            val curr = stroke.points[i]
            val midX = (prev.x + curr.x) / 2
            val midY = (prev.y + curr.y) / 2
            path.quadTo(prev.x, prev.y, midX, midY)
        }
        // 最后一段
        val last = stroke.points.last()
        path.lineTo(last.x, last.y)

        canvas.drawPath(path, strokePaint)
    }

    private fun drawCursor(canvas: Canvas, x: Float, y: Float, tool: Int) {
        val cursorPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2f
            color = if (tool == OverlayService.TOOL_PEN) Color.RED else Color.WHITE
        }
        val radius = if (tool == OverlayService.TOOL_PEN) 6f else 14f
        canvas.drawCircle(x, y, radius, cursorPaint)

        // 十字线
        val crossSize = radius + 4
        canvas.drawLine(x - crossSize, y, x + crossSize, y, cursorPaint)
        canvas.drawLine(x, y - crossSize, x, y + crossSize, cursorPaint)
    }
}
