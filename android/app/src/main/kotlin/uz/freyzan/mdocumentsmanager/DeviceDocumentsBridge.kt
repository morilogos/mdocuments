package uz.freyzan.mdocumentsmanager

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.util.UUID
import java.util.concurrent.Executors

class DeviceDocumentsBridge(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, CHANNEL)
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null
    private var copiedIntent: Intent? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "pick" -> pick(
                    result,
                    call.argument<Boolean>("showAllFiles") == true,
                    call.argument<List<String>>("mimeTypes").orEmpty(),
                )
                "copyIncoming" -> copyIncoming(result)
                "delete" -> background(result) { delete(call.argument<String>("uri")) }
                "release" -> background(result) {
                    release(call.argument<String>("uri"))
                    null
                }
                else -> result.notImplemented()
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        pending?.success(null)
        pending = null
        io.shutdown()
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_REQUEST) return false
        val result = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return true
        }
        background(result) { import(uri, data.flags) }
        return true
    }

    private fun pick(result: MethodChannel.Result, showAllFiles: Boolean, mimeTypes: List<String>) {
        if (pending != null) {
            result.error("busy", "A document is already being picked", null)
            return
        }
        if (!showAllFiles && mimeTypes.isEmpty()) {
            result.error("missing_mime_types", "No supported MIME types were supplied", null)
            return
        }
        pending = result
        activity.startActivityForResult(openDocumentIntent(showAllFiles, mimeTypes), PICK_REQUEST)
    }

    private fun openDocumentIntent(showAllFiles: Boolean, mimeTypes: List<String>) =
        Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
            )
            // DocumentsUI filters by provider MIME; Dart owns the supported list.
            if (!showAllFiles) putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes.toTypedArray())
        }

    private fun copyIncoming(result: MethodChannel.Result) {
        val intent = activity.intent
        if (intent == null || intent === copiedIntent) {
            result.success(emptyList<String>())
            return
        }
        copiedIntent = intent
        val uris = incomingUris(intent)
        background(result) { uris.map { copyToCache(it, intent.type).path } }
    }

    private fun incomingUris(intent: Intent): List<Uri> = when (intent.action) {
        Intent.ACTION_VIEW -> listOfNotNull(intent.data)
        Intent.ACTION_SEND -> listOfNotNull(streamExtra(intent))
        Intent.ACTION_SEND_MULTIPLE -> streamListExtra(intent)
        else -> emptyList()
    }

    @Suppress("DEPRECATION")
    private fun streamExtra(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }

    @Suppress("DEPRECATION")
    private fun streamListExtra(intent: Intent): List<Uri> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM)
        }.orEmpty()

    private fun import(uri: Uri, flags: Int): Map<String, String?> {
        val copy = copyToCache(uri)
        return mapOf("path" to copy.path, "originalUri" to persistDeletable(uri, flags))
    }

    private fun copyToCache(uri: Uri, declaredMimeType: String? = null): File {
        val folder = File(activity.cacheDir, "picked/${UUID.randomUUID()}").apply { mkdirs() }
        val target = File(folder, fileName(uri, declaredMimeType))
        val input = activity.contentResolver.openInputStream(uri)
            ?: throw FileNotFoundException(uri.toString())
        input.use { source -> target.outputStream().use { source.copyTo(it) } }
        return target
    }

    private fun fileName(uri: Uri, declaredMimeType: String?): String {
        val name = displayName(uri)
        val extension = name.substringAfterLast('.', "")
        if (extension.isNotEmpty() && extension.length <= MAX_EXTENSION && ' ' !in extension) return name
        val fromMime = listOfNotNull(activity.contentResolver.getType(uri), declaredMimeType)
            .filter { it != GENERIC_MIME_TYPE }
            .firstNotNullOfOrNull { MimeTypeMap.getSingleton().getExtensionFromMimeType(it) }
            ?: return name
        return "$name.$fromMime"
    }

    private fun displayName(uri: Uri): String {
        val name = activity.contentResolver
            .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
        return name?.substringAfterLast('/')?.takeIf { it.isNotBlank() } ?: "document"
    }

    private fun persistDeletable(uri: Uri, flags: Int): String? {
        val writable = flags and Intent.FLAG_GRANT_WRITE_URI_PERMISSION != 0
        if (!writable || !supportsDelete(uri)) return null
        return try {
            activity.contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
            uri.toString()
        } catch (_: SecurityException) {
            null
        }
    }

    private fun supportsDelete(uri: Uri): Boolean {
        if (!DocumentsContract.isDocumentUri(activity, uri)) return false
        val flags = activity.contentResolver
            .query(uri, arrayOf(DocumentsContract.Document.COLUMN_FLAGS), null, null, null)
            ?.use { cursor -> if (cursor.moveToFirst()) cursor.getInt(0) else 0 }
            ?: 0
        return flags and DocumentsContract.Document.FLAG_SUPPORTS_DELETE != 0
    }

    private fun delete(uri: String?): Boolean {
        if (uri == null) return false
        val parsed = Uri.parse(uri)
        val deleted = try {
            DocumentsContract.deleteDocument(activity.contentResolver, parsed)
        } catch (_: FileNotFoundException) {
            true
        } catch (_: Exception) {
            false
        }
        if (deleted) release(uri)
        return deleted
    }

    private fun release(uri: String?) {
        if (uri == null) return
        try {
            activity.contentResolver.releasePersistableUriPermission(
                Uri.parse(uri),
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
        } catch (_: SecurityException) {
        }
    }

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        io.execute {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (error: Exception) {
                main.post { result.error("device_documents", error.message, null) }
            }
        }
    }

    private companion object {
        const val CHANNEL = "uz.freyzan.mdocumentsmanager/device_documents"
        const val PICK_REQUEST = 0x4d44
        const val MAX_EXTENSION = 5
        const val GENERIC_MIME_TYPE = "application/octet-stream"
    }
}
