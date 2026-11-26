package com.example.donaty_movil

import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.biometric.BiometricManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    private val channelName = "donaty/biometric_settings"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openEnrollmentSettings" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                            val intent = Intent(
                                Settings.ACTION_BIOMETRIC_ENROLL
                            ).apply {
                                putExtra(
                                    Settings.EXTRA_BIOMETRIC_AUTHENTICATORS_ALLOWED,
                                    BiometricManager.Authenticators.BIOMETRIC_STRONG
                                )
                            }
                            startActivity(intent)
                        } else {
                            startActivity(
                                Intent(Settings.ACTION_SECURITY_SETTINGS)
                            )
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_SECURITY_SETTINGS)
                            )
                            result.success(true)
                        } catch (ex: Exception) {
                            result.error(
                                "SETTINGS_ERROR",
                                ex.message,
                                null
                            )
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
