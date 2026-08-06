package com.showcard.app.data

import android.content.Context
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

val Context.dataStore by preferencesDataStore(name = "settings")

class PreferenceManager(private val context: Context) {

    private object Keys {
        val MATERIAL_YOU = booleanPreferencesKey("material_you")
        val THEME_MODE = stringPreferencesKey("theme_mode")
        val HOME_GLOW_ENABLED = booleanPreferencesKey("home_glow_enabled")
        val LASTFM_USERNAME = stringPreferencesKey("lastfm_username")
        val LISTENBRAINZ_USERNAME = stringPreferencesKey("listenbrainz_username")
        val CHANGELOG_CACHE = stringPreferencesKey("changelog_cache")
        val LAST_FETCH_TIME = longPreferencesKey("last_fetch_time")
        val LAST_NOTIFIED_VERSION = intPreferencesKey("last_notified_version")
    }

    val isMaterialYouEnabled: Flow<Boolean> = context.dataStore.data.map { prefs ->
        prefs[Keys.MATERIAL_YOU] ?: true
    }

    suspend fun setMaterialYouEnabled(enabled: Boolean) {
        context.dataStore.edit { prefs ->
            prefs[Keys.MATERIAL_YOU] = enabled
        }
    }

    val themeMode: Flow<String> = context.dataStore.data.map { prefs ->
        prefs[Keys.THEME_MODE] ?: "system"
    }

    suspend fun setThemeMode(mode: String) {
        context.dataStore.edit { prefs ->
            prefs[Keys.THEME_MODE] = mode
        }
    }

    val isHomeGlowEnabled: Flow<Boolean> = context.dataStore.data.map { prefs ->
        prefs[Keys.HOME_GLOW_ENABLED] ?: true
    }

    suspend fun setHomeGlowEnabled(enabled: Boolean) {
        context.dataStore.edit { prefs ->
            prefs[Keys.HOME_GLOW_ENABLED] = enabled
        }
    }

    val lastFmUsername: Flow<String?> = context.dataStore.data.map { prefs ->
        prefs[Keys.LASTFM_USERNAME]
    }

    suspend fun setLastFmUsername(username: String) {
        context.dataStore.edit { prefs ->
            prefs[Keys.LASTFM_USERNAME] = username
        }
    }

    val listenBrainzUsername: Flow<String?> = context.dataStore.data.map { prefs ->
        prefs[Keys.LISTENBRAINZ_USERNAME]
    }

    suspend fun setListenBrainzUsername(username: String) {
        context.dataStore.edit { prefs ->
            prefs[Keys.LISTENBRAINZ_USERNAME] = username
        }
    }

    val cachedChangelog: Flow<String?> = context.dataStore.data.map { prefs ->
        prefs[Keys.CHANGELOG_CACHE]
    }

    val lastFetchTime: Flow<Long> = context.dataStore.data.map { prefs ->
        prefs[Keys.LAST_FETCH_TIME] ?: 0L
    }

    suspend fun saveChangelog(json: String) {
        context.dataStore.edit { prefs ->
            prefs[Keys.CHANGELOG_CACHE] = json
            prefs[Keys.LAST_FETCH_TIME] = System.currentTimeMillis()
        }
    }

    val lastNotifiedVersion: Flow<Int> = context.dataStore.data.map { prefs ->
        prefs[Keys.LAST_NOTIFIED_VERSION] ?: 0
    }

    suspend fun setLastNotifiedVersion(versionCode: Int) {
        context.dataStore.edit { prefs ->
            prefs[Keys.LAST_NOTIFIED_VERSION] = versionCode
        }
    }
}
