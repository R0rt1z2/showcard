package com.showcard.app.di

import android.content.Context
import com.showcard.app.data.PreferenceManager
import com.showcard.app.data.Repository
import com.showcard.app.data.SearchRepository
import com.showcard.app.data.local.AppDatabase
import com.showcard.app.data.local.CardDao

object ServiceLocator {
    private var appContext: Context? = null

    fun init(context: Context) {
        appContext = context.applicationContext
    }

    val repository: SearchRepository by lazy { 
        Repository(cardDao = cardDao)
    }

    val preferenceManager: PreferenceManager by lazy {
        PreferenceManager(appContext ?: throw IllegalStateException("ServiceLocator not initialized"))
    }

    val database: AppDatabase by lazy {
        AppDatabase.getDatabase(appContext ?: throw IllegalStateException("ServiceLocator not initialized"))
    }

    val cardDao: CardDao by lazy {
        database.cardDao()
    }
}
