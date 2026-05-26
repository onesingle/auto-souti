package com.example.auto_souti.services

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.view.*
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.example.auto_souti.MainActivity
import com.example.auto_souti.R

class OverlayService : Service() {
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var isExpanded = false

    companion object {
        var instance: OverlayService? = null
        private const val NOTIFICATION_ID = 2
        private const val CHANNEL_ID = "overlay_service"

        var overlayX = 0
        var overlayY = 100
        var overlayWidth = WindowManager.LayoutParams.WRAP_CONTENT
        var overlayHeight = WindowManager.LayoutParams.WRAP_CONTENT
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, createNotification())
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createOverlay()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "悬浮窗服务",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "悬浮窗服务通知"
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun createNotification(): Notification {
        val intent = Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setContentTitle("录屏搜题")
            .setContentText("悬浮窗运行中")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(pendingIntent)
            .build()
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun createOverlay() {
        val inflater = LayoutInflater.from(this)
        overlayView = inflater.inflate(R.layout.overlay_layout, null)

        val params = WindowManager.LayoutParams(
            overlayWidth,
            overlayHeight,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = overlayX
            y = overlayY
        }

        var initialX = 0
        var initialY = 0
        var initialTouchX = 0f
        var initialTouchY = 0f

        overlayView?.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    initialX = params.x
                    initialY = params.y
                    initialTouchX = event.rawX
                    initialTouchY = event.rawY
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    params.x = initialX + (event.rawX - initialTouchX).toInt()
                    params.y = initialY + (event.rawY - initialTouchY).toInt()
                    windowManager?.updateViewLayout(overlayView, params)
                    overlayX = params.x
                    overlayY = params.y
                    true
                }
                else -> false
            }
        }

        val expandButton = overlayView?.findViewById<Button>(R.id.expand_button)
        expandButton?.setOnClickListener {
            toggleExpand()
        }

        val closeButton = overlayView?.findViewById<Button>(R.id.close_button)
        closeButton?.setOnClickListener {
            stopSelf()
        }

        windowManager?.addView(overlayView, params)
    }

    private fun toggleExpand() {
        isExpanded = !isExpanded
        val contentLayout = overlayView?.findViewById<LinearLayout>(R.id.content_layout)
        contentLayout?.visibility = if (isExpanded) View.VISIBLE else View.GONE
    }

    fun updateContent(question: String, answer: String, source: String) {
        overlayView?.post {
            val questionText = overlayView?.findViewById<TextView>(R.id.question_text)
            val answerText = overlayView?.findViewById<TextView>(R.id.answer_text)
            val sourceText = overlayView?.findViewById<TextView>(R.id.source_text)

            questionText?.text = "题目: $question"
            answerText?.text = "答案: $answer"
            sourceText?.text = "来源: $source"

            if (!isExpanded) {
                toggleExpand()
            }
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        overlayView?.let { windowManager?.removeView(it) }
        instance = null
    }
}
