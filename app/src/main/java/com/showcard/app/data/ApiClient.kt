package com.showcard.app.data

import android.content.Context
import okhttp3.Cache
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.logging.HttpLoggingInterceptor
import com.google.gson.GsonBuilder
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import java.io.File
import java.io.IOException

object ApiClient {
    private var tmdbRetrofit: Retrofit? = null
    private var iTunesRetrofit: Retrofit? = null
    private var igdbRetrofit: Retrofit? = null
    private var twitchAuthRetrofit: Retrofit? = null
    private var lastFmRetrofit: Retrofit? = null
    private var listenBrainzRetrofit: Retrofit? = null
    private var deezerRetrofit: Retrofit? = null
    private var spotifyAuthRetrofit: Retrofit? = null
    private var spotifyRetrofit: Retrofit? = null

    fun init(context: Context) {
        val gson = GsonBuilder().setLenient().create()
        val logging = HttpLoggingInterceptor().apply { level = HttpLoggingInterceptor.Level.BASIC }

        val retryInterceptor = Interceptor { chain ->
            var attempt = 0
            var lastEx: IOException? = null
            while (attempt < 3) {
                try {
                    return@Interceptor chain.proceed(chain.request())
                } catch (e: IOException) {
                    lastEx = e
                    attempt++
                    try { Thread.sleep((100L * attempt)) } catch (_: InterruptedException) {}
                }
            }
            throw lastEx ?: IOException("Unknown network error")
        }

        val cacheDir = File(context.cacheDir, "http_cache")
        val cache = Cache(cacheDir, 10L * 1024 * 1024)

        val client = OkHttpClient.Builder()
            .addInterceptor(logging)
            .addInterceptor(retryInterceptor)
            .cache(cache)
            .build()

        tmdbRetrofit = Retrofit.Builder()
            .baseUrl("https://api.themoviedb.org/3/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()

        iTunesRetrofit = Retrofit.Builder()
            .baseUrl("https://itunes.apple.com/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()

        igdbRetrofit = Retrofit.Builder()
            .baseUrl("https://api.igdb.com/v4/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()

        twitchAuthRetrofit = Retrofit.Builder()
            .baseUrl("https://id.twitch.tv/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()

        lastFmRetrofit = Retrofit.Builder()
            .baseUrl("https://ws.audioscrobbler.com/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()

        listenBrainzRetrofit = Retrofit.Builder()
            .baseUrl("https://api.listenbrainz.org/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()

        deezerRetrofit = Retrofit.Builder()
            .baseUrl("https://api.deezer.com/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()

        spotifyAuthRetrofit = Retrofit.Builder()
            .baseUrl("https://accounts.spotify.com/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()

        spotifyRetrofit = Retrofit.Builder()
            .baseUrl("https://api.spotify.com/")
            .client(client)
            .addConverterFactory(GsonConverterFactory.create(gson))
            .build()
    }

    fun tmdb(): Retrofit = tmdbRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
    fun iTunes(): Retrofit = iTunesRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
    fun igdb(): Retrofit = igdbRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
    fun twitchAuth(): Retrofit = twitchAuthRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
    fun lastFm(): Retrofit = lastFmRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
    fun listenBrainz(): Retrofit = listenBrainzRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
    fun deezer(): Retrofit = deezerRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
    fun spotifyAuth(): Retrofit = spotifyAuthRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
    fun spotify(): Retrofit = spotifyRetrofit ?: throw IllegalStateException("ApiClient not initialized. Call ApiClient.init(context) first.")
}
