package com.showcard.app.data

import retrofit2.http.GET
import retrofit2.http.Query

data class ITunesSearchResponse(val resultCount: Int, val results: List<ITunesTrack>?)

data class ITunesTrack(
    val trackId: Long?,
    val collectionId: Long?,
    val trackName: String?,
    val collectionName: String?,
    val artistName: String?,
    val artworkUrl100: String?,
    val releaseDate: String?,
    val primaryGenreName: String?
)

interface ITunesApi {
    @GET("search")
    suspend fun searchTracks(@Query("term") term: String, @Query("entity") entity: String = "musicTrack,album", @Query("limit") limit: Int = 40): ITunesSearchResponse
}
