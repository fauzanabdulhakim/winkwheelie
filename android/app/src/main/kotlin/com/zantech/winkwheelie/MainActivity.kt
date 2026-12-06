package com.zantech.winkwheelie

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Activity utama Flutter dengan Native Bridge ke CameraX + MediaPipe Face Landmarker.
 *
 * Menggunakan [FlutterFragmentActivity] agar menyediakan [androidx.lifecycle.LifecycleOwner]
 * untuk pengikatan siklus hidup CameraX yang aman serta mendukung tampilan edge-to-edge Android 15/16.
 */
class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CONTROL_CHANNEL = "com.zantech.winkwheelie/vision_control"
        private const val EVENTS_CHANNEL = "com.zantech.winkwheelie/vision_events"
        private const val CAMERA_PERMISSION_REQUEST_CODE = 4012
    }

    private var visionManager: FaceBlinkVisionManager? = null
    private val pendingStartResults = mutableListOf<MethodChannel.Result>()
    private var isRequestingCameraPermission = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Aktifkan tampilan edge-to-edge secara konsisten dari Android 9 hingga Android 16 (API 36)
        WindowCompat.setDecorFitsSystemWindows(window, false)
    }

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
                    "openAppSettings" -> {
                        openApplicationSettings()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        // Perbarui rotasi target CameraX agar preview & deteksi tetap tepat pada landscape/tablet
        visionManager?.updateDisplayRotation()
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

        // Antrekan permintaan agar tidak menimpa MethodChannel.Result jika terpanggil ganda
        pendingStartResults.add(result)
        if (isRequestingCameraPermission) {
            return
        }

        isRequestingCameraPermission = true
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

    private fun openApplicationSettings() {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null)
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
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

        isRequestingCameraPermission = false
        if (pendingStartResults.isEmpty()) {
            return
        }

        val pendingBatch = pendingStartResults.toList()
        pendingStartResults.clear()

        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED

        if (granted) {
            // Mulai satu sesi vision dan bagikan hasilnya ke seluruh pemanggil yang menunggu
            val manager = visionManager
            if (manager == null) {
                pendingBatch.forEach { it.error("UNAVAILABLE", "Vision manager belum siap.", null) }
                return
            }
            manager.startTracking(
                onSuccess = { payload ->
                    pendingBatch.forEach { it.success(payload) }
                },
                onError = { code, message ->
                    pendingBatch.forEach { it.error(code, message, null) }
                }
            )
        } else {
            val permanentlyDenied = !ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                Manifest.permission.CAMERA
            )
            val message = if (permanentlyDenied) {
                "Izin kamera ditolak permanen. Buka Pengaturan Aplikasi untuk mengaktifkan AR, atau main dengan mode ketuk layar."
            } else {
                "Izin kamera ditolak. Anda tetap dapat bermain dengan mode ketuk layar."
            }
            val deniedPayload = mapOf(
                "state" to "permissionDenied",
                "permanentlyDenied" to permanentlyDenied,
                "message" to message,
            )
            pendingBatch.forEach { it.success(deniedPayload) }
        }
    }

    override fun onDestroy() {
        isRequestingCameraPermission = false
        pendingStartResults.clear()
        visionManager?.dispose()
        visionManager = null
        super.onDestroy()
    }
}
