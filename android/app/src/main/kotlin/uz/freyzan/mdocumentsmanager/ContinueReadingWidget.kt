package uz.freyzan.mdocumentsmanager

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import java.io.File

class ContinueReadingWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        render(context, manager, ids)

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = render(context, manager, intArrayOf(id))

    companion object {
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            render(context, manager, manager.getAppWidgetIds(component(context)))
        }

        fun canPin(context: Context): Boolean =
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported

        fun pin(context: Context): Boolean {
            if (!canPin(context)) return false
            return try {
                AppWidgetManager.getInstance(context).requestPinAppWidget(component(context), null, null)
            } catch (_: Exception) {
                false
            }
        }

        private fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
            if (ids.isEmpty()) return
            val views = ContinueReadingWidgetViews(context)
            ids.forEach { id -> manager.updateAppWidget(id, views.build(manager, id)) }
        }

        private fun component(context: Context) =
            ComponentName(context, ContinueReadingWidget::class.java)
    }
}

private class ContinueReadingWidgetViews(private val context: Context) {
    private val path = ContinueReadingTileStore.path(context)
    private val title = ContinueReadingTileStore.title(context) ?: path?.let { File(it).name }
    private val progress = ContinueReadingWidgetStore.load(context)
    private val available = path != null && File(path).exists()
    private val open by lazy { launch(path.takeIf { available }) }

    fun build(manager: AppWidgetManager, id: Int): RemoteViews {
        val large = if (path == null) ::empty else ::medium
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return RemoteViews(
                mapOf(
                    SizeF(COMPACT_WIDTH, COMPACT_HEIGHT) to compact(),
                    SizeF(MEDIUM_WIDTH, MEDIUM_HEIGHT) to large(),
                ),
            )
        }
        val options = manager.getAppWidgetOptions(id)
        val fitsMedium =
            options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) >= MEDIUM_WIDTH &&
                options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) >= MEDIUM_HEIGHT
        return if (fitsMedium) large() else compact()
    }

    private fun empty() = views(R.layout.widget_continue_reading_empty).apply {
        setOnClickPendingIntent(R.id.widget_action, open)
    }

    private fun compact() = views(R.layout.widget_continue_reading_compact).apply { bindDocument(this) }

    private fun medium() = views(R.layout.widget_continue_reading_medium).apply {
        bindDocument(this)
        bindCover(this)
        setTextViewText(
            R.id.widget_action,
            context.getString(
                if (available) R.string.continue_reading_widget_read
                else R.string.continue_reading_widget_open_app,
            ),
        )
        setOnClickPendingIntent(R.id.widget_action, open)
    }

    private fun views(layout: Int) = RemoteViews(context.packageName, layout).apply {
        setOnClickPendingIntent(R.id.widget_root, open)
    }

    private fun bindDocument(views: RemoteViews) {
        val percent = progress.percent
        val showsProgress = available && percent != null
        views.setViewVisibility(R.id.widget_progress, if (showsProgress) View.VISIBLE else View.GONE)
        if (showsProgress) views.setProgressBar(R.id.widget_progress, 100, percent!!.coerceIn(0, 100), false)
        if (title == null) return
        views.setTextViewText(R.id.widget_title, title)
        views.setTextViewText(
            R.id.widget_meta,
            if (available) progress.describe(context)
            else context.getString(R.string.continue_reading_widget_missing),
        )
    }

    private fun bindCover(views: RemoteViews) {
        val cover = if (available) WidgetCover.decode(progress.coverPath, COVER_WIDTH) else null
        views.setViewVisibility(R.id.widget_cover, if (cover != null) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.widget_cover_placeholder, if (cover != null) View.GONE else View.VISIBLE)
        if (cover != null) views.setImageViewBitmap(R.id.widget_cover, cover)
        else views.setTextViewText(R.id.widget_cover_placeholder, progress.format.orEmpty())
    }

    private fun launch(documentPath: String?): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            documentPath?.let { putExtra(ContinueReadingTileBridge.EXTRA_DOCUMENT_PATH, it) }
        }
        return PendingIntent.getActivity(
            context,
            if (documentPath == null) REQUEST_LAUNCH else REQUEST_OPEN,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private companion object {
        const val COMPACT_WIDTH = 100f
        const val COMPACT_HEIGHT = 40f
        const val MEDIUM_WIDTH = 240f
        const val MEDIUM_HEIGHT = 110f
        const val COVER_WIDTH = 240
        const val REQUEST_LAUNCH = 410
        const val REQUEST_OPEN = 411
    }
}

private object WidgetCover {
    fun decode(path: String?, width: Int): Bitmap? {
        val file = path?.let(::File)?.takeIf { it.exists() } ?: return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, bounds)
        if (bounds.outWidth <= 0) return null
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= width) sample *= 2
        return BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply { inSampleSize = sample })
    }
}
