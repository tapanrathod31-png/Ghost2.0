package com.ghostai.assistant.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.ghostai.assistant.actions.*
import com.ghostai.assistant.data.*
import com.ghostai.assistant.net.*
import com.ghostai.assistant.voice.*
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.launch
import retrofit2.HttpException
import java.io.IOException

enum class Phase { IDLE, LISTENING, THINKING, SPEAKING }
data class UiState(
    val phase: Phase = Phase.IDLE,
    val partial: String = "",
    val pending: GhostAction? = null,
    val error: String? = null
)

class GhostViewModel(app: Application) : AndroidViewModel(app) {
    val store = SecureStore(app)
    private val dao = GhostDb.build(app).chat()
    private val repo = GeminiRepository(store)
    private val speech = SpeechController(app)
    private val tts = TtsController(app)
    private val wakeListener = WakeListener(app)
    private val runner = ActionRunner(app)

    val messages = dao.all().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())
    private val _ui = MutableStateFlow(UiState())
    val ui = _ui.asStateFlow()

    fun setError(e: String?) = _ui.update { it.copy(error = e) }

    fun toggleListening() {
        wakeListener.stop()
        if (_ui.value.phase == Phase.LISTENING) {
            speech.stop()
            _ui.update { it.copy(phase = Phase.IDLE) }
            return
        }
        tts.stop()
        listen()
    }

    fun setWakeWordEnabled(enabled: Boolean) {
        store.wakeWordEnabled = enabled
        if (!enabled) {
            wakeListener.stop()
        } else if (_ui.value.phase == Phase.IDLE && !startWakeListener()) {
            store.wakeWordEnabled = false
        }
    }

    private fun startWakeListener(): Boolean {
        val started = wakeListener.start {
            if (_ui.value.phase == Phase.IDLE) listen()
        }
        if (!started) {
            setError("Microphone permission nahi mili. Settings mein permission allow karein.")
        }
        return started
    }

    private fun listen() {
        wakeListener.stop()
        _ui.update { it.copy(phase = Phase.LISTENING, partial = "", error = null) }
        speech.start(
            store.language,
            onPartial = { p -> _ui.update { it.copy(partial = p) } },
            onResult = { t -> send(t) },
            fail = { e -> _ui.update { it.copy(phase = Phase.IDLE, partial = "", error = e) } }
        )
    }

    fun send(text: String) {
        val t = text.trim()
        if (t.isEmpty()) return
        tts.stop()
        viewModelScope.launch {
            _ui.update { it.copy(phase = Phase.THINKING, partial = "", error = null) }
            dao.insert(ChatMessage(role = "user", text = t))
            val reply = try {
                repo.reply(dao.recent(20).reversed())
            } catch (e: Exception) {
                _ui.update { it.copy(phase = Phase.IDLE, error = friendly(e)) }
                return@launch
            }
            val (shown, action) = ActionParser.split(reply)
            dao.insert(ChatMessage(role = "model", text = shown))
            if (action != null) {
                if (runner.needsConfirmation(action)) _ui.update { it.copy(pending = action) }
                else runner.run(action)?.let { err -> _ui.update { it.copy(error = err) } }
            }
            afterReply(shown)
        }
    }

    private fun afterReply(shown: String) {
        val finish = {
            _ui.update { it.copy(phase = Phase.IDLE) }
            if (_ui.value.pending == null) {
                if (store.wakeWordEnabled) startWakeListener()
                else if (store.continuous) listen()
            }
        }
        if (store.speakReplies) { _ui.update { it.copy(phase = Phase.SPEAKING) }; tts.speak(shown, finish) } else finish()
    }

    fun confirmPending() {
        val a = _ui.value.pending ?: return
        _ui.update { it.copy(pending = null) }
        runner.run(a)?.let { err -> _ui.update { it.copy(error = err) } }
    }

    fun cancelPending() { _ui.update { it.copy(pending = null) } }
    fun clearHistory() { viewModelScope.launch { dao.clear() } }

    private fun friendly(e: Exception) = when (e) {
        is MissingKey -> "Settings mein apni Gemini API key daalein."
        is EmptyReply -> "Gemini ne khaali jawab diya. Dobara try karein."
        is HttpException -> when (e.code()) {
            400, 403 -> "Gemini HTTP ${e.code()}: ${e.response()?.errorBody()?.string()?.take(500) ?: "No error details"}"
            404 -> "Model naam galat hai (Settings check karein)."
            429 -> "Quota khatam ya bahut zyada requests. Thodi der baad try karein."
            else -> "Gemini error ${e.code()}."
        }
        is IOException -> "Internet connection check karein."
        else -> "Kuch gadbad ho gayi: ${e.message}"
    }

    override fun onCleared() {
        wakeListener.stop()
        speech.stop()
        tts.shutdown()
    }
}
