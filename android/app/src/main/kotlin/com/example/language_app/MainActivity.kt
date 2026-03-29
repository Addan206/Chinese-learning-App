package com.example.language_app

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL     = "com.example.language_app/native"
        private const val STT_REQUEST = 100

        private val CN_STT_ENGINES = listOf(
            "com.heytap.speechassist" to
                "com.heytap.speechassist.recognition.RecognitionService",
            "com.coloros.speechassist" to
                "com.coloros.speechassist.recognition.RecognitionService",
            "com.iflytek.speechsuite" to
                "com.iflytek.speechsuite.SpeechService",
            "com.oppo.speechassist" to
                "com.oppo.speechassist.RecognitionService",
            "com.realme.speechassist" to
                "com.realme.speechassist.recognition.RecognitionService",
            "com.xiaomi.mibrain.speech" to
                "com.xiaomi.mibrain.speech.SpeechService",
            "com.baidu.input" to
                "com.baidu.speech.SpeechRecognitionService"
        )
    }

    private var sttResult: MethodChannel.Result? = null
    private var speechRecognizer: SpeechRecognizer? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    // ── STT ───────────────────────────────────────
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

    // ── STT engine chain ─────────────────────────────────────────
    private fun tryNextEngine(locale: String, index: Int) {
        if (index < CN_STT_ENGINES.size) {
            val (pkg, svc) = CN_STT_ENGINES[index]
            if (isInstalled(pkg)) {
                log("Trying CN engine: $pkg")
                startWithComponent(locale, pkg, svc,
                    onError = { tryNextEngine(locale, index + 1) })
            } else {
                tryNextEngine(locale, index + 1)
            }
            return
        }
        log("Trying default SpeechRecognizer")
        startDefault(locale)
    }

    private fun startWithComponent(locale: String, pkg: String, svc: String,
                                   onError: () -> Unit) {
        speechRecognizer?.destroy()
        val comp = android.content.ComponentName(pkg, svc)
        speechRecognizer = try {
            SpeechRecognizer.createSpeechRecognizer(this, comp)
        } catch (e: Exception) { null }

        if (speechRecognizer == null) { onError(); return }

        speechRecognizer?.setRecognitionListener(makeListener(
            onResult = { deliverSTT(it) },
            onError  = { speechRecognizer?.destroy(); speechRecognizer = null; onError() }
        ))
        try {
            speechRecognizer?.startListening(buildIntent(locale))
        } catch (e: Exception) {
            speechRecognizer?.destroy(); speechRecognizer = null; onError()
        }
    }

    private fun startDefault(locale: String) {
        speechRecognizer?.destroy()
        speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this)
        if (speechRecognizer == null) { deliverSTT(""); return }

        speechRecognizer?.setRecognitionListener(makeListener(
            onResult = { deliverSTT(it) },
            onError  = { deliverSTT("") }
        ))
        try {
            speechRecognizer?.startListening(buildIntent(locale))
        } catch (e: Exception) { deliverSTT("") }
    }

    private fun makeListener(onResult: (String) -> Unit, onError: (Int) -> Unit) =
        object : RecognitionListener {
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

    private fun buildIntent(locale: String) =
        Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, locale)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 2500L)
            putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 1500L)
        }

    private fun deliverSTT(text: String) {
        mainHandler.post { sttResult?.success(text); sttResult = null }
    }

    private fun isInstalled(pkg: String) = try {
        packageManager.getPackageInfo(pkg, 0); true
    } catch (e: PackageManager.NameNotFoundException) { false }

    private fun log(msg: String) = android.util.Log.d("STT", msg)

    override fun onDestroy() {
        speechRecognizer?.destroy()
        super.onDestroy()
    }
}
