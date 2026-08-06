package com.showcard.app.data

import retrofit2.http.GET
import retrofit2.http.Query

import com.google.gson.annotations.SerializedName

data class LastFmRecentTracksResponse(
    val recenttracks: LastFmRecentTracks?,
    val error: Int? = null,
    val message: String? = null
)
data class LastFmRecentTracks(val track: List<LastFmTrack>?)
data class LastFmTrack(
    val name: String?,
    val artist: LastFmArtist?,
    val image: List<LastFmImage>?,
    val date: LastFmDate?,
    val attr: LastFmAttr?
) {
    data class LastFmAttr(
        @SerializedName("@attr")
        val nowplaying: String?
    )
    data class LastFmArtist(
        @SerializedName("#text")
        val text: String?
    )
    data class LastFmImage(
        @SerializedName("#text")
        val text: String?,
        val size: String?
    )
    data class LastFmDate(
        @SerializedName("#text")
        val text: String?
    )
}

interface LastFmApi {
    @GET("2.0/?method=user.getrecenttracks")
    suspend fun getRecentTracks(
        @Query("user") user: String,
        @Query("api_key") apiKey: String,
        @Query("limit") limit: Int = 1,
        @Query("format") format: String = "json"
    ): LastFmRecentTracksResponse
}
