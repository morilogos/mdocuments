package uz.freyzan.mdocumentsmanager

import android.content.Context
import android.content.Intent

/** The shared launch contract for the Quick Settings tile and home widget. */
object ContinueReadingLaunch {
    const val EXTRA_DOCUMENT_PATH = "uz.freyzan.mdocumentsmanager.DOCUMENT_PATH"

    fun capture(context: Context, intent: Intent?): Boolean {
        val path = intent?.getStringExtra(EXTRA_DOCUMENT_PATH)?.takeIf { it.isNotBlank() }
            ?: return false
        intent.removeExtra(EXTRA_DOCUMENT_PATH)
        ContinueReadingTileStore.savePending(context, path)
        return true
    }
}
