package uz.freyzan.mdocumentsmanager

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

internal class AudioBridge(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, CHANNEL)
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "probe" -> probe(call, result)
                else -> result.notImplemented()
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdownNow()
    }

    private fun probe(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        val maxSize = call.argument<Int>("maxSize") ?: DEFAULT_SIZE
        if (path == null) {
            result.error("bad_args", "path is required", null)
            return
        }
        worker.execute {
            val info = runCatching { read(path, maxSize) }.getOrNull()
            main.post { result.success(info) }
        }
    }

    private fun read(path: String, maxSize: Int): Map<String, Any?> {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(path)
            val durationMs = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull() ?: 0L
            return mapOf(
                "durationMs" to durationMs,
                "title" to retriever.text(MediaMetadataRetriever.METADATA_KEY_TITLE),
                "artist" to (
                    retriever.text(MediaMetadataRetriever.METADATA_KEY_ARTIST)
                        ?: retriever.text(MediaMetadataRetriever.METADATA_KEY_ALBUMARTIST)
                        ?: retriever.text(MediaMetadataRetriever.METADATA_KEY_AUTHOR)
                    ),
                "album" to retriever.text(MediaMetadataRetriever.METADATA_KEY_ALBUM),
                "cover" to retriever.embeddedPicture?.let { cover(it, maxSize) },
            )
        } finally {
            retriever.release()
        }
    }

    private fun MediaMetadataRetriever.text(key: Int): String? =
        extractMetadata(key)?.trim()?.takeIf { it.isNotEmpty() }

    private fun cover(bytes: ByteArray, maxSize: Int): ByteArray? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= maxSize && bounds.outHeight / (sample * 2) >= maxSize) {
            sample *= 2
        }
        val decoded = BitmapFactory.decodeByteArray(
            bytes,
            0,
            bytes.size,
            BitmapFactory.Options().apply { inSampleSize = sample },
        ) ?: return null
        val side = maxOf(decoded.width, decoded.height)
        val scaled = if (side > maxSize) {
            Bitmap.createScaledBitmap(
                decoded,
                decoded.width * maxSize / side,
                decoded.height * maxSize / side,
                true,
            )
        } else {
            decoded
        }
        val output = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, output)
        if (scaled !== decoded) scaled.recycle()
        decoded.recycle()
        return output.toByteArray()
    }

    private companion object {
        const val CHANNEL = "uz.freyzan.mdocumentsmanager/audio"
        const val DEFAULT_SIZE = 512
        const val JPEG_QUALITY = 86
    }
}
