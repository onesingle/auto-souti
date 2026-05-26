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

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.auto_souti/channel"
    private val EVENT_CHANNEL = "com.example.auto_souti/ocr_events"
    private val OVERLAY_PERMISSION_REQUEST_CODE = 1001
    private val MEDIA_PROJECTION_REQUEST_CODE = 1002
    private var eventSink: EventChannel.EventSink? = null
    private var pendingScreenCapture = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startScreenCapture" -> {
                    pendingScreenCapture = true
                    val projectionManager = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                    startActivityForResult(projectionManager.createScreenCaptureIntent(), MEDIA_PROJECTION_REQUEST_CODE)
                    result.success(true)
                }
                "stopScreenCapture" -> {
                    stopScreenCaptureService()
                    result.success(null)
                }
                "showOverlay" -> {
                    showOverlayService()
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
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            }
        )
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == MEDIA_PROJECTION_REQUEST_CODE && pendingScreenCapture) {
            pendingScreenCapture = false
            if (resultCode == Activity.RESULT_OK && data != null) {
                startScreenCaptureService(resultCode, data)
            }
        }
        if (requestCode == OVERLAY_PERMISSION_REQUEST_CODE) {
            if (checkOverlayPermission()) {
                showOverlayService()
            }
        }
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
        val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
            action = ScreenCaptureService.ACTION_STOP
        }
        startService(serviceIntent)
    }

    private fun showOverlayService() {
        if (checkOverlayPermission()) {
            val serviceIntent = Intent(this, OverlayService::class.java)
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
