package com.example.auto_souti.services

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.res.Configuration
import android.graphics.PixelFormat
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.view.*
import android.widget.Button
import android.widget.TextView
import com.example.auto_souti.MainActivity
import com.example.auto_souti.R
import org.json.JSONObject

class OverlayService : Service() {
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var isExpanded = false
    private var hasReceivedContent = false
    private var windowParams: WindowManager.LayoutParams? = null
    private var expandedWidth = 0
    private var expandedHeight = 0
    private var rememberGeometry = false
    private var sizePreset = "中等"
    private var configuredWidthDp = 0f
    private var backgroundColor = Color.WHITE
    private var backgroundOpacity = 0.45f
    private var hideMinimizeButton = false
    private val geometryPrefs by lazy { getSharedPreferences("overlay_geometry", MODE_PRIVATE) }

    companion object {
        var instance: OverlayService? = null
        private const val NOTIFICATION_ID = 2
        private const val CHANNEL_ID = "overlay_service"
        const val EXTRA_OPACITY = "overlay_opacity"
        const val EXTRA_SIZE = "overlay_size"
        const val EXTRA_REMEMBER_GEOMETRY = "remember_geometry"
        const val EXTRA_DISPLAY_SETTINGS = "display_settings"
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

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val display = JSONObject(intent?.getStringExtra(EXTRA_DISPLAY_SETTINGS) ?: "{}")
        backgroundOpacity = intent?.getFloatExtra(EXTRA_OPACITY, 0.45f) ?: 0.45f
        sizePreset = intent?.getStringExtra(EXTRA_SIZE) ?: "中等"
        rememberGeometry = intent?.getBooleanExtra(EXTRA_REMEMBER_GEOMETRY, true) ?: true
        val (widthDp, heightDp) = when (sizePreset) {
            "小" -> 220 to 200
            "大" -> 340 to 400
            else -> 280 to 280
        }
        val restoreSize = rememberGeometry && geometryPrefs.getString("preset", "") == sizePreset
        val requestedWidth = display.optDouble("widthDp", widthDp.toDouble()).toFloat()
        configuredWidthDp = if (requestedWidth.isFinite()) requestedWidth.coerceIn(180f, 600f) else widthDp.toFloat()
        val restoreWidth = restoreSize && geometryPrefs.getFloat("configured_width_dp", configuredWidthDp) == configuredWidthDp
        expandedWidth = dp(if (restoreWidth) geometryPrefs.getFloat("width_dp", configuredWidthDp) else configuredWidthDp)
        expandedHeight = dp(if (restoreSize) geometryPrefs.getFloat("height_dp", heightDp.toFloat()) else heightDp.toFloat())
        windowParams?.apply {
            x = if (rememberGeometry) geometryPrefs.getInt("x", 0) else 0
            y = if (rememberGeometry) geometryPrefs.getInt("y", dp(40)) else dp(40)
        }
        updateDisplaySettings(display)
        applyWindowGeometry()
        return START_NOT_STICKY
    }

    private fun dp(value: Int): Int = dp(value.toFloat())
    private fun dp(value: Float): Int = (value * resources.displayMetrics.density).toInt()

    private fun screenSize(): Pair<Int, Int> {
        val manager = windowManager ?: return resources.displayMetrics.let { it.widthPixels to it.heightPixels }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val metrics = manager.currentWindowMetrics
            val insets = metrics.windowInsets.getInsetsIgnoringVisibility(
                WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout()
            )
            return (metrics.bounds.width() - insets.left - insets.right).coerceAtLeast(1) to
                (metrics.bounds.height() - insets.top - insets.bottom).coerceAtLeast(1)
        }
        val metrics = android.util.DisplayMetrics()
        @Suppress("DEPRECATION")
        manager.defaultDisplay.getMetrics(metrics)
        return metrics.widthPixels.coerceAtLeast(1) to metrics.heightPixels.coerceAtLeast(1)
    }

    private fun applyWindowGeometry() {
        val params = windowParams ?: return
        val view = overlayView ?: return
        val (screenWidth, screenHeight) = screenSize()
        expandedWidth = expandedWidth.coerceAtLeast(dp(180)).coerceAtMost(screenWidth)
        expandedHeight = expandedHeight.coerceAtLeast(dp(180)).coerceAtMost(screenHeight)
        params.width = if (isExpanded) expandedWidth else dp(112).coerceAtMost(screenWidth)
        params.height = if (isExpanded) expandedHeight else dp(56).coerceAtMost(screenHeight)
        params.x = params.x.coerceIn(0, (screenWidth - params.width).coerceAtLeast(0))
        params.y = params.y.coerceIn(0, (screenHeight - params.height).coerceAtLeast(0))
        if (view.isAttachedToWindow) windowManager?.updateViewLayout(view, params)
    }

    private fun saveGeometry() {
        if (!rememberGeometry) return
        val params = windowParams ?: return
        val density = resources.displayMetrics.density
        geometryPrefs.edit()
            .putString("preset", sizePreset)
            .putFloat("configured_width_dp", configuredWidthDp)
            .putFloat("width_dp", expandedWidth / density)
            .putFloat("height_dp", expandedHeight / density)
            .putInt("x", params.x)
            .putInt("y", params.y)
            .apply()
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        applyWindowGeometry()
    }

    fun updateOpacity(opacity: Float) {
        val safeOpacity = if (opacity.isFinite()) opacity.coerceIn(0.1f, 0.9f) else 0.45f
        backgroundOpacity = safeOpacity
        // Only fade the background; answer text and controls stay readable.
        overlayView?.background = GradientDrawable().apply {
            cornerRadius = 8f * resources.displayMetrics.density
            setColor(Color.argb((safeOpacity * 255).toInt(),
                Color.red(backgroundColor), Color.green(backgroundColor), Color.blue(backgroundColor)))
        }
    }

    fun updateDisplaySettings(settings: JSONObject) {
        backgroundColor = settings.optLong("backgroundColor", Color.WHITE.toLong()).toInt()
        val fontColor = settings.optLong("fontColor", Color.BLACK.toLong()).toInt()
        val highlightColor = settings.optLong("highlightColor", 0xFF4CAF50L).toInt()
        for (id in intArrayOf(R.id.question_text, R.id.source_text, R.id.drag_label, R.id.close_button, R.id.resize_handle)) {
            overlayView?.findViewById<TextView>(id)?.setTextColor(fontColor)
        }
        overlayView?.findViewById<TextView>(R.id.answer_text)?.setTextColor(highlightColor)
        overlayView?.findViewById<View>(R.id.smart_search_divider)?.apply {
            visibility = if (settings.optBoolean("showSmartSearchDivider", true)) View.VISIBLE else View.GONE
            setBackgroundColor(Color.argb(90, Color.red(fontColor), Color.green(fontColor), Color.blue(fontColor)))
        }
        hideMinimizeButton = settings.optBoolean("hideMinimizeButton", false)
        overlayView?.findViewById<View>(R.id.expand_button)?.visibility =
            if (hideMinimizeButton) View.GONE else View.VISIBLE
        if (hideMinimizeButton && !isExpanded) toggleExpand()
        if (settings.optBoolean("applyWidth", false)) {
            val width = settings.optDouble("widthDp", 0.0).toFloat()
            if (width.isFinite() && width > 0) {
                configuredWidthDp = width.coerceIn(180f, 600f)
                expandedWidth = dp(configuredWidthDp)
                applyWindowGeometry()
                saveGeometry()
            }
        }
        updateOpacity(backgroundOpacity)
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
            dp(112),
            dp(56),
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
            x = 0
            y = dp(40)
        }
        windowParams = params
        expandedWidth = dp(280)
        expandedHeight = dp(280)

        var initialX = 0
        var initialY = 0
        var initialTouchX = 0f
        var initialTouchY = 0f

        overlayView?.findViewById<View>(R.id.drag_handle)?.setOnTouchListener { _, event ->
            when (event.actionMasked) {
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
                    applyWindowGeometry()
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    saveGeometry()
                    true
                }
                else -> false
            }
        }

        var resizeWidth = 0
        var resizeHeight = 0
        var resizeTouchX = 0f
        var resizeTouchY = 0f
        overlayView?.findViewById<View>(R.id.resize_handle)?.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    resizeWidth = expandedWidth
                    resizeHeight = expandedHeight
                    resizeTouchX = event.rawX
                    resizeTouchY = event.rawY
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val (screenWidth, screenHeight) = screenSize()
                    expandedWidth = (resizeWidth + (event.rawX - resizeTouchX).toInt())
                        .coerceAtLeast(dp(180)).coerceAtMost(screenWidth - params.x)
                    expandedHeight = (resizeHeight + (event.rawY - resizeTouchY).toInt())
                        .coerceAtLeast(dp(180)).coerceAtMost(screenHeight - params.y)
                    applyWindowGeometry()
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    saveGeometry()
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
        if (hideMinimizeButton && isExpanded) return
        isExpanded = !isExpanded
        val visibility = if (isExpanded) View.VISIBLE else View.GONE
        overlayView?.findViewById<View>(R.id.content_scroll)?.visibility = visibility
        overlayView?.findViewById<View>(R.id.resize_handle)?.visibility = visibility
        applyWindowGeometry()
    }

    fun updateContent(question: String, answer: String, source: String) {
        overlayView?.post {
            val questionText = overlayView?.findViewById<TextView>(R.id.question_text)
            val answerText = overlayView?.findViewById<TextView>(R.id.answer_text)
            val sourceText = overlayView?.findViewById<TextView>(R.id.source_text)

            questionText?.text = "题目: $question"
            answerText?.text = "答案: $answer"
            sourceText?.text = "来源: $source"

            if (!hasReceivedContent) {
                hasReceivedContent = true
                if (!isExpanded) toggleExpand()
            }
        }
    }

    override fun onDestroy() {
        saveGeometry()
        overlayView?.let { windowManager?.removeView(it) }
        overlayView = null
        windowParams = null
        instance = null
        super.onDestroy()
    }
}
