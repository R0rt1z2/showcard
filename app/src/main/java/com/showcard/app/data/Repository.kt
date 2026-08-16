package com.showcard.app.data

import com.showcard.app.model.ResultItem
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaTypeOrNull
import okhttp3.RequestBody.Companion.toRequestBody
import java.util.Locale
import com.showcard.app.data.local.toEntity
import com.showcard.app.data.local.toModel

interface SearchRepository {
    suspend fun searchMovies(query: String): List<com.showcard.app.model.ResultItem>
    suspend fun searchMusic(query: String): List<com.showcard.app.model.ResultItem>
    suspend fun searchGames(query: String): List<com.showcard.app.model.ResultItem>
    
    suspend fun fetchLastFmRecent(username: String): com.showcard.app.model.ResultItem?
    suspend fun fetchListenBrainzRecent(username: String): com.showcard.app.model.ResultItem?
    
    suspend fun importFromDeezer(trackId: String): com.showcard.app.model.ResultItem?
    suspend fun importFromSpotify(trackId: String): com.showcard.app.model.ResultItem?

    // Library & Drafts
    suspend fun saveDraft(card: com.showcard.app.model.CardData)
    suspend fun getDraftForCategory(category: String): com.showcard.app.model.CardData?
    suspend fun clearDraft(category: String)
    suspend fun saveToLibrary(card: com.showcard.app.model.CardData)
    fun getLibraryCards(): kotlinx.coroutines.flow.Flow<List<com.showcard.app.model.CardData>>
    suspend fun deleteLibraryCard(card: com.showcard.app.model.CardData)

    // Categories
    fun getCategories(): Flow<List<com.showcard.app.model.Category>>
    suspend fun saveCategory(category: com.showcard.app.model.Category)
    suspend fun deleteCategory(category: com.showcard.app.model.Category, reassignTo: String?)
}

private val GENRE_MAP = mapOf(
    28 to "Action", 12 to "Adventure", 16 to "Animation", 35 to "Comedy", 80 to "Crime",
    99 to "Documentary", 18 to "Drama", 10751 to "Family", 14 to "Fantasy", 36 to "History",
    27 to "Horror", 10402 to "Music", 9648 to "Mystery", 10749 to "Romance", 878 to "Sci-Fi",
    10770 to "TV Movie", 53 to "Thriller", 10752 to "War", 37 to "Western"
)

class Repository(private val tmdbApi: TMDBApi = ApiClient.tmdb().create(TMDBApi::class.java),
                 private val iTunesApi: ITunesApi = ApiClient.iTunes().create(ITunesApi::class.java),
                 private val igdbApi: IGDBApi = ApiClient.igdb().create(IGDBApi::class.java),
                 private val twitchAuthApi: TwitchAuthApi = ApiClient.twitchAuth().create(TwitchAuthApi::class.java),
                 private val lastFmApi: LastFmApi = ApiClient.lastFm().create(LastFmApi::class.java),
                 private val listenBrainzApi: ListenBrainzApi = ApiClient.listenBrainz().create(ListenBrainzApi::class.java),
                 private val deezerApi: DeezerApi = ApiClient.deezer().create(DeezerApi::class.java),
                 private val spotifyAuthApi: SpotifyAuthApi = ApiClient.spotifyAuth().create(SpotifyAuthApi::class.java),
                 private val spotifyApi: SpotifyApi = ApiClient.spotify().create(SpotifyApi::class.java),
                 private val cardDao: com.showcard.app.data.local.CardDao? = null) : SearchRepository {

    private var spotifyToken: String? = null
    private var igdbToken: String? = null

    override suspend fun saveDraft(card: com.showcard.app.model.CardData) {
        withContext(Dispatchers.IO) {
            cardDao?.let { dao ->
                card.draftCategory?.let { dao.deleteDraftForCategory(it) }
                dao.insertCard(card.toEntity().copy(isDraft = true))
            }
        }
    }

    override suspend fun getDraftForCategory(category: String): com.showcard.app.model.CardData? = withContext(Dispatchers.IO) {
        cardDao?.getDraftForCategory(category)?.toModel()
    }

    override suspend fun clearDraft(category: String) {
        withContext(Dispatchers.IO) {
            cardDao?.deleteDraftForCategory(category)
        }
    }

    override suspend fun saveToLibrary(card: com.showcard.app.model.CardData) {
        withContext(Dispatchers.IO) {
            cardDao?.let { dao ->
                card.draftCategory?.let { dao.deleteDraftForCategory(it) }
                dao.insertCard(card.toEntity().copy(isDraft = false))
            }
        }
    }

    override fun getLibraryCards(): Flow<List<com.showcard.app.model.CardData>> {
        val dao = cardDao ?: return flowOf(emptyList())
        return dao.getAllSavedCards().map { list ->
            list.map { it.toModel() }
        }
    }

    override suspend fun deleteLibraryCard(card: com.showcard.app.model.CardData) {
        withContext(Dispatchers.IO) {
            cardDao?.deleteCard(card.toEntity())
        }
    }

    override fun getCategories(): Flow<List<com.showcard.app.model.Category>> {
        val dao = cardDao ?: return flowOf(emptyList())
        return dao.getAllCategories().map { list ->
            list.map { it.toModel() }
        }
    }

    override suspend fun saveCategory(category: com.showcard.app.model.Category) {
        withContext(Dispatchers.IO) {
            cardDao?.insertCategory(category.toEntity())
        }
    }

    override suspend fun deleteCategory(category: com.showcard.app.model.Category, reassignTo: String?) {
        withContext(Dispatchers.IO) {
            cardDao?.let { dao ->
                reassignTo?.let { dao.reassignCards(category.id) }
                dao.deleteCategory(category.toEntity())
            }
        }
    }

    override suspend fun searchMovies(query: String): List<ResultItem> = withContext(Dispatchers.IO) {
        if (Constants.TMDB_KEY.isEmpty()) throw IllegalStateException("API_KEY_MISSING")
        try {
            val res = tmdbApi.searchMulti(Constants.TMDB_KEY, query)
            res.results?.filter { it.media_type == "movie" || it.media_type == "tv" }?.map {
                val year = (it.release_date ?: it.first_air_date)?.take(4) ?: ""
                val genres = it.genre_ids?.mapNotNull { id -> GENRE_MAP[id] }?.joinToString(" - ")?.lowercase() ?: ""
                ResultItem(
                    id = "tmdb_${it.id}",
                    title = it.title ?: it.name ?: "",
                    subtitle = if (year.isNotEmpty()) "($year)" else "",
                    image = it.poster_path?.let { path -> "https://image.tmdb.org/t/p/w780$path" },
                    typeLabel = if (it.media_type == "tv") "TV Series" else "Movie",
                    overview = it.overview ?: "",
                    releaseYear = year,
                    genres = genres
                )
            } ?: emptyList()
        } catch (e: Exception) {
            e.printStackTrace()
            emptyList()
        }
    }

    override suspend fun searchMusic(query: String): List<ResultItem> = withContext(Dispatchers.IO) {
        try {
            val res = iTunesApi.searchTracks(query)
            res.results?.mapNotNull {
                val year = it.releaseDate?.take(4) ?: ""
                val title = it.trackName ?: it.collectionName ?: return@mapNotNull null
                val type = if (it.trackName != null) "Song" else "Album"
                ResultItem(
                    id = "itunes_${it.trackId ?: it.collectionId ?: it.collectionName.hashCode()}",
                    title = title,
                    subtitle = it.artistName ?: "",
                    image = it.artworkUrl100?.replace("100x100bb", "1000x1000bb"),
                    typeLabel = type,
                    overview = "${it.artistName ?: ""} • $type",
                    releaseYear = year,
                    genres = it.primaryGenreName ?: ""
                )
            } ?: emptyList()
        } catch (e: Exception) { emptyList() }
    }

    override suspend fun searchGames(query: String): List<ResultItem> = withContext(Dispatchers.IO) {
        if (Constants.IGDB_CLIENT_ID.isEmpty() || Constants.IGDB_CLIENT_SECRET.isEmpty()) throw IllegalStateException("API_KEY_MISSING")
        try {
            if (igdbToken == null) {
                val tokenRes = twitchAuthApi.getToken(Constants.IGDB_CLIENT_ID, Constants.IGDB_CLIENT_SECRET)
                igdbToken = tokenRes.access_token
            }

            val escapedQuery = query.replace("\"", "\\\"")
            val apcalQuery = "search \"$escapedQuery\"; fields name, summary, rating, first_release_date, genres.name, platforms.name, cover.url; limit 20;"
            
            val requestBody = apcalQuery.toRequestBody("text/plain".toMediaTypeOrNull())

            val res = igdbApi.searchGames(
                Constants.IGDB_CLIENT_ID,
                "Bearer $igdbToken",
                requestBody
            )

            res.map {
                val year = it.first_release_date?.let { ts ->
                    val date = java.util.Date(ts * 1000L)
                    val cal = java.util.Calendar.getInstance().apply { time = date }
                    cal.get(java.util.Calendar.YEAR).toString()
                } ?: ""
                
                val platformList = it.platforms?.take(3)?.joinToString(", ") { p -> p.name } ?: ""
                val score = it.rating?.let { r -> String.format(Locale.US, "%.1f / 5", r / 20f) }
                
                val overview = buildString {
                    if (!score.isNullOrEmpty()) append("Rating: $score\n")
                    if (platformList.isNotEmpty()) append("Platforms: $platformList\n\n")
                    append(it.summary ?: "")
                }.trim()

                ResultItem(
                    id = "igdb_${it.id}",
                    title = it.name ?: "Unknown Game",
                    subtitle = if (year.isNotEmpty()) "($year)" else "",
                    image = it.cover?.url?.let { url ->
                        val protocolUrl = if (url.startsWith("//")) "https:$url" else url
                        protocolUrl.replace("t_thumb", "t_1080p")
                    },
                    typeLabel = "Game",
                    overview = overview,
                    releaseYear = year,
                    genres = it.genres?.joinToString(" - ") { g -> g.name }?.lowercase() ?: ""
                )
            }
        } catch (e: Exception) {
            e.printStackTrace()
            if (e is retrofit2.HttpException && e.code() == 401) {
                igdbToken = null // Reset token on auth error
            }
            emptyList()
        }
    }

    private fun cleanMusicTerm(input: String): String {
        return input.replace(Regex("\\(feat\\..*?\\)", RegexOption.IGNORE_CASE), "")
            .replace(Regex("\\(ft\\..*?\\)", RegexOption.IGNORE_CASE), "")
            .replace(Regex("\\[.*?\\]"), "")
            .replace(Regex("\\(.*?\\)"), "")
            .replace("Official Video", "", ignoreCase = true)
            .replace("Official Audio", "", ignoreCase = true)
            .trim()
    }

    private suspend fun findBestMusicMatch(scrobbleArtist: String, scrobbleTrack: String): ResultItem? {
        val cleanArtist = cleanMusicTerm(scrobbleArtist)
        val cleanTrack = cleanMusicTerm(scrobbleTrack)
        
        // 1. Try Deezer Structured Search (Very Accurate)
        try {
            val query = "artist:\"$cleanArtist\" track:\"$cleanTrack\""
            val res = deezerApi.search(query)
            val best = res.data?.firstOrNull { 
                val foundArtist = it.artist?.name ?: ""
                foundArtist.contains(cleanArtist, ignoreCase = true) || cleanArtist.contains(foundArtist, ignoreCase = true)
            }
            
            if (best != null) {
                return ResultItem(
                    id = "deezer_${best.id}",
                    title = best.title ?: scrobbleTrack,
                    subtitle = best.artist?.name ?: scrobbleArtist,
                    image = best.album?.cover_xl,
                    typeLabel = "Song",
                    overview = "Imported via Deezer",
                    releaseYear = best.release_date?.take(4) ?: "",
                    genres = "" // Deezer search doesn't return genre in this list
                )
            }
        } catch (e: Exception) { e.printStackTrace() }

        // 2. Try iTunes Search (Better for Metadata/Genre)
        try {
            val res = iTunesApi.searchTracks("$cleanArtist $cleanTrack")
            val best = res.results?.firstOrNull {
                val foundArtist = it.artistName ?: ""
                foundArtist.contains(cleanArtist, ignoreCase = true) || cleanArtist.contains(foundArtist, ignoreCase = true)
            }
            
            if (best != null) {
                return ResultItem(
                    id = "itunes_${best.trackId ?: best.collectionId}",
                    title = best.trackName ?: scrobbleTrack,
                    subtitle = best.artistName ?: scrobbleArtist,
                    image = best.artworkUrl100?.replace("100x100bb", "1000x1000bb"),
                    typeLabel = "Song",
                    overview = "Imported via iTunes",
                    releaseYear = best.releaseDate?.take(4) ?: "",
                    genres = best.primaryGenreName ?: ""
                )
            }
        } catch (e: Exception) { e.printStackTrace() }

        return null
    }

    override suspend fun fetchLastFmRecent(username: String): ResultItem? = withContext(Dispatchers.IO) {
        if (Constants.LASTFM_KEY.isEmpty()) throw IllegalStateException("API_KEY_MISSING")
        
        try {
            val res = lastFmApi.getRecentTracks(username, Constants.LASTFM_KEY)
            
            if (res.error != null) {
                if (res.error == 6) throw IllegalArgumentException("USER_NOT_FOUND")
                throw Exception("API_ERROR: ${res.message}")
            }
            
            val track = res.recenttracks?.track?.firstOrNull() ?: throw NoSuchElementException("NO_TRACKS")
            val artistName = track.artist?.text ?: ""
            val trackName = track.name ?: ""
            
            // Try enrichment for better accuracy/artwork
            val enriched = findBestMusicMatch(artistName, trackName)

            if (enriched != null) {
                enriched.copy(overview = "Fetched from Last.fm (Enriched)")
            } else {
                // Fallback to Last.fm data
                ResultItem(
                    id = "lastfm_${trackName}_$artistName",
                    title = trackName,
                    subtitle = artistName,
                    image = track.image?.find { it.size == "extralarge" }?.text ?: track.image?.lastOrNull()?.text,
                    typeLabel = "Song",
                    overview = "Fetched from Last.fm",
                    releaseYear = "",
                    genres = ""
                )
            }
        } catch (e: Exception) {
            if (e is IllegalArgumentException || e is IllegalStateException || e is NoSuchElementException) throw e
            e.printStackTrace()
            throw Exception("NETWORK_ERROR")
        }
    }

    override suspend fun fetchListenBrainzRecent(username: String): ResultItem? = withContext(Dispatchers.IO) {
        try {
            val res = listenBrainzApi.getRecentListens(username)
            val listens = res.payload?.listens
            if (listens == null) throw Exception("NETWORK_ERROR") 
            
            val listen = listens.firstOrNull() ?: throw NoSuchElementException("NO_TRACKS")
            val meta = listen.track_metadata ?: throw NoSuchElementException("NO_TRACKS")
            
            val artistName = meta.artist_name ?: ""
            val trackName = meta.track_name ?: ""

            // Try enrichment for better accuracy/artwork
            val enriched = findBestMusicMatch(artistName, trackName)

            if (enriched != null) {
                enriched.copy(overview = "Fetched from ListenBrainz (Enriched)")
            } else {
                // Fallback to ListenBrainz data
                ResultItem(
                    id = "lb_${trackName}_$artistName",
                    title = trackName,
                    subtitle = artistName,
                    image = null,
                    typeLabel = "Song",
                    overview = "Fetched from ListenBrainz",
                    releaseYear = meta.additional_info?.release_date?.take(4) ?: "",
                    genres = ""
                )
            }
        } catch (e: retrofit2.HttpException) {
            if (e.code() == 404) throw IllegalArgumentException("USER_NOT_FOUND")
            throw Exception("NETWORK_ERROR")
        } catch (e: Exception) {
            if (e is NoSuchElementException) throw e
            e.printStackTrace()
            throw Exception("NETWORK_ERROR")
        }
    }

    override suspend fun importFromDeezer(trackId: String): ResultItem? = withContext(Dispatchers.IO) {
        try {
            val track = deezerApi.getTrack(trackId)
            ResultItem(
                id = "deezer_${track.id}",
                title = track.title ?: "",
                subtitle = track.artist?.name ?: "",
                image = track.album?.cover_xl,
                typeLabel = "Song",
                overview = "Imported from Deezer",
                releaseYear = track.release_date?.take(4) ?: "",
                genres = ""
            )
        } catch (e: Exception) { e.printStackTrace(); null }
    }

    override suspend fun importFromSpotify(trackId: String): ResultItem? = withContext(Dispatchers.IO) {
        try {
            if (Constants.SPOTIFY_CLIENT_ID.isEmpty() || Constants.SPOTIFY_CLIENT_SECRET.isEmpty()) return@withContext null
            
            if (spotifyToken == null) {
                val auth = android.util.Base64.encodeToString(
                    "${Constants.SPOTIFY_CLIENT_ID}:${Constants.SPOTIFY_CLIENT_SECRET}".toByteArray(),
                    android.util.Base64.NO_WRAP
                )
                val tokenRes = spotifyAuthApi.getToken("Basic $auth")
                spotifyToken = tokenRes.access_token
            }

            val track = spotifyApi.getTrack("Bearer $spotifyToken", trackId)
            ResultItem(
                id = "spotify_${track.id}",
                title = track.name ?: "",
                subtitle = track.artists?.firstOrNull()?.name ?: "",
                image = track.album?.images?.firstOrNull()?.url,
                typeLabel = "Song",
                overview = "Imported from Spotify",
                releaseYear = track.album?.release_date?.take(4) ?: "",
                genres = ""
            )
        } catch (e: Exception) { 
            e.printStackTrace()
            spotifyToken = null // Reset token on error to retry auth
            null 
        }
    }
}

private fun com.showcard.app.model.CardData.toEntity() = com.showcard.app.data.local.CardEntity(
    id = id,
    title = title,
    subtitle = subtitle,
    category = category,
    genres = genres,
    imageUrl = imageUrl,
    overview = overview,
    aspectRatio = aspectRatio,
    canvasW = canvasW,
    canvasH = canvasH,
    frameHeight = frameHeight,
    posterScale = posterScale,
    posterX = posterX,
    posterY = posterY,
    textPos = textPos,
    cardCorner = cardCorner,
    posterCorner = posterCorner,
    windowCorner = windowCorner,
    bgType = bgType,
    bgBlur = bgBlur,
    bgZoom = bgZoom,
    bgOpacity = bgOpacity,
    solidBgColor = solidBgColor,
    bgGradientStart = bgGradientStart,
    bgGradientEnd = bgGradientEnd,
    titleSize = titleSize,
    subtitleSize = subtitleSize,
    categorySize = categorySize,
    genresSize = genresSize,
    descSize = descSize,
    titleAlign = titleAlign,
    categoryAlign = categoryAlign,
    genresAlign = genresAlign,
    titleSpacing = titleSpacing,
    subtitleSpacing = subtitleSpacing,
    categorySpacing = categorySpacing,
    genresSpacing = genresSpacing,
    titleColor = titleColor,
    textGradientStart = textGradientStart,
    textGradientEnd = textGradientEnd,
    useGradientText = useGradientText,
    showDesc = showDesc,
    showCategoryLine = showCategoryLine,
    applyFontToAll = applyFontToAll,
    fontType = fontType,
    customFontUri = customFontUri,
    isDraft = isDraft,
    draftCategory = draftCategory,
    thumbnailPath = thumbnailPath,
    lastModified = lastModified
)

private fun com.showcard.app.data.local.CardEntity.toModel() = com.showcard.app.model.CardData(
    id = id,
    title = title,
    subtitle = subtitle,
    category = category,
    genres = genres,
    imageUrl = imageUrl,
    overview = overview,
    aspectRatio = aspectRatio,
    canvasW = canvasW,
    canvasH = canvasH,
    frameHeight = frameHeight,
    posterScale = posterScale,
    posterX = posterX,
    posterY = posterY,
    textPos = textPos,
    cardCorner = cardCorner,
    posterCorner = posterCorner,
    windowCorner = windowCorner,
    bgType = bgType,
    bgBlur = bgBlur,
    bgZoom = bgZoom,
    bgOpacity = bgOpacity,
    solidBgColor = solidBgColor,
    bgGradientStart = bgGradientStart,
    bgGradientEnd = bgGradientEnd,
    titleSize = titleSize,
    subtitleSize = subtitleSize,
    categorySize = categorySize,
    genresSize = genresSize,
    descSize = descSize,
    titleAlign = titleAlign,
    categoryAlign = categoryAlign,
    genresAlign = genresAlign,
    titleSpacing = titleSpacing,
    subtitleSpacing = subtitleSpacing,
    categorySpacing = categorySpacing,
    genresSpacing = genresSpacing,
    titleColor = titleColor,
    textGradientStart = textGradientStart,
    textGradientEnd = textGradientEnd,
    useGradientText = useGradientText,
    showDesc = showDesc,
    showCategoryLine = showCategoryLine,
    applyFontToAll = applyFontToAll,
    fontType = fontType,
    customFontUri = customFontUri,
    isDraft = isDraft,
    draftCategory = draftCategory,
    thumbnailPath = thumbnailPath,
    lastModified = lastModified
)
