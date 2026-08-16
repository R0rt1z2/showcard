package com.showcard.app.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "cards")
data class CardEntity(
    @PrimaryKey(autoGenerate = true) val id: Int = 0,
    val title: String,
    val subtitle: String,
    val category: String,
    val genres: String,
    val imageUrl: String?,
    val overview: String,
    
    val aspectRatio: Float,
    val canvasW: Float,
    val canvasH: Float,
    val frameHeight: Float,
    val posterScale: Float,
    val posterX: Float,
    val posterY: Float,
    val textPos: String,
    val cardCorner: Float,
    val posterCorner: Float,
    val windowCorner: Float,

    val bgType: String,
    val bgBlur: Float,
    val bgZoom: Float,
    val bgOpacity: Float,
    val solidBgColor: Long,
    val bgGradientStart: Long,
    val bgGradientEnd: Long,
    
    val titleSize: Float,
    val subtitleSize: Float,
    val categorySize: Float,
    val genresSize: Float,
    val descSize: Float,
    
    val titleAlign: String,
    val categoryAlign: String,
    val genresAlign: String,
    
    val titleSpacing: Float,
    val subtitleSpacing: Float,
    val categorySpacing: Float,
    val genresSpacing: Float,
    
    val titleColor: Long,
    val textGradientStart: Long,
    val textGradientEnd: Long,
    
    val useGradientText: Boolean,
    val showDesc: Boolean,
    val showCategoryLine: Boolean,
    val applyFontToAll: Boolean,
    
    val fontType: String, // "Default", "Sans", "Serif", "Mono"
    val customFontUri: String?,
    
    val isDraft: Boolean = false,
    val draftCategory: String? = null, // "movie", "music", "game"
    val thumbnailPath: String? = null,
    val lastModified: Long = System.currentTimeMillis()
)
