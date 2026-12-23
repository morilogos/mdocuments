package uz.freyzan.mdocumentsmanager

import android.app.DownloadManager
import android.content.Context
import android.net.Uri
import android.os.Environment
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.util.UUID

/** Keeps DownloadManager IDs and book metadata outside the Flutter process. */
class LibraryDownloadBridge(context: Context, messenger: BinaryMessenger) {
    private val app = context.applicationContext
    private val downloads = app.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
    private val preferences = app.getSharedPreferences("library_download_jobs", Context.MODE_PRIVATE)
    private val channel = MethodChannel(messenger, CHANNEL)

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "enqueue" -> result.success(enqueue(call.arguments as Map<*, *>))
                    "list" -> result.success(list())
                    "remove" -> {
                        remove((call.arguments as Number).toLong())
                        result.success(null)
                    }
                    "markImported" -> {
                        val args = call.arguments as Map<*, *>
                        markImported((args["id"] as Number).toLong(), args["path"] as String)
                        result.success(null)
                    }
                    "markFailed" -> {
                        markFailed((call.arguments as Number).toLong())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("download_failed", error.message, null)
            }
        }
    }

    fun dispose() = channel.setMethodCallHandler(null)

    private fun enqueue(args: Map<*, *>): Map<String, Any?> {
        val url = args["url"] as String
        val uri = Uri.parse(url)
        require(uri.scheme == "https" || uri.scheme == "http") { "Unsupported download URL" }
        val format = args["format"] as String
        require(format in setOf("pdf", "djvu", "docx")) { "Unsupported book format" }
        for (raw in preferences.all.values) {
            val previous = runCatching { JSONObject(raw as String) }.getOrNull() ?: continue
            if (previous.optString("key") != url) continue
            val existing = record(previous)
            if (existing["status"] != "failed") return existing
            remove(previous.getLong("id"))
        }
        val target = "${UUID.randomUUID()}.$format"
        val directory = app.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            ?: throw IllegalStateException("Download storage is unavailable")
        val path = File(directory, target).absolutePath
        val request = DownloadManager.Request(uri)
            .setTitle(args["title"] as String)
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            .setDestinationInExternalFilesDir(app, Environment.DIRECTORY_DOWNLOADS, target)
        val id = downloads.enqueue(request)
        val metadata = JSONObject().apply {
            put("id", id)
            put("key", url)
            put("url", url)
            put("apiId", args["apiId"] as String)
            put("bookId", args["bookId"] as String)
            put("title", args["title"] as String)
            put("fileName", args["fileName"] as String)
            put("format", format)
            put("sizeBytes", args["sizeBytes"])
            put("path", path)
        }
        if (!preferences.edit().putString(key(id), metadata.toString()).commit()) {
            downloads.remove(id)
            throw IllegalStateException("Could not save download metadata")
        }
        return record(metadata)
    }

    private fun list(): List<Map<String, Any?>> = preferences.all.values.mapNotNull { raw ->
        val json = runCatching { JSONObject(raw as String) }.getOrNull() ?: return@mapNotNull null
        record(json)
    }

    private fun record(json: JSONObject): Map<String, Any?> {
        val id = json.getLong("id")
        val importedPath = json.optString("importedPath").takeIf { it.isNotEmpty() }
        val failed = json.optBoolean("failed")
        val status = if (importedPath != null || failed) null else query(id)
        return mapOf(
            "id" to id,
            "key" to json.getString("key"),
            "url" to json.getString("url"),
            "apiId" to json.getString("apiId"),
            "bookId" to json.getString("bookId"),
            "title" to json.getString("title"),
            "fileName" to json.getString("fileName"),
            "format" to json.getString("format"),
            "sizeBytes" to json.optLong("sizeBytes").takeIf { json.has("sizeBytes") && !json.isNull("sizeBytes") },
            "path" to json.getString("path"),
            "importedPath" to importedPath,
            "status" to when {
                importedPath != null -> "done"
                failed -> "failed"
                else -> status?.first ?: "failed"
            },
            "progress" to status?.second,
        )
    }

    private fun query(id: Long): Pair<String, Double?>? {
        val cursor = downloads.query(DownloadManager.Query().setFilterById(id)) ?: return null
        cursor.use {
            if (!it.moveToFirst()) return null
            val state = it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
            val done = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
            val total = it.getLong(it.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
            val progress = if (total > 0) (done.toDouble() / total).coerceIn(0.0, 1.0) else null
            return Pair(
                when (state) {
                    DownloadManager.STATUS_SUCCESSFUL -> "successful"
                    DownloadManager.STATUS_FAILED -> "failed"
                    else -> "downloading"
                },
                progress,
            )
        }
    }

    private fun markImported(id: Long, path: String) {
        val old = preferences.getString(key(id), null) ?: return
        val json = JSONObject(old).put("importedPath", path)
        check(preferences.edit().putString(key(id), json.toString()).commit())
        downloads.remove(id)
    }

    private fun markFailed(id: Long) {
        val old = preferences.getString(key(id), null) ?: return
        val json = JSONObject(old).put("failed", true)
        check(preferences.edit().putString(key(id), json.toString()).commit())
        downloads.remove(id)
    }

    private fun remove(id: Long) {
        downloads.remove(id)
        preferences.edit().remove(key(id)).commit()
    }

    private fun key(id: Long) = "job.$id"

    private companion object {
        const val CHANNEL = "uz.freyzan.mdocumentsmanager/library_downloads"
    }
}
