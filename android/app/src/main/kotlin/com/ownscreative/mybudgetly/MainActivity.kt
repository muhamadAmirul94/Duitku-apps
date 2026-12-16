package com.ownscreative.mybudgetly

import android.content.pm.PackageManager
import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity is required by local_auth (fingerprint unlock).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.ownscreative.mybudgetly/window")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Blocks screenshots and screen recording, and blanks the
                    // app in the recent-apps screen.
                    "setSecure" -> {
                        if (call.arguments == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                    // Hides the recent-apps preview only (Android 13+).
                    "setRecentsHidden" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            setRecentsScreenshotEnabled(call.arguments != true)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        // AdMob ad unit IDs from the manifest (set by the build from admob.properties). Empty
        // strings mean ads are not configured for this build.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.ownscreative.mybudgetly/ads")
            .setMethodCallHandler { call, result ->
                if (call.method == "adUnits") {
                    val meta = packageManager
                        .getApplicationInfo(packageName, PackageManager.GET_META_DATA).metaData
                    result.success(
                        mapOf(
                            "banner" to (meta?.getString("mybudgetly.admob.banner") ?: ""),
                            "rewarded" to (meta?.getString("mybudgetly.admob.rewarded") ?: ""),
                        )
                    )
                } else {
                    result.notImplemented()
                }
            }
    }
}
