package com.showcard.app.data.model

data class ChangelogResponse(
    val channelUrl: String? = null,
    val changelogs: List<ChangelogEntry>?
)

data class ChangelogEntry(
    val versionCode: Int = 0,
    val versionName: String? = null,
    val title: String? = null,
    val items: List<String?>? = null
)
