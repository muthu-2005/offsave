package com.offsave

import android.content.Context
import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.media.MediaMetadataRetriever
import android.net.Uri
import java.io.ByteArrayOutputStream
import kotlin.math.max
import kotlin.math.roundToInt

/** Decodes thumbnails and metadata. Results stay in memory; nothing is cached to disk. */
class MediaInspector(private val context: Context) {

    /** JPEG or PNG bytes whose longer edge is at most [edge] pixels. */
    fun image(uri: Uri, video: Boolean, edge: Int): ByteArray {
        val bitmap = try {
            if (video) videoFrame(uri, edge) else decodeImage(uri, edge)
        } catch (e: OffsaveException) {
            throw e
        } catch (e: Exception) {
            throw OffsaveException(OffsaveException.UNREADABLE, "This file could not be read.", e)
        }
        val format = if (bitmap.hasAlpha()) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG
        return ByteArrayOutputStream().use {
            bitmap.compress(format, 88, it)
            bitmap.recycle()
            it.toByteArray()
        }
    }

    fun metadata(uri: Uri, video: Boolean): Map<String, Any?> = try {
        if (video) {
            withRetriever(uri) { retriever ->
                fun number(key: Int) = retriever.extractMetadata(key)?.toLongOrNull()
                val rotated = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION) in setOf(90L, 270L)
                val width = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
                val height = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
                mapOf(
                    "width" to if (rotated) height else width,
                    "height" to if (rotated) width else height,
                    "durationMs" to number(MediaMetadataRetriever.METADATA_KEY_DURATION),
                )
            }
        } else {
            var width = 0
            var height = 0
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(context.contentResolver, uri)) { decoder, info, _ ->
                width = info.size.width
                height = info.size.height
                decoder.setTargetSize(1, 1)
            }.recycle()
            mapOf("width" to width.toLong(), "height" to height.toLong(), "durationMs" to null)
        }
    } catch (e: Exception) {
        throw OffsaveException(OffsaveException.UNREADABLE, "This file could not be read.", e)
    }

    private fun decodeImage(uri: Uri, edge: Int): Bitmap =
        ImageDecoder.decodeBitmap(ImageDecoder.createSource(context.contentResolver, uri)) { decoder, info, _ ->
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            val longest = max(info.size.width, info.size.height)
            if (longest > edge) {
                val scale = edge.toFloat() / longest
                decoder.setTargetSize(
                    max(1, (info.size.width * scale).roundToInt()),
                    max(1, (info.size.height * scale).roundToInt()),
                )
            }
        }

    private fun videoFrame(uri: Uri, edge: Int): Bitmap = withRetriever(uri) {
        it.getScaledFrameAtTime(0, MediaMetadataRetriever.OPTION_CLOSEST_SYNC, edge, edge)
    } ?: throw OffsaveException(OffsaveException.UNREADABLE, "No video frame could be read.")

    private fun <T> withRetriever(uri: Uri, block: (MediaMetadataRetriever) -> T): T {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(context, uri)
            return block(retriever)
        } finally {
            retriever.release()
        }
    }
}
