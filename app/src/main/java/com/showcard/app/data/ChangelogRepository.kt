package com.showcard.app.data

import com.showcard.app.BuildConfig
import com.showcard.app.data.model.ChangelogEntry
import com.showcard.app.data.model.ChangelogResponse
import com.google.gson.Gson
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.withContext

import com.google.gson.GsonBuilder

class ChangelogRepository(
    private val api: ChangelogApi,
    private val prefs: PreferenceManager,
    private val gson: Gson = GsonBuilder().setLenient().create()
) {
    fun getChangelogForCurrentVersion(): Flow<ChangelogEntry?> = flow {
        val cachedJson = prefs.cachedChangelog.first()
        val lastFetch = prefs.lastFetchTime.first()
        val isCacheExpired = System.currentTimeMillis() - lastFetch > 24 * 60 * 60 * 1000

        var response: ChangelogResponse? = null

        if (cachedJson != null) {
            try {
                response = gson.fromJson(cachedJson, ChangelogResponse::class.java)
                response?.let { emit(matchEntry(it)) }
            } catch (e: Exception) {
                // Silently skip
            }
        }

        if (response == null || isCacheExpired) {
            try {
                response = api.getChangelog(Constants.CHANGELOG_URL)
                val json = gson.toJson(response)
                prefs.saveChangelog(json)
                emit(matchEntry(response))
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }.flowOn(Dispatchers.IO)

    suspend fun getLatestRemoteVersionCode(): Int? = withContext(Dispatchers.IO) {
        try {
            val response = api.getChangelog(Constants.CHANGELOG_URL)
            response.changelogs?.maxOfOrNull { it.versionCode }
        } catch (e: Exception) {
            null
        }
    }
    
    suspend fun getChangelogEntryByVersion(versionCode: Int): ChangelogEntry? = withContext(Dispatchers.IO) {
        try {
            val response = api.getChangelog(Constants.CHANGELOG_URL)
            response.changelogs?.find { it.versionCode == versionCode }
        } catch (e: Exception) {
            null
        }
    }

    private fun matchEntry(response: ChangelogResponse?): ChangelogEntry? {
        val currentVersionCode = BuildConfig.VERSION_CODE
        val currentVersionName = BuildConfig.VERSION_NAME
        val logs = response?.changelogs ?: return null

        return logs.find { it.versionCode == currentVersionCode }
            ?: logs.find { it.versionName == currentVersionName }
            ?: logs.maxByOrNull { it.versionCode }
    }
}
