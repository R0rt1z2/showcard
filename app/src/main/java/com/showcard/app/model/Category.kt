package com.showcard.app.model

data class Category(
    val id: String,
    val name: String,
    val iconName: String,
    val colorToken: String,
    val isCustom: Boolean = true
) {
    companion object {
        val ALL = Category("all", "ALL", "AllInclusive", "0xFF000000", false)
        val MOVIE = Category("movie", "MOVIE", "Movie", "0xFFE11D48", false)
        val MUSIC = Category("music", "MUSIC", "MusicNote", "0xFF0EA5E9", false)
        val GAME = Category("game", "GAME", "SportsEsports", "0xFF10B981", false)
        
        val TV_SERIES = Category("movie", "TV SERIES", "Tv", "0xFFE11D48", false)
        val SONG = Category("music", "SONG", "MusicNote", "0xFF0EA5E9", false)
        val ALBUM = Category("music", "ALBUM", "Album", "0xFF0EA5E9", false)

        val TABS = listOf(MOVIE, MUSIC, GAME)
        val PRESETS = listOf(MOVIE, TV_SERIES, MUSIC, SONG, ALBUM, GAME)
        val BUILT_IN = PRESETS
    }
}
