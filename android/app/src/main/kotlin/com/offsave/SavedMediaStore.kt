package com.offsave

import android.app.RecoverableSecurityException
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Environment
import android.os.StatFs
import android.provider.MediaStore.Downloads
import android.provider.MediaStore.MediaColumns
import android.system.ErrnoException
import android.system.OsConstants
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream

/** Reads and writes `Downloads/Offsave` through MediaStore. Never touches the source files. */
class SavedMediaStore(context: Context) {
    private val resolver = context.contentResolver

    /** Copies [source] and returns the saved URI, or the existing one if identical content is there. */
    fun save(source: Uri, name: String): Map<String, Any?> {
        val mime = MediaTypes.mimeFor(name)
            ?: throw OffsaveException(OffsaveException.UNREADABLE, "Unsupported file type.")
        val size = sizeOf(source)

        findIdentical(source, size)?.let { return mapOf("uri" to it.toString(), "duplicate" to true) }

        if (freeBytes() < size + SPACE_MARGIN) throw noSpace()

        val values = ContentValues().apply {
            put(MediaColumns.DISPLAY_NAME, name)
            put(MediaColumns.MIME_TYPE, mime)
            put(MediaColumns.RELATIVE_PATH, RELATIVE_PATH)
            put(MediaColumns.IS_PENDING, 1)
        }
        val target = try {
            resolver.insert(Downloads.EXTERNAL_CONTENT_URI, values)
        } catch (e: Exception) {
            throw writeFailed(e)
        } ?: throw writeFailed()

        try {
            val written = openSource(source).use { input ->
                (resolver.openOutputStream(target, "w") ?: throw writeFailed()).use { input.copyTo(it, BUFFER) }
            }
            if (written != size) throw writeFailed()
            resolver.update(target, ContentValues().apply { put(MediaColumns.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) {
            // Remove only the incomplete copy this call created.
            runCatching { resolver.delete(target, null, null) }
            throw when {
                e is OffsaveException -> e
                e.isOutOfSpace() -> noSpace(e)
                else -> writeFailed(e)
            }
        }
        return mapOf("uri" to target.toString(), "duplicate" to false)
    }

    /** Files this installation saved, newest first. */
    fun list(): List<Map<String, Any?>> {
        val items = mutableListOf<Map<String, Any?>>()
        val columns = arrayOf(
            MediaColumns._ID, MediaColumns.DISPLAY_NAME, MediaColumns.SIZE, MediaColumns.DATE_ADDED,
        )
        resolver.query(
            Downloads.EXTERNAL_CONTENT_URI, columns,
            "${MediaColumns.RELATIVE_PATH} = ?", arrayOf(RELATIVE_PATH),
            "${MediaColumns.DATE_ADDED} DESC, ${MediaColumns._ID} DESC",
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val name = cursor.getString(1) ?: continue
                val mime = MediaTypes.mimeFor(name) ?: continue
                items += mapOf(
                    "uri" to ContentUris.withAppendedId(Downloads.EXTERNAL_CONTENT_URI, cursor.getLong(0)).toString(),
                    "name" to name,
                    "mimeType" to mime,
                    "size" to cursor.getLong(2),
                    "modified" to cursor.getLong(3) * 1000,
                )
            }
        }
        return items
    }

    /** Deletes a saved copy. Refuses anything that is not a MediaStore download. */
    fun delete(uri: Uri): Boolean {
        require(uri.toString().startsWith(Downloads.EXTERNAL_CONTENT_URI.toString() + "/")) { "Not a saved file" }
        return try {
            resolver.delete(uri, null, null) > 0
        } catch (e: RecoverableSecurityException) {
            throw OffsaveException(OffsaveException.WRITE_FAILED, "Android did not allow this file to be deleted.", e)
        }
    }

    fun freeBytes(): Long = volume().availableBytes

    fun totalBytes(): Long = volume().totalBytes

    @Suppress("DEPRECATION") // Used only to measure the volume, not to access files.
    private fun volume() = StatFs(Environment.getExternalStorageDirectory().path)

    /** Compares content, so renamed copies and the same status from both editions still match. */
    private fun findIdentical(source: Uri, size: Long): Uri? {
        resolver.query(
            Downloads.EXTERNAL_CONTENT_URI, arrayOf(MediaColumns._ID),
            "${MediaColumns.RELATIVE_PATH} = ? AND ${MediaColumns.SIZE} = ?",
            arrayOf(RELATIVE_PATH, size.toString()), null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val candidate = ContentUris.withAppendedId(Downloads.EXTERNAL_CONTENT_URI, cursor.getLong(0))
                val existing = try {
                    resolver.openInputStream(candidate)
                } catch (_: IOException) {
                    null // Row outlived its file.
                } ?: continue
                val same = existing.use { saved -> openSource(source).use { sameContent(it, saved) } }
                if (same) return candidate
            }
        }
        return null
    }

    private fun sizeOf(source: Uri): Long = try {
        resolver.openFileDescriptor(source, "r")?.use { it.statSize } ?: throw sourceGone()
    } catch (e: FileNotFoundException) {
        throw sourceGone(e)
    } catch (e: IllegalArgumentException) {
        throw sourceGone(e)
    } catch (e: SecurityException) {
        throw OffsaveException(OffsaveException.PERMISSION_LOST, "Folder access was removed.", e)
    }

    private fun openSource(source: Uri): InputStream = try {
        resolver.openInputStream(source) ?: throw sourceGone()
    } catch (e: FileNotFoundException) {
        throw sourceGone(e)
    }

    private fun Throwable.isOutOfSpace(): Boolean =
        generateSequence(this) { it.cause }.any { it is ErrnoException && it.errno == OsConstants.ENOSPC }

    private fun sourceGone(cause: Throwable? = null) =
        OffsaveException(OffsaveException.SOURCE_GONE, "This status is no longer on the device.", cause)

    private fun noSpace(cause: Throwable? = null) =
        OffsaveException(OffsaveException.NO_SPACE, "Not enough free storage.", cause)

    private fun writeFailed(cause: Throwable? = null) =
        OffsaveException(OffsaveException.WRITE_FAILED, "The file could not be written.", cause)

    companion object {
        /** MediaStore stores relative paths with a trailing slash. */
        val RELATIVE_PATH = "${Environment.DIRECTORY_DOWNLOADS}/Offsave/"
        private const val SPACE_MARGIN = 5L * 1024 * 1024
        private const val BUFFER = 256 * 1024

        fun sameContent(a: InputStream, b: InputStream): Boolean {
            val left = a.buffered(BUFFER)
            val right = b.buffered(BUFFER)
            while (true) {
                val x = left.read()
                if (x != right.read()) return false
                if (x == -1) return true
            }
        }
    }
}
