package my.edu.upsi.upsi_campus_navigation

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "upsi/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "isEmulator") {
                    result.success(
                        Build.HARDWARE in setOf("ranchu", "goldfish") ||
                            Build.MODEL.contains("sdk_gphone", ignoreCase = true) ||
                            Build.PRODUCT.startsWith("sdk_gphone")
                    )
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "upsi/maps")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isConfigured" -> result.success(resources.getBoolean(R.bool.google_maps_configured))
                    else -> result.notImplemented()
                }
            }
    }
}
