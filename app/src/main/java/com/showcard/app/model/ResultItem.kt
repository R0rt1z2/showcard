package com.showcard.app.model

data class ResultItem(
    val id: String,
    val title: String,
    val subtitle: String = "",
    val image: String? = null,
    val typeLabel: String = "",
    val overview: String = "",
    val releaseYear: String = "",
    val genres: String = ""
)
