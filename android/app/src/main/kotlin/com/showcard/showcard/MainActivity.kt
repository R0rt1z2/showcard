package com.showcard.showcard

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private var pendingBytes: ByteArray? = null
    private var pendingName: String? = null
    private var pendingMime: String? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "showcard/export")
            .setMethodCallHandler { call, result ->
                if (call.method != "saveToGallery") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val bytes = call.argument<ByteArray>("bytes")
                val name = call.argument<String>("name") ?: "showcard.png"
                val mime = call.argument<String>("mimeType") ?: "image/png"
                if (bytes == null) {
                    result.error("invalid", "No image data", null)
                    return@setMethodCallHandler
                }
                if (Build.VERSION.SDK_INT < 29 &&
                    checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED
                ) {
                    pendingBytes = bytes
                    pendingName = name
                    pendingMime = mime
                    pendingResult = result
                    requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), 4401)
                } else {
                saveToGallery(bytes, name, mime, result)
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 4401) return
        val result = pendingResult ?: return
        val bytes = pendingBytes ?: return
        val name = pendingName ?: "showcard.png"
        val mime = pendingMime ?: "image/png"
        pendingResult = null
        pendingBytes = null
        if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            saveToGallery(bytes, name, mime, result)
        } else {
            result.error("permission_denied", "Storage permission is needed to save to the gallery.", null)
        }
    }

    private fun saveToGallery(bytes: ByteArray, name: String, mime: String, result: MethodChannel.Result) {
        try {
            val saved: String = if (Build.VERSION.SDK_INT >= 29) {
                val video = mime.startsWith("video/")
                val collection = if (video) {
                    MediaStore.Video.Media.EXTERNAL_CONTENT_URI
                } else {
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                }
                val values = ContentValues().apply {
                    put(
                        if (video) MediaStore.Video.Media.DISPLAY_NAME
                        else MediaStore.Images.Media.DISPLAY_NAME,
                        name
                    )
                    put(
                        if (video) MediaStore.Video.Media.MIME_TYPE
                        else MediaStore.Images.Media.MIME_TYPE,
                        mime
                    )
                    put(
                        if (video) MediaStore.Video.Media.RELATIVE_PATH
                        else MediaStore.Images.Media.RELATIVE_PATH,
                        (if (video) Environment.DIRECTORY_MOVIES
                        else Environment.DIRECTORY_PICTURES) + File.separator + "Showcard"
                    )
                    put(
                        if (video) MediaStore.Video.Media.IS_PENDING
                        else MediaStore.Images.Media.IS_PENDING,
                        1
                    )
                }
                val uri = contentResolver.insert(collection, values)
                    ?: throw IllegalStateException("Could not create the gallery entry.")
                contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                    ?: throw IllegalStateException("Could not open the gallery file.")
                values.clear()
                if (video) {
                    values.put(MediaStore.Video.Media.IS_PENDING, 0)
                } else {
                    values.put(MediaStore.Images.Media.IS_PENDING, 0)
                }
                contentResolver.update(uri, values, null, null)
                "${if (video) "Movies" else "Pictures"}/Showcard/$name"
            } else {
                val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "Showcard")
                if (!dir.exists()) dir.mkdirs()
                val file = File(dir, name)
                FileOutputStream(file).use { it.write(bytes) }
                file.absolutePath
            }
            result.success(saved)
        } catch (error: Exception) {
            result.error("save_failed", error.message ?: "Could not save the image.", null)
        }
    }
}
