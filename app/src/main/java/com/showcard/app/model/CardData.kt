package com.showcard.app.model

data class CardData(
    val id: Int = 0,
    val title: String,
    val subtitle: String,
    val category: String,
    val genres: String,
    val imageUrl: String?,
    val overview: String,
    
    val aspectRatio: Float = 9f / 16f,
    val canvasW: Float = 380f,
    val canvasH: Float = 675f,
    val frameHeight: Float = 350f,
    val posterScale: Float = 1.3f,
    val posterX: Float = 0f,
    val posterY: Float = 0f,
    val textPos: String = "bottom",
    val cardCorner: Float = 40f,
    val posterCorner: Float = 24f,
    val windowCorner: Float = 30f,

    val bgType: String = "blur",
    val bgBlur: Float = 60f,
    val bgZoom: Float = 1.5f,
    val bgOpacity: Float = 0.4f,
    val solidBgColor: Long = 0xFF121212,
    val bgGradientStart: Long = 0xFF000000,
    val bgGradientEnd: Long = 0xFF2C2C2C,
    
    val titleSize: Float = 30f,
    val subtitleSize: Float = 14f,
    val categorySize: Float = 10f,
    val genresSize: Float = 10f,
    val descSize: Float = 12f,
    
    val titleAlign: String = "Start",
    val categoryAlign: String = "Start",
    val genresAlign: String = "Start",
    
    val titleSpacing: Float = 0f,
    val subtitleSpacing: Float = 0f,
    val categorySpacing: Float = 3f,
    val genresSpacing: Float = 1f,
    
    val titleColor: Long = 0xFFFFFFFF,
    val textGradientStart: Long = 0xFFE11D48,
    val textGradientEnd: Long = 0xFF0EA5E9,
    
    val useGradientText: Boolean = false,
    val showDesc: Boolean = false,
    val showCategoryLine: Boolean = true,
    val applyFontToAll: Boolean = false,
    
    val fontType: String = "Default",
    val customFontUri: String? = null,
    
    val isDraft: Boolean = false,
    val draftCategory: String? = null,
    val thumbnailPath: String? = null,
    val lastModified: Long = System.currentTimeMillis()
)
