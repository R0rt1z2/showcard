package com.showcard.app.utils

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.activity.result.contract.ActivityResultContract
import androidx.activity.result.contract.ActivityResultContracts

class CreateDocContract(private val mimeType: String) : ActivityResultContract<String, Uri?>() {
    override fun createIntent(context: Context, input: String): Intent {
        return Intent(Intent.ACTION_CREATE_DOCUMENT).setType(mimeType).putExtra(Intent.EXTRA_TITLE, input)
    }
    override fun parseResult(resultCode: Int, intent: Intent?): Uri? {
        return if (resultCode == Activity.RESULT_OK) intent?.data else null
    }
}

class GetContentContract : ActivityResultContract<String, Uri?>() {
    private val delegate = ActivityResultContracts.GetContent()
    override fun createIntent(context: Context, input: String): Intent = delegate.createIntent(context, input)
    override fun parseResult(resultCode: Int, intent: Intent?): Uri? = delegate.parseResult(resultCode, intent)
}

class RequestPermissionContract : ActivityResultContract<String, Boolean>() {
    private val delegate = ActivityResultContracts.RequestPermission()
    override fun createIntent(context: Context, input: String): Intent = delegate.createIntent(context, input)
    override fun parseResult(resultCode: Int, intent: Intent?): Boolean = delegate.parseResult(resultCode, intent)
}
