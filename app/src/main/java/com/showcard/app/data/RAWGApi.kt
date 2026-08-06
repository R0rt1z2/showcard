package com.showcard.app.data

import retrofit2.http.GET
import retrofit2.http.Query

data class RAWGResponse(val results: List<RAWGGame>?)

data class RAWGGame(val id: Int, val name: String?, val background_image: String?, val rating: Float?, val released: String?)

interface RAWGApi {
    @GET("games")
    suspend fun searchGames(@Query("key") key: String, @Query("search") search: String): RAWGResponse
}
