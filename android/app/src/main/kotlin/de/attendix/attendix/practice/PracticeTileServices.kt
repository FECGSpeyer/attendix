package de.attendix.attendix.practice

import android.annotation.SuppressLint
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * PRACTICE: Quick Settings tiles (Android 7+) that open the Metronom or the
 * Stimmgerät. Each tile is a plain button, never "on".
 */
abstract class PracticeTileService(private val tool: String) : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        qsTile?.let {
            it.state = Tile.STATE_INACTIVE
            it.updateTile()
        }
    }

    @SuppressLint("StartActivityAndCollapseDeprecated")
    override fun onClick() {
        super.onClick()
        val open = Runnable {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startActivityAndCollapse(PracticeLinks.pendingIntent(this, tool))
            } else {
                @Suppress("DEPRECATION")
                startActivityAndCollapse(PracticeLinks.intent(this, tool))
            }
        }
        // On the lock screen the device is unlocked first.
        if (isLocked) unlockAndRun(open) else open.run()
    }
}

class MetronomeTileService : PracticeTileService(PracticeLinks.METRONOME)

class TunerTileService : PracticeTileService(PracticeLinks.TUNER)
