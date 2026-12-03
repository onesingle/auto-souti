package com.example.auto_souti

import android.app.Activity
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import com.example.auto_souti.services.OverlayService
import com.example.auto_souti.services.ScreenCaptureService
import org.json.JSONObject

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.auto_souti/channel"
    private val EVENT_CHANNEL = "com.example.auto_souti/ocr_events"
    private val OVERLAY_PERMISSION_REQUEST_CODE = 1001
    private val MEDIA_PROJECTION_REQUEST_CODE = 1002
    private var eventSink: EventChannel.EventSink? = null
    private var pendingScreenCapture: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startScreenCapture" -> {
                    if (pendingScreenCapture != null) {
                        result.error("CAPTURE_PENDING", "正在等待录屏授权", null)
                    } else {
                        pendingScreenCapture = result
                        try {
                            val projectionManager = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                            startActivityForResult(projectionManager.createScreenCaptureIntent(), MEDIA_PROJECTION_REQUEST_CODE)
                        } catch (error: Exception) {
                            pendingScreenCapture = null
                            result.error("CAPTURE_FAILED", error.message, null)
                        }
                    }
                }
                "stopScreenCapture" -> {
                    stopScreenCaptureService()
                    result.success(null)
                }
                "showOverlay" -> {
                    val opacity = call.argument<Number>("opacity")?.toFloat() ?: 0.45f
                    val size = call.argument<String>("size") ?: "中等"
                    val rememberPosition = call.argument<Boolean>("rememberPosition") ?: true
                    val display = JSONObject(call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()).toString()
                    showOverlayService(opacity, size, rememberPosition, display)
                    result.success(null)
                }
                "updateOverlayDisplaySettings" -> {
                    val display = JSONObject(call.arguments as? Map<*, *> ?: emptyMap<Any, Any>())
                    OverlayService.instance?.updateDisplaySettings(display)
                    result.success(null)
                }
                "updateOverlayOpacity" -> {
                    val opacity = call.argument<Number>("opacity")?.toFloat() ?: 0.45f
                    OverlayService.instance?.updateOpacity(opacity)
                    result.success(null)
                }
                "hideOverlay" -> {
                    hideOverlayService()
                    result.success(null)
                }
                "updateOverlayContent" -> {
                    val question = call.argument<String>("question") ?: ""
                    val answer = call.argument<String>("answer") ?: ""
                    val source = call.argument<String>("source") ?: ""
                    updateOverlayContent(question, answer, source)
                    result.success(null)
                }
                "checkOverlayPermission" -> {
                    result.success(checkOverlayPermission())
                }
                "requestOverlayPermission" -> {
                    requestOverlayPermission()
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    ScreenCaptureService.onOcrResult = ::sendOcrResult
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    ScreenCaptureService.onOcrResult = null
                }
            }
        )
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == MEDIA_PROJECTION_REQUEST_CODE) {
            val pendingResult = pendingScreenCapture ?: return
            pendingScreenCapture = null
            if (resultCode != Activity.RESULT_OK || data == null) {
                pendingResult.success(false)
                return
            }
            try {
                startScreenCaptureService(resultCode, data)
                pendingResult.success(true)
            } catch (error: Exception) {
                pendingResult.error("CAPTURE_FAILED", error.message, null)
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ScreenCaptureService.onOcrResult = null
        eventSink = null
        pendingScreenCapture?.success(false)
        pendingScreenCapture = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun startScreenCaptureService(resultCode: Int, resultData: Intent) {
        val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
            action = ScreenCaptureService.ACTION_START
            putExtra(ScreenCaptureService.EXTRA_RESULT_CODE, resultCode)
            putExtra(ScreenCaptureService.EXTRA_RESULT_DATA, resultData)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(serviceIntent)
        } else {
            startService(serviceIntent)
        }
    }

    private fun stopScreenCaptureService() {
        // onDestroy releases capture resources. Do not create a new service
        // just to stop it when an exit or a delayed authorization cleans up.
        stopService(Intent(this, ScreenCaptureService::class.java))
    }

    private fun showOverlayService(opacity: Float, size: String, rememberPosition: Boolean, display: String) {
        if (checkOverlayPermission()) {
            val serviceIntent = Intent(this, OverlayService::class.java).apply {
                putExtra(OverlayService.EXTRA_OPACITY, opacity)
                putExtra(OverlayService.EXTRA_SIZE, size)
                putExtra(OverlayService.EXTRA_REMEMBER_GEOMETRY, rememberPosition)
                putExtra(OverlayService.EXTRA_DISPLAY_SETTINGS, display)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }
        } else {
            requestOverlayPermission()
        }
    }

    private fun hideOverlayService() {
        val serviceIntent = Intent(this, OverlayService::class.java)
        stopService(serviceIntent)
    }

    private fun updateOverlayContent(question: String, answer: String, source: String) {
        OverlayService.instance?.updateContent(question, answer, source)
    }

    private fun checkOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            )
            startActivityForResult(intent, OVERLAY_PERMISSION_REQUEST_CODE)
        }
    }

    fun sendOcrResult(text: String) {
        runOnUiThread {
            eventSink?.success(text)
        }
    }
}
