package com.ghostai.assistant.voice

import org.vosk.Model
import org.vosk.Recognizer

internal class WakeEngine(model: Model) : AutoCloseable {

    private val recognizer = Recognizer(
        model,
        16000.0f,
        WakePhrase.grammar()
    ).apply {
        setWords(true)
    }

    fun heard(chunk: ShortArray): Boolean {
        return try {
            if (recognizer.acceptWaveForm(chunk, chunk.size)) {
                val result = recognizer.result
                WakePhrase.matches(
                    resultJson = result,
                    minConfidence = 0.50f,
                    needOpener = true
                )
            } else {
                val partial = recognizer.partialResult
                val text = org.json.JSONObject(partial)
                    .optString("partial")
                    .lowercase()

                text.contains("hey ghost")
            }
        } catch (_: Exception) {
            false
        }
    }

    fun reset() {
        recognizer.reset()
    }

    override fun close() {
        recognizer.close()
    }
}
