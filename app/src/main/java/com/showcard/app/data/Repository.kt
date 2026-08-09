package com.showcard.app.data

import com.showcard.app.model.ResultItem
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

interface SearchRepository {
    suspend fun searchMovies(query: String): List<com.showcard.app.model.ResultItem>
    suspend fun searchMusic(query: String): List<com.showcard.app.model.ResultItem>
    suspend fun searchGames(query: String): List<com.showcard.app.model.ResultItem>
    
    suspend fun fetchLastFmRecent(username: String): com.showcard.app.model.ResultItem?
    suspend fun fetchListenBrainzRecent(username: String): com.showcard.app.model.ResultItem?
    
    suspend fun importFromDeezer(trackId: String): com.showcard.app.model.ResultItem?
    suspend fun importFromSpotify(trackId: String): com.showcard.app.model.ResultItem?
}

private val GENRE_MAP = mapOf(
    28 to "Action", 12 to "Adventure", 16 to "Animation", 35 to "Comedy", 80 to "Crime",
    99 to "Documentary", 18 to "Drama", 10751 to "Family", 14 to "Fantasy", 36 to "History",
    27 to "Horror", 10402 to "Music", 9648 to "Mystery", 10749 to "Romance", 878 to "Sci-Fi",
    10770 to "TV Movie", 53 to "Thriller", 10752 to "War", 37 to "Western"
)

class Repository(private val tmdbApi: TMDBApi = ApiClient.tmdb().create(TMDBApi::class.java),
                 private val iTunesApi: ITunesApi = ApiClient.iTunes().create(ITunesApi::class.java),
                 private val rawgApi: RAWGApi = ApiClient.rawg().create(RAWGApi::class.java),
                 private val lastFmApi: LastFmApi = ApiClient.lastFm().create(LastFmApi::class.java),
                 private val listenBrainzApi: ListenBrainzApi = ApiClient.listenBrainz().create(ListenBrainzApi::class.java),
                 private val deezerApi: DeezerApi = ApiClient.deezer().create(DeezerApi::class.java),
                 private val spotifyAuthApi: SpotifyAuthApi = ApiClient.spotifyAuth().create(SpotifyAuthApi::class.java),
                 private val spotifyApi: SpotifyApi = ApiClient.spotify().create(SpotifyApi::class.java)) : SearchRepository {

    private var spotifyToken: String? = null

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
        if (Constants.RAWG_KEY.isEmpty()) throw IllegalStateException("API_KEY_MISSING")
        try {
            val res = rawgApi.searchGames(Constants.RAWG_KEY, query)
            res.results?.map {
                val year = it.released?.take(4) ?: ""
                ResultItem(
                    id = "rawg_${it.id}",
                    title = it.name ?: "",
                    subtitle = if (year.isNotEmpty()) "($year)" else "",
                    image = it.background_image,
                    typeLabel = "Game",
                    overview = "Rating: ${it.rating ?: 0f}",
                    releaseYear = year,
                    genres = "" // RAWG mapping omitted for brevity but can be added
                )
            } ?: emptyList()
        } catch (e: Exception) { emptyList() }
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
