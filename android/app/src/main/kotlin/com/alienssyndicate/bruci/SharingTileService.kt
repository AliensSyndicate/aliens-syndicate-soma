package com.alienssyndicate.bruci

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import androidx.annotation.RequiresApi

/** Quick Settings tile that turns location sharing on and off. */
@RequiresApi(Build.VERSION_CODES.N)
class SharingTileService : TileService() {

    override fun onStartListening() {
        super.onStartListening()
        render(SharingTileBridge.isSharing(this))
    }

    override fun onClick() {
        super.onClick()
        if (isLocked) unlockAndRun { toggle() } else toggle()
    }

    private fun toggle() {
        val wanted = !SharingTileBridge.isSharing(this)
        SharingTileBridge.request(this, wanted)
        if (SharingTileBridge.isAppRunning) {
            // The app applies the change and publishes the confirmed state.
            render(wanted)
        } else {
            // Sharing is handled by the app, so open it to apply the request.
            openApp()
        }
    }

    private fun render(sharing: Boolean) {
        val tile = qsTile ?: return
        tile.label = getString(R.string.sharing_tile_label)
        tile.state = if (sharing) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.updateTile()
    }

    private fun openApp() {
        val intent = Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val pending = PendingIntent.getActivity(
                this, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            startActivityAndCollapse(pending)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }
}
