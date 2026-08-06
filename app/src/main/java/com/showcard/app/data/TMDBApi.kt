package com.showcard.app.data

import retrofit2.http.GET
import retrofit2.http.Query

data class TMDBSearchResponse(val results: List<TMDBMovie>?)

data class TMDBMovie(
    val id: Int,
    val title: String?,
    val overview: String?,
    val poster_path: String?,
    val release_date: String?,
    val genre_ids: List<Int>?
)

interface TMDBApi {
    @GET("search/movie")
    suspend fun searchMovies(@Query("api_key") apiKey: String, @Query("query") query: String): TMDBSearchResponse
}
