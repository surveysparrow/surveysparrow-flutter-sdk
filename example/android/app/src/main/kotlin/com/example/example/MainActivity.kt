package com.example.example

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    // Test hook for the SpotCheck device tests: hands the launch intent's
    // extras to Dart (lib/main.dart builds the SpotCheck config from them).
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "spotcheck_e2e/extras").setMethodCallHandler { call, result ->
            if (call.method == "get") {
                val extras = intent?.extras
                @Suppress("DEPRECATION")
                result.success(extras?.keySet()?.associateWith { extras.get(it)?.toString() } ?: emptyMap<String, String?>())
            } else {
                result.notImplemented()
            }
        }
    }
}
