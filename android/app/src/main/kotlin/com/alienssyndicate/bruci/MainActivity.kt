package com.alienssyndicate.bruci

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SharingTileBridge.attach(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        RastroVideoCompressorBridge.attach(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        RastroVideoCompressorBridge.detach(flutterEngine.dartExecutor.binaryMessenger)
        SharingTileBridge.detach(flutterEngine.dartExecutor.binaryMessenger)
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
