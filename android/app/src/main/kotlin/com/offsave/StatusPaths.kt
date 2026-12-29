package com.offsave

/** The two WhatsApp editions and where each one keeps viewed statuses. */
enum class StatusSource(val id: String, val packageName: String, private val folder: String) {
    PERSONAL("personal", "com.whatsapp", "WhatsApp"),
    BUSINESS("business", "com.whatsapp.w4b", "WhatsApp Business");

    /** Known locations relative to a storage volume, current layout first. */
    val knownPaths: List<String>
        get() = listOf(
            "Android/media/$packageName/$folder/Media/.Statuses",
            "$folder/Media/.Statuses",
        )

    /** The nearest folder that is not hidden, for pickers that will not show `.Statuses`. */
    val visiblePath: String get() = "Android/media/$packageName"

    companion object {
        fun fromId(id: String?): StatusSource =
            entries.firstOrNull { it.id == id } ?: throw IllegalArgumentException("Unknown source: $id")
    }
}

/** Pure path logic for turning whatever folder the user granted into status-folder candidates. */
object StatusPaths {
    sealed interface Match {
        /** The grant is, or contains, a status folder. Candidates are document IDs, best first. */
        data class Candidates(val documentIds: List<String>) : Match

        /** The grant belongs to the other WhatsApp edition. */
        data object OtherSource : Match

        data object Unrelated : Match
    }

    /**
     * [treeDocumentId] looks like `primary:Android/media/com.whatsapp`. Android scopes the grant
     * to that folder, so only paths equal to it or beneath it are usable.
     */
    fun match(source: StatusSource, treeDocumentId: String): Match {
        val volume = treeDocumentId.substringBefore(':', "")
        val granted = treeDocumentId.substringAfter(':').trim('/')
        if (volume.isEmpty()) return Match.Unrelated

        val candidates = source.reachableFrom(granted)
        if (candidates.isNotEmpty()) return Match.Candidates(candidates.map { "$volume:$it" })

        val other = StatusSource.entries.first { it != source }
        if (other.reachableFrom(granted).isNotEmpty()) return Match.OtherSource

        // Cloned apps and multi-account layouts keep `.Statuses` in places we cannot list up front.
        if (granted.substringAfterLast('/').equals(".Statuses", ignoreCase = true)) {
            return Match.Candidates(listOf("$volume:$granted"))
        }
        return Match.Unrelated
    }

    private fun StatusSource.reachableFrom(granted: String): List<String> = knownPaths.filter {
        granted.isEmpty() || it.equals(granted, ignoreCase = true) ||
            it.startsWith("$granted/", ignoreCase = true)
    }
}

object MediaTypes {
    private val images = mapOf(
        "jpg" to "image/jpeg", "jpeg" to "image/jpeg", "png" to "image/png",
        "webp" to "image/webp", "gif" to "image/gif", "heic" to "image/heic",
    )
    private val videos = mapOf(
        "mp4" to "video/mp4", "3gp" to "video/3gpp", "mkv" to "video/x-matroska",
        "webm" to "video/webm", "mov" to "video/quicktime",
    )

    /** MIME type from the extension, so MediaStore never appends a second one; null if not media. */
    fun mimeFor(name: String): String? {
        val extension = name.substringAfterLast('.', "").lowercase()
        return images[extension] ?: videos[extension]
    }

    fun isVideo(mime: String): Boolean = mime.startsWith("video/")
}
