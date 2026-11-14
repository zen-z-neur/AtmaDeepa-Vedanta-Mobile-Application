package com.atmadeep.atmadeep

import android.app.UiModeManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val launchThemeChannel = "com.atmadeep.atmadeep/launch_theme"

    override fun onCreate(savedInstanceState: Bundle?) {
        // Android 12+ persists the app-local night mode in UiModeManager. On
        // older releases, select the saved launch theme before Flutter draws.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            when (getPreferences(Context.MODE_PRIVATE).getString("themeMode", "system")) {
                "light" -> setTheme(R.style.LaunchThemeLight)
                "dark" -> setTheme(R.style.LaunchThemeDark)
            }
        }
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Flutter's first frame uses the same centered bitmap. Remove the
            // native cover in place, without a separate system icon animation.
            splashScreen.setOnExitAnimationListener { view -> view.remove() }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, launchThemeChannel)
            .setMethodCallHandler { call, result ->
                if (call.method != "setThemeMode") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val themeMode = call.arguments as? String
                if (themeMode !in setOf("light", "dark", "system")) {
                    result.error("invalid_theme", "Unsupported theme mode: $themeMode", null)
                    return@setMethodCallHandler
                }

                getPreferences(Context.MODE_PRIVATE)
                    .edit()
                    .putString("themeMode", themeMode)
                    .apply()

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val nativeMode = when (themeMode) {
                        "light" -> UiModeManager.MODE_NIGHT_NO
                        "dark" -> UiModeManager.MODE_NIGHT_YES
                        else -> UiModeManager.MODE_NIGHT_AUTO
                    }
                    getSystemService(UiModeManager::class.java)
                        .setApplicationNightMode(nativeMode)
                }
                result.success(null)
            }
    }
}

