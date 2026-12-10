package com.sho.fingertip.pie.pro

import android.Manifest
import android.app.Activity
import android.content.ContentValues
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class NetworkHarBridge(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val executor = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val files = mutableMapOf<String, Uri>()
    private data class PendingWrite(val id: String, val content: String, val finished: Boolean, val result: MethodChannel.Result)
    private var pendingPermission: PendingWrite? = null
    private var permissionDenied = false

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "write") return result.notImplemented()
        val id = call.argument<String>("id")
        val content = call.argument<String>("content")
        val finished = call.argument<Boolean>("finished") ?: false
        if (id == null || !id.matches(Regex("[0-9]+-[0-9]+")) || content == null) {
            return result.error("invalid_argument", "Invalid HAR record", null)
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
            activity.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
            if (permissionDenied || pendingPermission != null) {
                return result.error("permission_denied", "Downloads access denied", null)
            }
            pendingPermission = PendingWrite(id, content, finished, result)
            activity.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), REQUEST_STORAGE)
            return
        }
        write(id, content, finished, result)
    }

    fun onPermissionsResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != REQUEST_STORAGE) return
        val pending = pendingPermission ?: return
        pendingPermission = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            write(pending.id, pending.content, pending.finished, pending.result)
        } else {
            permissionDenied = true
            pending.result.error("permission_denied", "Downloads access denied", null)
        }
    }

    private fun write(id: String, content: String, finished: Boolean, result: MethodChannel.Result) {
        executor.execute {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val uri = files[id] ?: createDownload(id).also { files[id] = it }
                    activity.contentResolver.openOutputStream(uri, "wt")!!.use {
                        it.write(content.toByteArray(Charsets.UTF_8))
                    }
                    if (finished) files.remove(id)
                } else {
                    @Suppress("DEPRECATION")
                    val directory = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), "FingertipPie-HAR")
                    check(directory.isDirectory || directory.mkdirs())
                    File(directory, "$id.har").writeText(content, Charsets.UTF_8)
                }
                main.post { result.success(null) }
            } catch (error: Exception) {
                main.post { result.error("write_failed", error.javaClass.simpleName, null) }
            }
        }
    }

    private fun createDownload(id: String): Uri {
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, "$id.har")
            put(MediaStore.MediaColumns.MIME_TYPE, "application/octet-stream")
            put(MediaStore.MediaColumns.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/FingertipPie-HAR")
        }
        return checkNotNull(activity.contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values))
    }

    fun dispose() {
        pendingPermission?.result?.error("unavailable", "Activity closed", null)
        pendingPermission = null
        executor.shutdown()
    }

    companion object {
        private const val REQUEST_STORAGE = 4703
    }
}
