package com.zantech.winkwheelie

import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity

/**
 * Activity utama Flutter untuk Wink Wheelie (mode ketuk layar penuh).
 *
 * Mengaktifkan tampilan edge-to-edge secara konsisten dari Android 7 hingga Android 16 (API 36).
 */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
    }
}
