package com.showcard.app.data

import android.content.Context
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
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
        val LIQUID_GLASS_ENABLED = booleanPreferencesKey("liquid_glass_enabled")
        val LASTFM_USERNAME = stringPreferencesKey("lastfm_username")
        val LISTENBRAINZ_USERNAME = stringPreferencesKey("listenbrainz_username")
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

    val isLiquidGlassEnabled: Flow<Boolean> = context.dataStore.data.map { prefs ->
        prefs[Keys.LIQUID_GLASS_ENABLED] ?: false
    }

    suspend fun setLiquidGlassEnabled(enabled: Boolean) {
        context.dataStore.edit { prefs ->
            prefs[Keys.LIQUID_GLASS_ENABLED] = enabled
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
}
