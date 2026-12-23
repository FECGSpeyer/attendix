package de.attendix.attendix.practice

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri

/**
 * PRACTICE: links into the app's practice tools, handled in Dart
 * (lib/features/practice/data/practice_shortcuts.dart, app_links).
 */
object PracticeLinks {
    const val METRONOME = "metronom"
    const val TUNER = "stimmgeraet"

    fun intent(context: Context, tool: String): Intent =
        Intent(Intent.ACTION_VIEW, Uri.parse("attendix://tools/$tool")).apply {
            setPackage(context.packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }

    fun pendingIntent(context: Context, tool: String): PendingIntent =
        PendingIntent.getActivity(
            context,
            if (tool == METRONOME) 4101 else 4102,
            intent(context, tool),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
}
