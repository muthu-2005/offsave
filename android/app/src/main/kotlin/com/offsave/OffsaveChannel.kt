package com.offsave

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.edit
import androidx.core.net.toUri
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** The single bridge between Flutter and Android. Storage work runs off the main thread. */
class OffsaveChannel(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "com.offsave/native")
    private val statuses = SafStatusStore(activity.applicationContext)
    private val saved = SavedMediaStore(activity.applicationContext)
    private val inspector = MediaInspector(activity.applicationContext)
    private val prefs = activity.getSharedPreferences("offsave_ui", Activity.MODE_PRIVATE)

    private val main = Handler(Looper.getMainLooper())
    /** One thread: saves must not race each other's duplicate check. */
    private val storage: ExecutorService = Executors.newSingleThreadExecutor()
    private val decoding: ExecutorService = Executors.newFixedThreadPool(3)

    private var pendingPick: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        storage.shutdown()
        decoding.shutdownNow()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getSettings" -> result.reply {
                mapOf(
                    "activeSource" to prefs.getString("activeSource", StatusSource.PERSONAL.id),
                    "setupDone" to prefs.getBoolean("setupDone", false),
                )
            }
            "setActiveSource" -> result.reply {
                prefs.edit { putString("activeSource", call.source().id) }
            }
            "setSetupDone" -> result.reply { prefs.edit { putBoolean("setupDone", true) } }
            "pickFolder" -> pickFolder(call, result)
            "forgetFolder" -> storage.run(result) { statuses.forget(call.source()) }
            "sourceInfo" -> storage.run(result) { sourceInfo(call.source()) }
            "listStatuses" -> storage.run(result) { statuses.list(call.source()) }
            "saveMedia" -> storage.run(result) { saved.save(call.uri(), call.required("name")) }
            "listSaved" -> storage.run(result) { saved.list() }
            "deleteSaved" -> storage.run(result) { saved.delete(call.uri()) }
            "readImage" -> decoding.run(result) {
                inspector.image(call.uri(), call.required("video"), call.required("edge"))
            }
            "readMetadata" -> decoding.run(result) { inspector.metadata(call.uri(), call.required("video")) }
            "storageInfo" -> storage.run(result) {
                mapOf("free" to saved.freeBytes(), "total" to saved.totalBytes())
            }
            "appVersion" -> result.reply {
                activity.packageManager.getPackageInfo(activity.packageName, 0).versionName
            }
            "share" -> result.reply { share(call.required("uris"), call.required("mimeType")) }
            "openWith" -> result.reply { openWith(call.uri(), call.required("mimeType")) }
            "openWhatsApp" -> result.reply { openWhatsApp(call.source()) }
            else -> result.notImplemented()
        }
    }

    private fun pickFolder(call: MethodCall, result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error(OffsaveException.BUSY, "The folder picker is already open.", null)
            return
        }
        try {
            val source = call.source()
            // Kept on disk so a pick survives Android killing the app behind the picker.
            prefs.edit { putString(PENDING_SOURCE, source.id) }
            pendingPick = result
            @Suppress("DEPRECATION")
            activity.startActivityForResult(
                statuses.pickerIntent(source, call.argument<Boolean>("visibleParent") ?: false), PICK_FOLDER
            )
        } catch (_: ActivityNotFoundException) {
            pendingPick = null
            result.error(OffsaveException.PICKER_UNAVAILABLE, "This device has no folder picker.", null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_FOLDER) return false
        val result = pendingPick
        pendingPick = null
        val source = prefs.getString(PENDING_SOURCE, null)
        prefs.edit { remove(PENDING_SOURCE) }
        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null || source == null) {
            result?.success(false)
            return true
        }
        val accept = {
            statuses.accept(StatusSource.fromId(source), tree)
            true
        }
        if (result != null) result.reply(accept) else runCatching(accept)
        return true
    }

    private fun sourceInfo(source: StatusSource) = mapOf(
        "installed" to isInstalled(source),
        "configured" to statuses.isConfigured(source),
        "permitted" to statuses.hasPermission(source),
        "folder" to statuses.grantedFolderLabel(source),
    )

    private fun isInstalled(source: StatusSource) =
        activity.packageManager.getLaunchIntentForPackage(source.packageName) != null

    private fun share(uris: List<String>, mimeType: String) {
        val streams = ArrayList(uris.map { it.toUri() })
        val send = if (streams.size == 1) {
            Intent(Intent.ACTION_SEND).putExtra(Intent.EXTRA_STREAM, streams.first())
        } else {
            Intent(Intent.ACTION_SEND_MULTIPLE).putParcelableArrayListExtra(Intent.EXTRA_STREAM, streams)
        }
        send.type = mimeType
        send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        send.clipData = ClipData.newRawUri(null, streams.first()).apply {
            streams.drop(1).forEach { addItem(ClipData.Item(it)) }
        }
        activity.startActivity(Intent.createChooser(send, null))
    }

    private fun openWith(uri: Uri, mimeType: String) {
        val view = Intent(Intent.ACTION_VIEW).setDataAndType(uri, mimeType)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        try {
            activity.startActivity(view)
        } catch (e: ActivityNotFoundException) {
            throw OffsaveException(OffsaveException.NO_APP, "No installed app can open this file.", e)
        }
    }

    private fun openWhatsApp(source: StatusSource) {
        val launch = activity.packageManager.getLaunchIntentForPackage(source.packageName)
            ?: throw OffsaveException(OffsaveException.NO_APP, "This WhatsApp edition is not installed.")
        activity.startActivity(launch)
    }

    private fun MethodCall.source() = StatusSource.fromId(argument("source"))
    private fun MethodCall.uri(): Uri = required<String>("uri").toUri()
    private fun <T> MethodCall.required(key: String): T =
        argument<T>(key) ?: throw IllegalArgumentException("Missing argument: $key")

    private fun ExecutorService.run(result: MethodChannel.Result, block: () -> Any?) = execute {
        val outcome = runCatching(block)
        main.post { result.deliver(outcome) }
    }

    private fun MethodChannel.Result.reply(block: () -> Any?) = deliver(runCatching(block))

    private fun MethodChannel.Result.deliver(outcome: Result<Any?>) = outcome.fold(
        onSuccess = { success(if (it == Unit) null else it) },
        onFailure = {
            if (it is OffsaveException) {
                error(it.code, it.message, null)
            } else {
                Log.e("Offsave", "Native call failed", it)
                error("UNEXPECTED", it.message, null)
            }
        },
    )

    private companion object {
        const val PICK_FOLDER = 0x0FF5
        const val PENDING_SOURCE = "pendingSource"
    }
}
