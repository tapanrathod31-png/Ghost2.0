package com.ghostai.assistant.voice

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import org.json.JSONObject
import org.vosk.Model
import org.vosk.Recognizer
import java.io.File
import java.util.concurrent.Executors

/**
 * Ghost's original on-demand offline speech recognizer.
 * Uses the Vosk Android library and its separately licensed model.
 */
class OfflineSpeech private constructor(context: Context) {

    private val appContext = context.applicationContext
    private val mainHandler = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor { task ->
        Thread(task, "ghost-offline-speech")
    }

    @Volatile
    private var loadedModel: Model? = null

    fun available(): Boolean = runCatching {
        appContext.assets.open("$ASSET_FOLDER/am/final.mdl").use { }
        true
    }.getOrDefault(false)

    fun listen(done: (List<String>) -> Unit) {
        worker.execute {
            val result = runCatching { recognizeOnce() }
                .onFailure {
                    Log.w(TAG, "Offline recognition unavailable", it)
                }
                .getOrDefault(emptyList())

            mainHandler.post { done(result) }
        }
    }

    fun release() {
        worker.execute {
            runCatching { loadedModel?.close() }
            loadedModel = null
        }
    }

    internal fun model(): Model = getModel()

    private fun getModel(): Model {
        loadedModel?.let { return it }

        val modelDirectory = File(
            appContext.filesDir,
            MODEL_DIRECTORY
        )

        val requiredFile = File(modelDirectory, "am/final.mdl")

        if (!requiredFile.exists()) {
            copyAssetTree(ASSET_FOLDER, modelDirectory)
        }

        check(requiredFile.exists()) {
            "Offline speech model is missing"
        }

        return Model(modelDirectory.absolutePath).also {
            loadedModel = it
        }
    }

    private fun copyAssetTree(assetPath: String, destination: File) {
        val children = appContext.assets.list(assetPath).orEmpty()

        if (children.isNotEmpty()) {
            destination.mkdirs()

            children.forEach { child ->
                copyAssetTree(
                    "$assetPath/$child",
                    File(destination, child)
                )
            }
        } else {
            destination.parentFile?.mkdirs()

            appContext.assets.open(assetPath).use { input ->
                destination.outputStream().use { output ->
                    input.copyTo(output)
                }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun recognizeOnce(): List<String> {
        if (
            appContext.checkSelfPermission(Manifest.permission.RECORD_AUDIO)
            != PackageManager.PERMISSION_GRANTED
        ) {
            Log.w(TAG, "Microphone permission has not been granted")
            return emptyList()
        }

        val model = getModel()

        val minimumBuffer = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )

        check(minimumBuffer > 0) {
            "Microphone audio buffer is unavailable"
        }

        val recorder = AudioRecord(
            MediaRecorder.AudioSource.VOICE_RECOGNITION,
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            maxOf(minimumBuffer, SAMPLE_RATE * 2)
        )

        check(recorder.state == AudioRecord.STATE_INITIALIZED) {
            recorder.release()
            "Microphone could not be initialized"
        }

        val recognizer = Recognizer(model, SAMPLE_RATE.toFloat())
        recognizer.setMaxAlternatives(MAX_ALTERNATIVES)

        try {
            recorder.startRecording()

            val buffer = ShortArray(CHUNK_SIZE)
            val startedAt = SystemClock.elapsedRealtime()
            var recognized = emptyList<String>()

            while (
                SystemClock.elapsedRealtime() - startedAt < LISTEN_DURATION_MS
            ) {
                val count = recorder.read(buffer, 0, buffer.size)

                if (count <= 0) break

                if (recognizer.acceptWaveForm(buffer, count)) {
                    val words = parseResults(recognizer.result)

                    if (words.isNotEmpty()) {
                        recognized = words
                        break
                    }
                }
            }

            if (recognized.isEmpty()) {
                recognized = parseResults(recognizer.finalResult)
            }

            return recognized.take(MAX_ALTERNATIVES)
        } finally {
            runCatching {
                if (recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    recorder.stop()
                }
            }

            recorder.release()
            recognizer.close()
        }
    }

    private fun parseResults(json: String): List<String> {
        return runCatching {
            val objectValue = JSONObject(json)
            val results = mutableListOf<String>()
            val alternatives = objectValue.optJSONArray("alternatives")

            if (alternatives != null) {
                for (index in 0 until alternatives.length()) {
                    val text = alternatives
                        .optJSONObject(index)
                        ?.optString("text")
                        ?.trim()
                        .orEmpty()

                    if (text.isNotEmpty()) results.add(text)
                }
            }

            val primary = objectValue.optString("text").trim()

            if (primary.isNotEmpty()) {
                results.add(0, primary)
            }

            results.distinct().take(MAX_ALTERNATIVES)
        }.getOrDefault(emptyList())
    }

    companion object {
        private const val TAG = "GhostOfflineSpeech"
        private const val ASSET_FOLDER = "vosk"
        private const val MODEL_DIRECTORY = "ghost-vosk-en-in"
        private const val SAMPLE_RATE = 16_000
        private const val CHUNK_SIZE = 4_000
        private const val LISTEN_DURATION_MS = 8_000L
        private const val MAX_ALTERNATIVES = 3

        @Volatile
        private var instance: OfflineSpeech? = null

        fun get(context: Context): OfflineSpeech {
            return instance ?: synchronized(this) {
                instance ?: OfflineSpeech(context.applicationContext).also {
                    instance = it
                }
            }
        }
    }
}
