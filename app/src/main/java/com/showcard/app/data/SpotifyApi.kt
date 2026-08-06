package com.showcard.app.data

import retrofit2.http.*

data class SpotifyTokenResponse(val access_token: String, val token_type: String, val expires_in: Int)

data class SpotifyTrackResponse(
    val id: String,
    val name: String?,
    val artists: List<SpotifyArtist>?,
    val album: SpotifyAlbum?
) {
    data class SpotifyArtist(val name: String?)
    data class SpotifyAlbum(
        val name: String?,
        val images: List<SpotifyImage>?,
        val release_date: String?
    )
    data class SpotifyImage(val url: String?, val height: Int?, val width: Int?)
}

interface SpotifyAuthApi {
    @FormUrlEncoded
    @POST("api/token")
    suspend fun getToken(
        @Header("Authorization") auth: String,
        @Field("grant_type") grantType: String = "client_credentials"
    ): SpotifyTokenResponse
}

interface SpotifyApi {
    @GET("v1/tracks/{id}")
    suspend fun getTrack(
        @Header("Authorization") auth: String,
        @Path("id") id: String
    ): SpotifyTrackResponse
}
