package com.showcard.app.ui

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.showcard.app.BuildConfig
import com.showcard.app.data.ChangelogRepository
import com.showcard.app.data.PreferenceManager
import com.showcard.app.data.SearchRepository
import com.showcard.app.data.model.ChangelogEntry
import com.showcard.app.di.ServiceLocator
import com.showcard.app.model.ResultItem
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import android.content.Context
import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import coil.imageLoader
import coil.request.ImageRequest
import coil.request.SuccessResult
import jp.wasabeef.blurry.Blurry

class MainViewModel(
    private val repo: SearchRepository = ServiceLocator.repository,
    private val prefs: PreferenceManager = ServiceLocator.preferenceManager,
    private val changelogRepo: ChangelogRepository = ServiceLocator.changelogRepository
) : ViewModel() {

    private val _query = MutableStateFlow("")
    val query: StateFlow<String> = _query

    private val _results = MutableStateFlow<List<ResultItem>>(emptyList())
    val results: StateFlow<List<ResultItem>> = _results

    private val _isLoading = MutableStateFlow(false)
    val isLoading: StateFlow<Boolean> = _isLoading

    private val _activeMode = MutableStateFlow("movie")
    val activeMode: StateFlow<String> = _activeMode

    private val _customFont = MutableStateFlow<androidx.compose.ui.text.font.FontFamily?>(null)
    val customFont: StateFlow<androidx.compose.ui.text.font.FontFamily?> = _customFont

    private val _blurredBitmap = MutableStateFlow<Bitmap?>(null)
    val blurredBitmap: StateFlow<Bitmap?> = _blurredBitmap

    val isMaterialYouEnabled: StateFlow<Boolean> = prefs.isMaterialYouEnabled
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), true)

    val themeMode: StateFlow<String> = prefs.themeMode
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), "system")

    val isHomeGlowEnabled: StateFlow<Boolean> = prefs.isHomeGlowEnabled
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), true)

    val lastFmUsername: StateFlow<String?> = prefs.lastFmUsername
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), null)

    val listenBrainzUsername: StateFlow<String?> = prefs.listenBrainzUsername
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), null)

    private val _importedResult = MutableStateFlow<ResultItem?>(null)
    val importedResult: StateFlow<ResultItem?> = _importedResult

    private val _importSource = MutableStateFlow<String?>(null)
    val importSource: StateFlow<String?> = _importSource

    private val _importError = MutableStateFlow<String?>(null)
    val importError: StateFlow<String?> = _importError

    private val _searchError = MutableStateFlow<String?>(null)
    val searchError: StateFlow<String?> = _searchError

    val changelog = changelogRepo.getChangelogForCurrentVersion()
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), null)

    var selected: ResultItem? = null

    fun setLastFmUsername(username: String) {
        viewModelScope.launch {
            prefs.setLastFmUsername(username)
        }
    }

    fun setListenBrainzUsername(username: String) {
        viewModelScope.launch {
            prefs.setListenBrainzUsername(username)
        }
    }

    fun clearImportedResult() {
        _importedResult.value = null
        _importSource.value = null
        _importError.value = null
        _searchError.value = null
    }

    fun setQuery(q: String) {
        _query.value = q
        if (q.isBlank()) {
            _results.value = emptyList()
        } else if (q.startsWith("http")) {
            // URL detection
            if (q.contains("spotify.com") || q.contains("apple.com") || q.contains("deezer.com")) {
                _importSource.value = "link"
                importFromUrl(q)
            }
        }
    }

    private fun importFromUrl(url: String) {
        viewModelScope.launch {
            _isLoading.value = true
            try {
                when {
                    url.contains("deezer.com") -> {
                        val id = url.split("/track/").lastOrNull()?.split("?")?.firstOrNull()
                        if (id != null) {
                            val result = repo.importFromDeezer(id)
                            _importedResult.value = result
                        }
                    }
                    url.contains("music.apple.com") -> {
                        // /album/song-name/id?i=trackid -> parse slug
                        val parts = url.split("/")
                        val slug = parts.getOrNull(parts.size - 2)?.replace("-", " ")
                        if (slug != null) {
                            val results = repo.searchMusic(slug)
                            _importedResult.value = results.firstOrNull()
                        }
                    }
                    url.contains("spotify.com") -> {
                        if (com.showcard.app.data.Constants.SPOTIFY_CLIENT_ID.isEmpty()) {
                            _importError.value = "Spotify import not configured yet"
                        } else {
                            val id = url.split("/track/").lastOrNull()?.split("?")?.firstOrNull()
                            if (id != null) {
                                val result = repo.importFromSpotify(id)
                                _importedResult.value = result
                            }
                        }
                    }
                }
            } catch (e: Exception) {
                e.printStackTrace()
            } finally {
                _isLoading.value = false
            }
        }
    }

    fun fetchRecentTrack(service: String) {
        viewModelScope.launch {
            _isLoading.value = true
            _importSource.value = service
            try {
                val result = when (service) {
                    "lastfm" -> {
                        val user = lastFmUsername.value
                        if (!user.isNullOrBlank()) repo.fetchLastFmRecent(user) else null
                    }
                    "listenbrainz" -> {
                        val user = listenBrainzUsername.value
                        if (!user.isNullOrBlank()) repo.fetchListenBrainzRecent(user) else null
                    }
                    else -> null
                }
                if (result != null) {
                    _importedResult.value = result
                }
            } catch (e: Exception) {
                _importError.value = when (e.message) {
                    "API_KEY_MISSING" -> "Last.fm API key not configured"
                    "USER_NOT_FOUND" -> "Invalid username: User not found"
                    "NO_TRACKS" -> "No recent tracks found"
                    "NETWORK_ERROR" -> "Network error. Please try again."
                    else -> "Failed to fetch: ${e.message}"
                }
            } finally {
                _isLoading.value = false
            }
        }
    }

    fun setCustomFont(font: androidx.compose.ui.text.font.FontFamily?) {
        _customFont.value = font
    }

    fun setMaterialYouEnabled(enabled: Boolean) {
        viewModelScope.launch {
            prefs.setMaterialYouEnabled(enabled)
        }
    }

    fun setThemeMode(mode: String) {
        viewModelScope.launch {
            prefs.setThemeMode(mode)
        }
    }

    fun setHomeGlowEnabled(enabled: Boolean) {
        viewModelScope.launch {
            prefs.setHomeGlowEnabled(enabled)
        }
    }

    fun checkForUpdates(onUpdateAvailable: (ChangelogEntry) -> Unit) {
        viewModelScope.launch {
            val latestCode = changelogRepo.getLatestRemoteVersionCode() ?: return@launch
            val lastNotified = prefs.lastNotifiedVersion.first()
            
            if (latestCode > BuildConfig.VERSION_CODE && latestCode > lastNotified) {
                val entry = changelogRepo.getChangelogEntryByVersion(latestCode)
                if (entry != null) {
                    onUpdateAvailable(entry)
                    prefs.setLastNotifiedVersion(latestCode)
                }
            }
        }
    }

    fun generateBlur(context: Context, imageUrl: String?, radius: Float) {
        if (imageUrl == null) {
            _blurredBitmap.value = null
            return
        }
        
        // Map 0-200 radius to Blurry's 1-25 range
        val mappedRadius = (radius / 200f * 24f + 1f).toInt().coerceIn(1, 25)
        
        viewModelScope.launch {
            val request = ImageRequest.Builder(context)
                .data(imageUrl)
                .allowHardware(false)
                .build()
            
            val result = context.imageLoader.execute(request)
            if (result is SuccessResult && result.drawable is BitmapDrawable) {
                val bitmap = (result.drawable as BitmapDrawable).bitmap
                
                // Downsample for performance if needed
                val sampling = if (bitmap.width > 1000) 4 else 2
                
                // Hack: Blurry version 4.0.1 BitmapComposer doesn't have getAsync, 
                // but into(ImageView) supports async.
                val listener = object : androidx.appcompat.widget.AppCompatImageView(context) {
                    override fun setImageDrawable(drawable: android.graphics.drawable.Drawable?) {
                        if (drawable is BitmapDrawable) {
                            _blurredBitmap.value = drawable.bitmap
                        }
                    }
                }
                
                Blurry.with(context)
                    .radius(mappedRadius)
                    .sampling(sampling)
                    .async()
                    .from(bitmap)
                    .into(listener)
            }
        }
    }

    fun setActiveMode(mode: String) {
        _activeMode.value = mode
        _results.value = emptyList() // Clear results on tab switch
        _query.value = "" // Optionally clear query for organization
    }

    fun search(q: String) {
        if (q.isBlank()) return
        
        viewModelScope.launch {
            _isLoading.value = true
            _searchError.value = null
            try {
                val items = when (_activeMode.value) {
                    "movie" -> repo.searchMovies(q)
                    "music" -> repo.searchMusic(q)
                    "game" -> repo.searchGames(q)
                    else -> emptyList()
                }
                _results.value = items
            } catch (e: Exception) {
                _results.value = emptyList()
                _searchError.value = when (e.message) {
                    "API_KEY_MISSING" -> "API key missing for ${activeMode.value.replaceFirstChar { it.uppercase() }}. Check local.properties."
                    else -> "Search failed: ${e.message}"
                }
            } finally {
                _isLoading.value = false
            }
        }
    }
}
