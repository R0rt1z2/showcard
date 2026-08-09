package com.showcard.app.data

import retrofit2.http.GET
import retrofit2.http.Query

data class TMDBMultiSearchResponse(val results: List<TMDBMultiResult>?)

data class TMDBMultiResult(
    val id: Int,
    val media_type: String?,
    val title: String?,
    val name: String?,
    val overview: String?,
    val poster_path: String?,
    val release_date: String?,
    val first_air_date: String?,
    val genre_ids: List<Int>?
)

interface TMDBApi {
    @GET("search/multi")
    suspend fun searchMulti(@Query("api_key") apiKey: String, @Query("query") query: String): TMDBMultiSearchResponse
}
