package com.alienssyndicate.soma

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val PERMISSION_REQUEST_CODE = 4201
        private const val PREFS_NAME = "soma_permissions"
    }

    private var pendingPermissionName: String? = null
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Sem a saída do sistema, que apaga o logo antes de mostrar o do Flutter.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { it.remove() }
        }
        super.onCreate(savedInstanceState)
        // O primeiro quadro já precisa ocupar a área das barras.
        WindowCompat.setDecorFitsSystemWindows(window, false)
        // O FlutterActivity escurece a barra de status ao ser criado.
        window.statusBarColor = Color.TRANSPARENT
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "soma/store").setMethodCallHandler { call, result ->
            if (call.method == "openPlayStore") {
                val pkg = call.argument<String>("packageName")
                result.success(pkg != null && openPlayStore(pkg))
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(engine.dartExecutor.binaryMessenger, "soma/speech").setMethodCallHandler { call, result ->
            if (call.method == "local") {
                result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                    SpeechRecognizer.isOnDeviceRecognitionAvailable(this))
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(engine.dartExecutor.binaryMessenger, "soma/permissions").setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> {
                    val name = call.argument<String>("permission")
                    if (name == null) {
                        result.error("invalid_args", "Missing permission", null)
                    } else {
                        result.success(permissionStatus(name))
                    }
                }
                "request" -> {
                    val name = call.argument<String>("permission")
                    if (name == null) {
                        result.error("invalid_args", "Missing permission", null)
                    } else {
                        requestAppPermission(name, result)
                    }
                }
                "openSettings" -> {
                    val intent = Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", packageName, null)
                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun manifestPermission(name: String): String? = when (name) {
        "notifications" ->
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                Manifest.permission.POST_NOTIFICATIONS
            } else {
                null
            }
        "camera" -> Manifest.permission.CAMERA
        else -> null
    }

    private fun permissionStatus(name: String): String {
        if (name == "notifications" && Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return if (NotificationManagerCompat.from(this).areNotificationsEnabled()) {
                "granted"
            } else {
                "permanentlyDenied"
            }
        }
        val manifest = manifestPermission(name) ?: return "denied"
        if (ContextCompat.checkSelfPermission(this, manifest) == PackageManager.PERMISSION_GRANTED) {
            return "granted"
        }
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val asked = prefs.getBoolean("asked_$name", false)
        return if (asked && !ActivityCompat.shouldShowRequestPermissionRationale(this, manifest)) {
            "permanentlyDenied"
        } else {
            "denied"
        }
    }

    private fun requestAppPermission(name: String, result: MethodChannel.Result) {
        val current = permissionStatus(name)
        if (current == "granted" || current == "permanentlyDenied") {
            result.success(current)
            return
        }
        val manifest = manifestPermission(name)
        if (manifest == null) {
            result.success(current)
            return
        }
        if (pendingPermissionResult != null) {
            result.success("denied")
            return
        }
        pendingPermissionName = name
        pendingPermissionResult = result
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean("asked_$name", true)
            .apply()
        ActivityCompat.requestPermissions(this, arrayOf(manifest), PERMISSION_REQUEST_CODE)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val name = pendingPermissionName
            val callback = pendingPermissionResult
            pendingPermissionName = null
            pendingPermissionResult = null
            if (name != null && callback != null) {
                callback.success(permissionStatus(name))
                return
            }
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    // Abre direto na Play Store sem seletor de apps; sem ela, cai para a web.
    private fun openPlayStore(packageName: String): Boolean {
        val playStore = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("market://details?id=$packageName"),
        ).setPackage("com.android.vending")
        try {
            startActivity(playStore)
            return true
        } catch (_: ActivityNotFoundException) {
            // Sem Play Store neste aparelho.
        }
        return try {
            startActivity(
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("https://play.google.com/store/apps/details?id=$packageName"),
                ),
            )
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }
}
