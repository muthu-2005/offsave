package com.offsave

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import androidx.core.content.edit
import androidx.core.net.toUri
import java.io.FileNotFoundException

/** Owns folder grants made through the Storage Access Framework, and reads statuses through them. */
class SafStatusStore(private val context: Context) {
    private val resolver = context.contentResolver
    private val prefs = context.getSharedPreferences("offsave_sources", Context.MODE_PRIVATE)

    fun pickerIntent(source: StatusSource, visibleParent: Boolean): Intent {
        val path = if (visibleParent) source.visiblePath else source.knownPaths.first()
        return Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
            )
            putExtra(
                DocumentsContract.EXTRA_INITIAL_URI,
                DocumentsContract.buildDocumentUri(EXTERNAL_STORAGE, "primary:$path"),
            )
        }
    }

    /** Validates the picked folder, then persists read access to it. */
    fun accept(source: StatusSource, tree: Uri) {
        val match = if (tree.authority == EXTERNAL_STORAGE) {
            StatusPaths.match(source, DocumentsContract.getTreeDocumentId(tree))
        } else {
            StatusPaths.Match.Unrelated
        }
        when (match) {
            is StatusPaths.Match.Candidates -> Unit
            StatusPaths.Match.OtherSource -> throw OffsaveException(
                OffsaveException.WRONG_ACCOUNT, "That folder belongs to the other WhatsApp edition."
            )
            StatusPaths.Match.Unrelated -> throw OffsaveException(
                OffsaveException.WRONG_FOLDER, "That folder does not contain WhatsApp statuses."
            )
        }
        resolver.takePersistableUriPermission(tree, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        val previous = treeFor(source)
        prefs.edit { putString(source.id, tree.toString()) }
        if (previous != null && previous != tree) releaseIfUnused(previous)
    }

    fun forget(source: StatusSource) {
        val tree = treeFor(source) ?: return
        prefs.edit { remove(source.id) }
        releaseIfUnused(tree)
    }

    fun isConfigured(source: StatusSource) = treeFor(source) != null

    fun hasPermission(source: StatusSource): Boolean {
        val tree = treeFor(source) ?: return false
        return resolver.persistedUriPermissions.any { it.uri == tree && it.isReadPermission }
    }

    fun grantedFolderLabel(source: StatusSource): String? =
        treeFor(source)?.let { DocumentsContract.getTreeDocumentId(it).substringAfter(':') }

    /** Lists image and video statuses, newest first. */
    fun list(source: StatusSource): List<Map<String, Any?>> {
        val tree = treeFor(source)
            ?: throw OffsaveException(OffsaveException.NOT_CONFIGURED, "No folder has been chosen.")
        if (!hasPermission(source)) throw permissionLost()
        val folder = findStatusFolder(source, tree)
            ?: throw OffsaveException(OffsaveException.FOLDER_MISSING, "The status folder does not exist.")

        val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, folder)
        val items = mutableListOf<Map<String, Any?>>()
        try {
            resolver.query(children, CHILD_COLUMNS, null, null, null)?.use { cursor ->
                while (cursor.moveToNext()) {
                    val name = cursor.getString(1) ?: continue
                    val mime = MediaTypes.mimeFor(name) ?: continue
                    val size = cursor.getLong(2)
                    if (size <= 0L || name.startsWith(".")) continue
                    val uri = DocumentsContract.buildDocumentUriUsingTree(tree, cursor.getString(0))
                    items += mapOf(
                        "uri" to uri.toString(),
                        "name" to name,
                        "mimeType" to mime,
                        "size" to size,
                        "modified" to cursor.getLong(3),
                    )
                }
            } ?: throw OffsaveException(OffsaveException.FOLDER_MISSING, "The status folder could not be opened.")
        } catch (e: SecurityException) {
            throw permissionLost(e)
        }
        return items.sortedByDescending { it["modified"] as Long }
    }

    private fun findStatusFolder(source: StatusSource, tree: Uri): String? {
        val match = StatusPaths.match(source, DocumentsContract.getTreeDocumentId(tree))
        val candidates = (match as? StatusPaths.Match.Candidates)?.documentIds ?: return null
        return candidates.firstOrNull { isDirectory(tree, it) }
    }

    private fun isDirectory(tree: Uri, documentId: String): Boolean = try {
        val uri = DocumentsContract.buildDocumentUriUsingTree(tree, documentId)
        resolver.query(uri, arrayOf(Document.COLUMN_MIME_TYPE), null, null, null)?.use {
            it.moveToFirst() && it.getString(0) == Document.MIME_TYPE_DIR
        } ?: false
    } catch (e: SecurityException) {
        throw permissionLost(e)
    } catch (_: FileNotFoundException) {
        false
    } catch (_: IllegalArgumentException) {
        // The provider wraps FileNotFoundException in this for missing documents.
        false
    }

    private fun treeFor(source: StatusSource): Uri? = prefs.getString(source.id, null)?.toUri()

    private fun releaseIfUnused(tree: Uri) {
        if (StatusSource.entries.any { treeFor(it) == tree }) return
        try {
            resolver.releasePersistableUriPermission(tree, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        } catch (_: SecurityException) {
            // Already revoked by the user or the system.
        }
    }

    private fun permissionLost(cause: Throwable? = null) =
        OffsaveException(OffsaveException.PERMISSION_LOST, "Folder access was removed.", cause)

    private companion object {
        const val EXTERNAL_STORAGE = "com.android.externalstorage.documents"
        val CHILD_COLUMNS = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED,
        )
    }
}
