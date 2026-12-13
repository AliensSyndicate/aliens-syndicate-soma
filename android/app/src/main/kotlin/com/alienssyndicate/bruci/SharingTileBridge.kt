package com.alienssyndicate.bruci

import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.service.quicksettings.TileService
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Link between the Quick Settings tile and the Flutter app.
 *
 * The app publishes whether location sharing is on; a tap on the tile stores a
 * request ("pending") that the app reads and applies. While the app is
 * running the tile also pings it through the method channel.
 */
object SharingTileBridge {
    private const val CHANNEL = "bruci/sharing_tile"
    private const val PREFS = "sharing_tile"
    private const val KEY_SHARING = "sharing"
    private const val KEY_PENDING = "pending"

    private var channel: MethodChannel? = null
    private var messenger: BinaryMessenger? = null

    val isAppRunning: Boolean get() = channel != null

    fun attach(context: Context, binaryMessenger: BinaryMessenger) {
        val appContext = context.applicationContext
        val methodChannel = MethodChannel(binaryMessenger, CHANNEL)
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "publish" -> {
                    setSharing(appContext, call.arguments as? Boolean ?: false)
                    result.success(null)
                }
                "takePending" -> result.success(takePending(appContext))
                else -> result.notImplemented()
            }
        }
        channel = methodChannel
        messenger = binaryMessenger
    }

    /** Only detaches if [binaryMessenger] is still the attached one. */
    fun detach(binaryMessenger: BinaryMessenger) {
        if (messenger !== binaryMessenger) return
        channel?.setMethodCallHandler(null)
        channel = null
        messenger = null
    }

    fun isSharing(context: Context): Boolean = prefs(context).getBoolean(KEY_SHARING, false)

    /** Stores what the tile should show and asks the system to redraw it. */
    fun setSharing(context: Context, sharing: Boolean) {
        prefs(context).edit().putBoolean(KEY_SHARING, sharing).apply()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            TileService.requestListeningState(
                context,
                ComponentName(context, SharingTileService::class.java),
            )
        }
    }

    /** Leaves a request for the app and nudges it if it is running. */
    fun request(context: Context, sharing: Boolean) {
        prefs(context).edit().putBoolean(KEY_PENDING, sharing).apply()
        channel?.invokeMethod("requested", null)
    }

    private fun takePending(context: Context): Boolean? {
        val prefs = prefs(context)
        if (!prefs.contains(KEY_PENDING)) return null
        val wanted = prefs.getBoolean(KEY_PENDING, false)
        prefs.edit().remove(KEY_PENDING).apply()
        return wanted
    }

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
