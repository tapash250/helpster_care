package org.helpstercare.helpster_care

import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity

/**
 * Main Flutter host activity for Helpster Care.
 *
 * Uses [FlutterFragmentActivity] (required by AndroidX BiometricPrompt / local_auth)
 * and enables full edge-to-edge display on Android 15/16+ (API 35/36).
 */
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        super.onCreate(savedInstanceState)
    }
}
