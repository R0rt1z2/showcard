package com.showcard.app.data

import retrofit2.http.*

data class TwitchTokenResponse(
    val access_token: String,
    val expires_in: Long,
    val token_type: String
)

interface TwitchAuthApi {
    @POST("oauth2/token")
    suspend fun getToken(
        @Query("client_id") clientId: String,
        @Query("client_secret") clientSecret: String,
        @Query("grant_type") grantType: String = "client_credentials"
    ): TwitchTokenResponse
}

data class IGDBGame(
    val id: Long,
    val name: String? = null,
    val summary: String? = null,
    val first_release_date: Long? = null,
    val cover: IGDBCover? = null,
    val genres: List<IGDBGenre>? = null,
    val platforms: List<IGDBPlatform>? = null,
    val rating: Float? = null
)

data class IGDBPlatform(
    val id: Long,
    val name: String
)

data class IGDBCover(
    val id: Long,
    val url: String
)

data class IGDBGenre(
    val id: Long,
    val name: String
)

interface IGDBApi {
    @POST("games")
    suspend fun searchGames(
        @Header("Client-ID") clientId: String,
        @Header("Authorization") authHeader: String,
        @Body query: okhttp3.RequestBody
    ): List<IGDBGame>
}
