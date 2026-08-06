package com.showcard.app.data

import retrofit2.http.GET
import retrofit2.http.Path
import retrofit2.http.Query

data class DeezerSearchResponse(val data: List<DeezerTrackResponse>?)

data class DeezerTrackResponse(
    val id: Long,
    val title: String?,
    val artist: DeezerArtist?,
    val album: DeezerAlbum?,
    val release_date: String?
) {
    data class DeezerArtist(val name: String?)
    data class DeezerAlbum(val title: String?, val cover_xl: String?)
}

interface DeezerApi {
    @GET("track/{id}")
    suspend fun getTrack(@Path("id") id: String): DeezerTrackResponse

    @GET("search")
    suspend fun search(@Query("q") query: String): DeezerSearchResponse
}
