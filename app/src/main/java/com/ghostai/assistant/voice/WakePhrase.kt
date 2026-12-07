package com.ghostai.assistant.voice

import org.json.JSONArray
import org.json.JSONObject

internal object WakePhrase {
    const val PHRASE = "Hey Ghost"
    private const val NAME = "ghost"

    private val openers = setOf("hey", "hi", "hay", "ok", "okay")

    fun grammar(): String {
        return JSONArray()
            .put(PHRASE.lowercase())
            .put(NAME)
            .put("[unk]")
            .toString()
    }

    fun inPartial(partial: String): Boolean {
        return partial.lowercase().contains(NAME)
    }

    fun confidence(resultJson: String, needOpener: Boolean = true): Float {
        return try {
            val words = JSONObject(resultJson).optJSONArray("result")
                ?: return 0f

            for (i in 0 until words.length()) {
                val item = words.optJSONObject(i) ?: continue
                val word = item.optString("word").lowercase()

                if (word == NAME) {
                    if (needOpener) {
                        if (i == 0) return 0f
                        val previous = words.optJSONObject(i - 1)
                            ?.optString("word")
                            ?.lowercase() ?: return 0f

                        if (previous !in openers) return 0f
                    }

                    return item.optDouble("conf", 0.0).toFloat()
                }
            }
            0f
        } catch (_: Exception) {
            0f
        }
    }

    fun matches(
        resultJson: String,
        minConfidence: Float = 0.50f,
        needOpener: Boolean = true
    ): Boolean {
        return confidence(resultJson, needOpener) >= minConfidence
    }
}
