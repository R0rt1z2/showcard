package com.showcard.app.utils

import android.content.Context
import android.net.Uri
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import java.io.File
import java.io.FileOutputStream

object FontUtils {
    fun loadFontFromUri(context: Context, uri: Uri): FontFamily? {
        return try {
            val contentResolver = context.contentResolver
            val fileName = "custom_font_${System.currentTimeMillis()}.ttf"
            val file = File(context.filesDir, fileName)
            
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(file).use { output ->
                    input.copyTo(output)
                }
            }
            
            if (file.exists()) {
                FontFamily(Font(file))
            } else {
                null
            }
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }
}
