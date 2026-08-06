package com.showcard.app.data

import com.showcard.app.data.model.ChangelogResponse
import retrofit2.http.GET
import retrofit2.http.Url

interface ChangelogApi {
    @GET
    suspend fun getChangelog(@Url url: String): ChangelogResponse
}
