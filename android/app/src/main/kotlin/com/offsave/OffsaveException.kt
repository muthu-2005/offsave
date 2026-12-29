package com.offsave

/** A failure the UI knows how to explain. [code] is part of the channel contract. */
class OffsaveException(val code: String, message: String, cause: Throwable? = null) :
    Exception(message, cause) {
    companion object {
        const val NOT_CONFIGURED = "NOT_CONFIGURED"
        const val PERMISSION_LOST = "PERMISSION_LOST"
        const val FOLDER_MISSING = "FOLDER_MISSING"
        const val WRONG_FOLDER = "WRONG_FOLDER"
        const val WRONG_ACCOUNT = "WRONG_ACCOUNT"
        const val PICKER_UNAVAILABLE = "PICKER_UNAVAILABLE"
        const val SOURCE_GONE = "SOURCE_GONE"
        const val NO_SPACE = "NO_SPACE"
        const val WRITE_FAILED = "WRITE_FAILED"
        const val NO_APP = "NO_APP"
        const val BUSY = "BUSY"
        const val UNREADABLE = "UNREADABLE"
    }
}
