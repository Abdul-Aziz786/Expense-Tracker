package com.expensemanager.expense_manager

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

private const val EXPORT_CHANNEL = "com.expensemanager.expense_manager/export"
private const val REQUEST_WRITE_STORAGE = 9021

private data class PendingExport(
    val fileName: String,
    val folderName: String,
    val content: String,
    val result: MethodChannel.Result,
)

class MainActivity : FlutterFragmentActivity() {
    private var pendingExport: PendingExport? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EXPORT_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "writeDownload") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val fileName = call.argument<String>("fileName")
                val folderName = call.argument<String>("folderName")
                val content = call.argument<String>("content")
                if (fileName.isNullOrBlank() || folderName.isNullOrBlank() || content == null) {
                    result.error("INVALID_ARGUMENT", "Missing export file data", null)
                    return@setMethodCallHandler
                }

                writeDownload(fileName, folderName, content, result)
            }
    }

    private fun writeDownload(
        fileName: String,
        folderName: String,
        content: String,
        result: MethodChannel.Result,
    ) {
        val needsLegacyPermission =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
                checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) !=
                PackageManager.PERMISSION_GRANTED

        if (needsLegacyPermission) {
            pendingExport = PendingExport(fileName, folderName, content, result)
            requestPermissions(
                arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
                REQUEST_WRITE_STORAGE,
            )
            return
        }

        completeDownload(fileName, folderName, content, result)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_WRITE_STORAGE) return

        val pending = pendingExport ?: return
        pendingExport = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            completeDownload(pending.fileName, pending.folderName, pending.content, pending.result)
        } else {
            pending.result.error("PERMISSION_DENIED", "Storage permission denied", null)
        }
    }

    private fun completeDownload(
        fileName: String,
        folderName: String,
        content: String,
        result: MethodChannel.Result,
    ) {
        try {
            result.success(persistDownload(fileName, folderName, content).toString())
        } catch (error: Exception) {
            result.error(
                "WRITE_FAILED",
                error.message ?: "Unable to save export to Downloads",
                null,
            )
        }
    }

    private fun persistDownload(
        fileName: String,
        folderName: String,
        content: String,
    ): Uri {
        val safeFolder = folderName.replace(Regex("[^A-Za-z0-9 _.-]"), "_")
        val safeFile = fileName.replace(Regex("[^A-Za-z0-9._-]"), "_")
        val bytes = content.toByteArray(Charsets.UTF_8)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, safeFile)
                put(MediaStore.Downloads.MIME_TYPE, mimeType(safeFile))
                put(
                    MediaStore.Downloads.RELATIVE_PATH,
                    "${Environment.DIRECTORY_DOWNLOADS}/$safeFolder",
                )
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val uri = contentResolver.insert(
                MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                values,
            ) ?: throw IOException("Could not create download entry")

            try {
                contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                    ?: throw IOException("Could not open download for writing")
            } catch (error: Exception) {
                contentResolver.delete(uri, null, null)
                throw error
            }

            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
            return uri
        }

        val downloads = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS,
        )
        val folder = File(downloads, safeFolder)
        if (!folder.exists() && !folder.mkdirs()) {
            throw IOException("Could not create export folder")
        }
        val file = File(folder, safeFile)
        file.outputStream().use { it.write(bytes) }
        return Uri.fromFile(file)
    }

    private fun mimeType(fileName: String): String = when {
        fileName.endsWith(".json", ignoreCase = true) -> "application/json"
        fileName.endsWith(".csv", ignoreCase = true) -> "text/csv"
        else -> "application/octet-stream"
    }
}
