package com.ghostai.assistant.data

import android.content.Context
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey

/** API key + settings, encrypted at rest with Android Keystore. The key never lives in source code. */
class SecureStore(context: Context) {
    private val prefs = EncryptedSharedPreferences.create(
        context, "ghost_secure",
        MasterKey.Builder(context).setKeyScheme(MasterKey.KeyScheme.AES256_GCM).build(),
        EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
        EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
    )
    var apiKey: String
        get() = prefs.getString("api_key", "") ?: ""
        set(v) = prefs.edit().putString("api_key", v.trim()).apply()
    var model: String
        get() = prefs.getString("model", "gemini-flash-latest") ?: "gemini-flash-latest"
        set(v) = prefs.edit().putString("model", v.trim()).apply()
    var language: String
        get() = prefs.getString("lang", "hi-IN") ?: "hi-IN"
        set(v) = prefs.edit().putString("lang", v).apply()
    var onboarded: Boolean
        get() = prefs.getBoolean("onboarded", false)
        set(v) = prefs.edit().putBoolean("onboarded", v).apply()
    var speakReplies: Boolean
        get() = prefs.getBoolean("speak", true)
        set(v) = prefs.edit().putBoolean("speak", v).apply()
    var continuous: Boolean
        get() = prefs.getBoolean("continuous", false)
        set(v) = prefs.edit().putBoolean("continuous", v).apply()

    var wakeWordEnabled: Boolean
        get() = prefs.getBoolean("wake_word_enabled", false)
        set(v) = prefs.edit().putBoolean("wake_word_enabled", v).apply()
}
