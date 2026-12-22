package uz.freyzan.mdocumentsmanager

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

internal class VideoBridge(
    private val activity: MainActivity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, CHANNEL)
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "probe" -> probe(call, result)
                "openExternally" -> result.success(
                    openExternally(call.argument<String>("path"), call.argument<String>("mimeType")),
                )
                "keepScreenOn" -> {
                    keepScreenOn(call.argument<Boolean>("on") == true)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdownNow()
        keepScreenOn(false)
    }

    private fun keepScreenOn(on: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (on) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
    }

    private fun openExternally(path: String?, mimeType: String?): Boolean {
        if (path == null) return false
        return try {
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.files", File(path))
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, mimeType ?: "video/*")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            val chooser = Intent.createChooser(intent, null).putExtra(
                Intent.EXTRA_EXCLUDE_COMPONENTS,
                arrayOf(ComponentName(activity, MainActivity::class.java)),
            )
            activity.startActivity(chooser)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: IllegalArgumentException) {
            false
        }
    }

    private fun probe(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        val maxWidth = call.argument<Int>("maxWidth") ?: DEFAULT_WIDTH
        if (path == null) {
            result.error("bad_args", "path is required", null)
            return
        }
        worker.execute {
            val info = runCatching { read(path, maxWidth) }.getOrNull()
            main.post { result.success(info) }
        }
    }

    private fun read(path: String, maxWidth: Int): Map<String, Any?> {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(path)
            val durationMs = retriever.number(MediaMetadataRetriever.METADATA_KEY_DURATION)
            val rotation = retriever.number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)
            var width = retriever.number(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
            var height = retriever.number(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
            if (rotation == 90L || rotation == 270L) width = height.also { height = width }
            val frame = retriever.getFrameAtTime(
                durationMs * FRAME_POSITION_PERCENT * MICROS_PER_MILLI / 100,
                MediaMetadataRetriever.OPTION_CLOSEST_SYNC,
            )
            return mapOf(
                "durationMs" to durationMs,
                "width" to width,
                "height" to height,
                "frame" to frame?.let { jpeg(it, maxWidth) },
            )
        } finally {
            retriever.release()
        }
    }

    private fun MediaMetadataRetriever.number(key: Int): Long =
        extractMetadata(key)?.toLongOrNull() ?: 0L

    private fun jpeg(frame: Bitmap, maxWidth: Int): ByteArray {
        val scaled = if (frame.width > maxWidth) {
            Bitmap.createScaledBitmap(frame, maxWidth, frame.height * maxWidth / frame.width, true)
        } else {
            frame
        }
        val bytes = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, bytes)
        if (scaled !== frame) scaled.recycle()
        frame.recycle()
        return bytes.toByteArray()
    }

    private companion object {
        const val CHANNEL = "uz.freyzan.mdocumentsmanager/video"
        const val DEFAULT_WIDTH = 480
        const val FRAME_POSITION_PERCENT = 10L
        const val MICROS_PER_MILLI = 1000L
        const val JPEG_QUALITY = 82
    }
}
