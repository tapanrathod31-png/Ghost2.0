package com.ghostai.assistant

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import com.ghostai.assistant.ui.GhostApp
import com.ghostai.assistant.ui.GhostTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        val assistantLaunch = intent?.action == Intent.ACTION_ASSIST
        if (assistantLaunch) {
            setIntent(Intent(this, MainActivity::class.java))
        }

        setContent {
            GhostTheme {
                GhostApp(startListening = assistantLaunch)
            }
        }
    }
}
