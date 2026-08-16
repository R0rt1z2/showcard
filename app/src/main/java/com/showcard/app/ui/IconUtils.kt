package com.showcard.app.ui

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*

fun getIconForName(name: String) = when (name) {
    "Star" -> Icons.Default.Star
    "Book" -> Icons.Default.Book
    "Favorite" -> Icons.Default.Favorite
    "Movie" -> Icons.Default.Movie
    "MusicNote" -> Icons.Default.MusicNote
    "SportsEsports" -> Icons.Default.SportsEsports
    "Tv" -> Icons.Default.Tv
    "Album" -> Icons.Default.Album
    else -> Icons.Default.Folder
}
