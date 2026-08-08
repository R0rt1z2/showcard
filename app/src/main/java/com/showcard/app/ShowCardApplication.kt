package com.showcard.app

import android.app.Application
import com.showcard.app.data.ApiClient
import com.showcard.app.di.ServiceLocator

class ShowCardApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        ApiClient.init(this)
        ServiceLocator.init(this)
    }
}
