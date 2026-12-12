package com.example.amauta_ai

import io.flutter.embedding.android.FlutterActivity

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "amauta/telefono")
            .setMethodCallHandler { call, result ->
                val number = call.arguments as? String
                if (call.method != "marcar" || number == null || !number.matches(Regex("[+]?[0-9]{6,15}"))) {
                    result.notImplemented()
                } else {
                    result.success(runCatching {
                        startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:$number")))
                    }.isSuccess)
                }
            }
    }
}
