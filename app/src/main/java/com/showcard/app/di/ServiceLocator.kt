package com.showcard.app.di

import android.content.Context
import com.showcard.app.data.ApiClient
import com.showcard.app.data.ChangelogRepository
import com.showcard.app.data.PreferenceManager
import com.showcard.app.data.Repository
import com.showcard.app.data.SearchRepository

object ServiceLocator {
    private var appContext: Context? = null

    fun init(context: Context) {
        appContext = context.applicationContext
    }

    val repository: SearchRepository by lazy { Repository() }

    val preferenceManager: PreferenceManager by lazy {
        PreferenceManager(appContext ?: throw IllegalStateException("ServiceLocator not initialized"))
    }

    val changelogRepository: ChangelogRepository by lazy {
        ChangelogRepository(
            api = ApiClient.changelogApi(),
            prefs = preferenceManager
        )
    }
}
