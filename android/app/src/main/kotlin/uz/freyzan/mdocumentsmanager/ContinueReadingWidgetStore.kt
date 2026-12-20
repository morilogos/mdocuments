package uz.freyzan.mdocumentsmanager

import android.content.Context
import io.flutter.plugin.common.MethodCall

data class ContinueReadingProgress(
    val format: String?,
    val page: Int?,
    val pageCount: Int?,
    val percent: Int?,
    val coverPath: String?,
) {
    fun describe(context: Context): String = when {
        page != null && pageCount != null && pageCount > 0 ->
            context.getString(R.string.continue_reading_widget_page_of, page, pageCount)
        page != null -> context.getString(R.string.continue_reading_widget_page, page)
        percent != null -> context.getString(R.string.continue_reading_widget_percent, percent)
        else -> context.getString(R.string.continue_reading_tile_subtitle)
    }

    companion object {
        fun from(call: MethodCall) = ContinueReadingProgress(
            format = call.argument<String>("format"),
            page = call.argument<Int>("page"),
            pageCount = call.argument<Int>("pageCount"),
            percent = call.argument<Int>("percent"),
            coverPath = call.argument<String>("coverPath"),
        )
    }
}

object ContinueReadingWidgetStore {
    private const val PREFERENCES = "continue_reading_widget"
    private const val KEY_FORMAT = "format"
    private const val KEY_PAGE = "page"
    private const val KEY_PAGE_COUNT = "page_count"
    private const val KEY_PERCENT = "percent"
    private const val KEY_COVER = "cover_path"

    fun save(context: Context, progress: ContinueReadingProgress) {
        preferences(context).edit().apply {
            clear()
            progress.format?.let { putString(KEY_FORMAT, it) }
            progress.page?.let { putInt(KEY_PAGE, it) }
            progress.pageCount?.let { putInt(KEY_PAGE_COUNT, it) }
            progress.percent?.let { putInt(KEY_PERCENT, it) }
            progress.coverPath?.let { putString(KEY_COVER, it) }
        }.commit()
    }

    fun load(context: Context): ContinueReadingProgress {
        val preferences = preferences(context)
        fun int(key: String) = if (preferences.contains(key)) preferences.getInt(key, 0) else null
        return ContinueReadingProgress(
            format = preferences.getString(KEY_FORMAT, null),
            page = int(KEY_PAGE),
            pageCount = int(KEY_PAGE_COUNT),
            percent = int(KEY_PERCENT),
            coverPath = preferences.getString(KEY_COVER, null),
        )
    }

    private fun preferences(context: Context) =
        context.applicationContext.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
}
