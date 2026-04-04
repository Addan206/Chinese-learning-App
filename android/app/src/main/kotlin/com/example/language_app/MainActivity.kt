package com.example.language_app

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale
import java.util.UUID
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.example.language_app/native"
        private const val STT_REQUEST = 100

        private val CN_STT_ENGINES = listOf(
            "com.heytap.speechassist" to "com.heytap.speechassist.recognition.RecognitionService",
            "com.coloros.speechassist" to "com.coloros.speechassist.recognition.RecognitionService",
            "com.iflytek.speechsuite" to "com.iflytek.speechsuite.SpeechService",
            "com.oppo.speechassist" to "com.oppo.speechassist.RecognitionService",
            "com.realme.speechassist" to "com.realme.speechassist.recognition.RecognitionService",
            "com.xiaomi.mibrain.speech" to "com.xiaomi.mibrain.speech.SpeechService",
            "com.baidu.input" to "com.baidu.speech.SpeechRecognitionService"
        )
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    // ── TTS ───────────────────────────────────────────────────────
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pendingTtsResult: MethodChannel.Result? = null

    // ── STT ───────────────────────────────────────────────────────
    private var sttResult: MethodChannel.Result? = null
    private var speechRecognizer: SpeechRecognizer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Init TTS immediately on startup
        initTts()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    // ── TTS methods ───────────────────────────────
                    "speak" -> {
                        val text  = call.argument<String>("text")  ?: ""
                        val pitch = call.argument<Double>("pitch")?.toFloat() ?: 1.0f
                        val rate  = call.argument<Double>("rate")?.toFloat()  ?: 0.5f
                        doSpeak(text, pitch, rate, result)
                    }

                    "stopTts" -> {
                        tts?.stop()
                        pendingTtsResult?.success(null)
                        pendingTtsResult = null
                        result.success(null)
                    }

                    // ── STT methods ───────────────────────────────
                    "startSTT" -> {
                        val locale = call.argument<String>("locale") ?: "zh-CN"
                        sttResult = result
                        tryNextEngine(locale, 0)
                    }

                    "stopSTT" -> {
                        speechRecognizer?.stopListening()
                        result.success("")
                    }

                    "cancelSTT" -> {
                        speechRecognizer?.cancel()
                        speechRecognizer?.destroy()
                        speechRecognizer = null
                        sttResult = null
                        result.success("")
                    }

                    else -> result.notImplemented()
                }
            }
    }

    // ══════════════════════════════════════════════════════════════
    // TTS IMPLEMENTATION
    // Uses Android TextToSpeech directly — works on every device
    // including OPPO/Huawei/Xiaomi CN ROM without Google TTS.
    // ══════════════════════════════════════════════════════════════

    private fun initTts() {
        tts = TextToSpeech(this) { status ->
            ttsReady = (status == TextToSpeech.SUCCESS)
            if (ttsReady) {
                // Try Simplified Chinese first, fall back to Chinese
                var result = tts!!.setLanguage(Locale.SIMPLIFIED_CHINESE)
                if (result == TextToSpeech.LANG_MISSING_DATA ||
                    result == TextToSpeech.LANG_NOT_SUPPORTED) {
                    result = tts!!.setLanguage(Locale.CHINESE)
                }
                if (result == TextToSpeech.LANG_MISSING_DATA ||
                    result == TextToSpeech.LANG_NOT_SUPPORTED) {
                    // Last resort — use default locale
                    tts!!.setLanguage(Locale.getDefault())
                }
                android.util.Log.d("TTS", "TTS ready, language result: $result")
            } else {
                android.util.Log.e("TTS", "TTS init FAILED, status=$status")
            }
        }
    }

    private fun doSpeak(text: String, pitch: Float, rate: Float,
                        result: MethodChannel.Result) {
        if (!ttsReady || tts == null) {
            // Not ready yet — wait and retry
            android.util.Log.d("TTS", "TTS not ready, retrying in 300ms")
            mainHandler.postDelayed({
                doSpeak(text, pitch, rate, result)
            }, 300)
            return
        }

        // Cancel any previous pending result
        pendingTtsResult?.success(null)
        pendingTtsResult = result

        tts!!.stop()
        tts!!.setPitch(pitch)
        tts!!.setSpeechRate(rate)

        val uttId = UUID.randomUUID().toString()

        tts!!.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {
                android.util.Log.d("TTS", "onStart: $utteranceId")
            }

            override fun onDone(utteranceId: String?) {
                android.util.Log.d("TTS", "onDone: $utteranceId")
                mainHandler.post {
                    if (pendingTtsResult != null) {
                        pendingTtsResult!!.success(null)
                        pendingTtsResult = null
                    }
                }
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                android.util.Log.e("TTS", "onError: $utteranceId")
                mainHandler.post {
                    if (pendingTtsResult != null) {
                        pendingTtsResult!!.success(null)
                        pendingTtsResult = null
                    }
                }
            }

            override fun onError(utteranceId: String?, errorCode: Int) {
                android.util.Log.e("TTS", "onError: $utteranceId code=$errorCode")
                mainHandler.post {
                    if (pendingTtsResult != null) {
                        pendingTtsResult!!.success(null)
                        pendingTtsResult = null
                    }
                }
            }
        })

        val params = Bundle()
        params.putString(TextToSpeech.Engine.KEY_PARAM_UTTERANCE_ID, uttId)

        val speakResult = tts!!.speak(text, TextToSpeech.QUEUE_FLUSH, params, uttId)
        android.util.Log.d("TTS", "speak() returned: $speakResult for text='$text' pitch=$pitch rate=$rate")

        if (speakResult == TextToSpeech.ERROR) {
            android.util.Log.e("TTS", "speak() returned ERROR — TTS engine problem")
            mainHandler.post {
                pendingTtsResult?.success(null)
                pendingTtsResult = null
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // STT IMPLEMENTATION
    // ══════════════════════════════════════════════════════════════

    private fun tryNextEngine(locale: String, index: Int) {
        if (index < CN_STT_ENGINES.size) {
            val (pkg, svc) = CN_STT_ENGINES[index]
            if (isInstalled(pkg)) {
                android.util.Log.d("STT", "Trying CN engine: $pkg")
                startWithComponent(locale, pkg, svc,
                    onError = { tryNextEngine(locale, index + 1) })
            } else {
                tryNextEngine(locale, index + 1)
            }
            return
        }
        android.util.Log.d("STT", "Trying default SpeechRecognizer")
        startDefault(locale)
    }

    private fun startWithComponent(locale: String, pkg: String, svc: String,
                                   onError: () -> Unit) {
        speechRecognizer?.destroy()
        val comp = ComponentName(pkg, svc)
        speechRecognizer = try {
            SpeechRecognizer.createSpeechRecognizer(this, comp)
        } catch (e: Exception) { null }

        if (speechRecognizer == null) { onError(); return }

        speechRecognizer!!.setRecognitionListener(makeListener(
            onResult = { deliverSTT(it) },
            onError  = { speechRecognizer?.destroy(); speechRecognizer = null; onError() }
        ))
        try {
            speechRecognizer!!.startListening(buildSTTIntent(locale))
        } catch (e: Exception) {
            speechRecognizer?.destroy(); speechRecognizer = null; onError()
        }
    }

    private fun startDefault(locale: String) {
        speechRecognizer?.destroy()
        speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this)
        if (speechRecognizer == null) { deliverSTT(""); return }

        speechRecognizer!!.setRecognitionListener(makeListener(
            onResult = { deliverSTT(it) },
            onError  = { deliverSTT("") }
        ))
        try {
            speechRecognizer!!.startListening(buildSTTIntent(locale))
        } catch (e: Exception) { deliverSTT("") }
    }

    private fun makeListener(onResult: (String) -> Unit,
                             onError: (Int) -> Unit) = object : RecognitionListener {
        override fun onReadyForSpeech(p: Bundle?) {}
        override fun onBeginningOfSpeech() {}
        override fun onRmsChanged(v: Float) {}
        override fun onBufferReceived(b: ByteArray?) {}
        override fun onEndOfSpeech() {}
        override fun onPartialResults(p: Bundle?) {}
        override fun onEvent(t: Int, p: Bundle?) {}
        override fun onResults(r: Bundle?) {
            val text = r?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                ?.firstOrNull() ?: ""
            onResult(text)
        }
        override fun onError(error: Int) = onError(error)
    }

    private fun buildSTTIntent(locale: String) =
        Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, locale)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent
                .EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 2500L)
            putExtra(RecognizerIntent
                .EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 1500L)
        }

    private fun deliverSTT(text: String) {
        mainHandler.post { sttResult?.success(text); sttResult = null }
    }

    private fun isInstalled(pkg: String) = try {
        packageManager.getPackageInfo(pkg, 0); true
    } catch (e: PackageManager.NameNotFoundException) { false }

    override fun onDestroy() {
        tts?.stop(); tts?.shutdown(); tts = null
        speechRecognizer?.destroy(); speechRecognizer = null
        super.onDestroy()
    }
}
