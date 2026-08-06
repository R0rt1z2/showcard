package com.showcard.app.data

import retrofit2.http.GET
import retrofit2.http.Path
import retrofit2.http.Query

data class ListenBrainzResponse(val payload: ListenBrainzPayload?)
data class ListenBrainzPayload(val listens: List<ListenBrainzListen>?)
data class ListenBrainzListen(val track_metadata: ListenBrainzTrackMetadata?)
data class ListenBrainzTrackMetadata(
    val track_name: String?,
    val artist_name: String?,
    val release_name: String?,
    val additional_info: ListenBrainzAdditionalInfo?
)
data class ListenBrainzAdditionalInfo(val release_date: String?)

interface ListenBrainzApi {
    @GET("1/user/{username}/listens")
    suspend fun getRecentListens(
        @Path("username") username: String,
        @Query("count") count: Int = 1
    ): ListenBrainzResponse
}
