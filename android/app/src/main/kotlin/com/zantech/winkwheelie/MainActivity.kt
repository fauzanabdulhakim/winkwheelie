package com.zantech.winkwheelie

import android.Manifest
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Activity utama Flutter dengan Native Bridge ke CameraX + MediaPipe Face Landmarker.
 *
 * Menggunakan [FlutterFragmentActivity] agar menyediakan [androidx.lifecycle.LifecycleOwner]
 * untuk pengikatan siklus hidup CameraX yang aman.
 */
class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CONTROL_CHANNEL = "com.zantech.winkwheelie/vision_control"
        private const val EVENTS_CHANNEL = "com.zantech.winkwheelie/vision_events"
        private const val CAMERA_PERMISSION_REQUEST_CODE = 4012
    }

    private var visionManager: FaceBlinkVisionManager? = null
    private var pendingStartResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val manager = FaceBlinkVisionManager(
            context = this,
            lifecycleOwner = this,
            textureRegistry = flutterEngine.renderer,
        )
        visionManager = manager

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENTS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    manager.setEventSink(events)
                }

                override fun onCancel(arguments: Any?) {
                    manager.setEventSink(null)
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONTROL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startTracking" -> handleStartTracking(result)
                    "stopTracking" -> {
                        manager.stopTracking()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleStartTracking(result: MethodChannel.Result) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CAMERA
        ) == PackageManager.PERMISSION_GRANTED

        if (granted) {
            startVisionSession(result)
            return
        }

        pendingStartResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.CAMERA),
            CAMERA_PERMISSION_REQUEST_CODE
        )
    }

    private fun startVisionSession(result: MethodChannel.Result) {
        val manager = visionManager
        if (manager == null) {
            result.error("UNAVAILABLE", "Vision manager belum siap.", null)
            return
        }
        manager.startTracking(
            onSuccess = { payload -> result.success(payload) },
            onError = { code, message -> result.error(code, message, null) }
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != CAMERA_PERMISSION_REQUEST_CODE) {
            return
        }

        val pending = pendingStartResult ?: return
        pendingStartResult = null

        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED

        if (granted) {
            startVisionSession(pending)
        } else {
            pending.success(
                mapOf(
                    "state" to "permissionDenied",
                    "message" to "Izin kamera ditolak. Anda tetap dapat bermain dengan mode ketuk layar.",
                )
            )
        }
    }

    override fun onDestroy() {
        visionManager?.dispose()
        visionManager = null
        super.onDestroy()
    }
}
