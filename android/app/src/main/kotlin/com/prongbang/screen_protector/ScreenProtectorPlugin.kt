package com.prongbang.screen_protector

import io.flutter.embedding.engine.plugins.FlutterPlugin

// Placeholder so GeneratedPluginRegistrant can resolve the class on AGP 9.
// The real screenshot / screen-recording blocking is done natively in
// MainActivity.kt via WindowManager.LayoutParams.FLAG_SECURE.
class ScreenProtectorPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {}
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {}
}
