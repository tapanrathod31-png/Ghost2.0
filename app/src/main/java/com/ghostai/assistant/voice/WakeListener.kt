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

class WakeListener(context: Context) {

    private val appContext = context.applicationContext
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var running = false

    @Volatile
    private var recorder: AudioRecord? = null

    private var worker: Thread? = null

    fun start(onWake: () -> Unit): Boolean {
        if (running) return true

        if (appContext.checkSelfPermission(Manifest.permission.RECORD_AUDIO)
            != PackageManager.PERMISSION_GRANTED
        ) {
            Log.w(TAG, "Microphone permission missing")
            return false
        }

        running = true
        worker = Thread({
            listenLoop(onWake)
        }, "ghost-wake-listener").also {
            it.start()
        }

        return true
    }

    fun stop() {
        running = false

        runCatching {
            recorder?.let {
                if (it.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    it.stop()
                }
            }
        }

        worker?.interrupt()
        worker = null
    }

    @SuppressLint("MissingPermission")
    private fun listenLoop(onWake: () -> Unit) {
        var engine: WakeEngine? = null
        var audio: AudioRecord? = null
        var detected = false

        try {
            val model = OfflineSpeech.get(appContext).model()
            engine = WakeEngine(model)

            val minimumBuffer = AudioRecord.getMinBufferSize(
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            )

            check(minimumBuffer > 0) {
                "Microphone buffer unavailable: $minimumBuffer"
            }

            audio = AudioRecord(
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                maxOf(minimumBuffer, CHUNK_SIZE * 8)
            )

            check(audio.state == AudioRecord.STATE_INITIALIZED) {
                "Microphone initialization failed"
            }

            recorder = audio
            audio.startRecording()

            val buffer = ShortArray(CHUNK_SIZE)
            var lastWakeAt = 0L

            while (running && audio.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                val count = audio.read(
                    buffer,
                    0,
                    buffer.size,
                    AudioRecord.READ_BLOCKING
                )

                if (count <= 0) continue

                val chunk = if (count == buffer.size) {
                    buffer
                } else {
                    ShortArray(CHUNK_SIZE).also {
                        buffer.copyInto(it, 0, 0, count)
                    }
                }

                if (engine.heard(chunk)) {
                    val now = SystemClock.elapsedRealtime()

                    if (now - lastWakeAt >= COOLDOWN_MS) {
                        lastWakeAt = now
                        detected = true
                        running = false
                        break
                    }
                }
            }
        } catch (error: Exception) {
            if (running) {
                Log.e(TAG, "Wake listener failed", error)
            }
        } finally {
            running = false
            recorder = null

            runCatching {
                if (audio?.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    audio.stop()
                }
            }

            runCatching { audio?.release() }
            runCatching { engine?.close() }

            if (detected) {
                mainHandler.post { onWake() }
            }
        }
    }

    companion object {
        private const val TAG = "GhostWakeListener"
        private const val SAMPLE_RATE = 16_000
        private const val CHUNK_SIZE = 1_280
        private const val COOLDOWN_MS = 2_000L
    }
}
