package com.samma3ly.app

import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.samma3ly.app/storage")
            .setMethodCallHandler { call, result ->
                if (call.method == "getAvailableBytes") {
                    try {
                        val stat = StatFs(filesDir.path)
                        result.success(stat.availableBytes)
                    } catch (e: Exception) {
                        result.error("STORAGE_CHECK_FAILED", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
