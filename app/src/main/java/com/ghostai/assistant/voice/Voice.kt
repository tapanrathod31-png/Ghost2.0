package com.ghostai.assistant.voice

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale

/** Wraps Android SpeechRecognizer. Call from the main thread only. */
class SpeechController(private val ctx: Context) {
    private var rec: SpeechRecognizer? = null

    fun start(lang: String, onPartial: (String) -> Unit, onResult: (String) -> Unit, fail: (String?) -> Unit) {
        stop()
        if (!SpeechRecognizer.isRecognitionAvailable(ctx)) {
            fail("Is phone par speech recognition available nahi hai."); return
        }
        val r = SpeechRecognizer.createSpeechRecognizer(ctx)
        rec = r
        r.setRecognitionListener(object : RecognitionListener {
            override fun onResults(b: Bundle?) {
                val t = b?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull().orEmpty()
                if (t.isBlank()) fail(null) else onResult(t)
            }
            override fun onPartialResults(b: Bundle?) {
                b?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.let(onPartial)
            }
            override fun onError(error: Int) {
                fail(
                    when (error) {
                        SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT, SpeechRecognizer.ERROR_CLIENT -> null
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Mic permission chahiye."
                        SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
                            "Speech service ke liye internet check karein."
                        else -> "Voice error ($error)"
                    }
                )
            }
            override fun onReadyForSpeech(p: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(v: Float) {}
            override fun onBufferReceived(b: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onEvent(t: Int, p: Bundle?) {}
        })
        r.startListening(
            Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE, lang)
                .putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
        )
    }

    fun stop() {
        rec?.let { runCatching { it.cancel(); it.destroy() } }
        rec = null
    }
}

class TtsController(ctx: Context) {
    private var tts: TextToSpeech? = null
    private var ready = false
    private val main = Handler(Looper.getMainLooper())
    private var onDone: (() -> Unit)? = null

    init {
        tts = TextToSpeech(ctx) { status ->
            ready = status == TextToSpeech.SUCCESS
            tts?.setPitch(1.12f)
            tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) {}
                override fun onDone(id: String?) = finish()
                @Deprecated("Deprecated in Java") override fun onError(id: String?) = finish()
            })
        }
    }

    private fun finish() { main.post { val cb = onDone; onDone = null; cb?.invoke() } }

    fun speak(text: String, done: () -> Unit) {
        val t = tts
        val spoken = text.replace(Regex("```.*?```", RegexOption.DOT_MATCHES_ALL), " ")
            .replace(Regex("[*#_`]"), "").trim()
        if (!ready || t == null || spoken.isBlank()) { done(); return }
        val hindi = spoken.any { it in '\u0900'..'\u097F' }
        val loc = if (hindi) Locale("hi", "IN") else Locale("en", "IN")
        if (t.isLanguageAvailable(loc) >= TextToSpeech.LANG_AVAILABLE) t.language = loc
        // Best effort: prefer a voice labelled female. Users can change the voice in system TTS settings.
        runCatching {
            t.voices?.firstOrNull {
                it.locale.language == loc.language &&
                    (it.name.contains("female", true) || it.name.contains("-hia-") || it.name.contains("-ena-"))
            }?.let { t.voice = it }
        }
        onDone = done
        t.speak(spoken, TextToSpeech.QUEUE_FLUSH, null, "ghost")
    }

    fun stop() { onDone = null; tts?.stop() }
    fun shutdown() { tts?.shutdown() }
}
