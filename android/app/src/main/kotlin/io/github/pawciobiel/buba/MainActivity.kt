package io.github.pawciobiel.buba

import android.content.Intent
import android.net.ConnectivityManager
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.github.pawciobiel.buba/settings")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "open" -> {
                        val app = Uri.fromParts("package", packageName, null)
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app))
                        result.success(null)
                    }
                    "isMetered" -> {
                        val network = getSystemService(ConnectivityManager::class.java)
                        result.success(network.isActiveNetworkMetered)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
