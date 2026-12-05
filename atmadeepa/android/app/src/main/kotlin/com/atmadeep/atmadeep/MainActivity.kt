package com.atmadeep.atmadeep

import android.Manifest
import android.app.UiModeManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognitionService
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin
import kotlin.math.sqrt

class MainActivity : FlutterActivity() {
    private val launchThemeChannel = "com.atmadeep.atmadeep/launch_theme"
    private val speechChannelName = "com.atmadeep.atmadeep/speech_recognizer"
    private val speechPermissionReqCode = 28540

    private val mainHandler = Handler(Looper.getMainLooper())
    private val earconExecutor = Executors.newSingleThreadExecutor()

    private var speechChannel: MethodChannel? = null
    private var speechRecognizer: SpeechRecognizer? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var endOfSpeechRunnable: Runnable? = null
    private var pendingStartRunnable: Runnable? = null
    private var pendingRetryRunnable: Runnable? = null

    private var activeSessionId: Long = 0L
    private var isNativeListening = false
    private var hasDeliveredFinalResult = false
    private val completedSegments = mutableListOf<String>()
    private var currentSegmentPartial: String = ""
    private var lastPartialRecognition: String = ""
    private var lastRmsDb: Float = -2f
    private var lastBufferFrequencyHz: Double = 0.0
    private var smoothedFrequencyHz: Double = 0.0
    private var currentLocaleBcp47: String = "en-US"
    private var currentRetryCount: Int = 0
    private var sessionStartTimeMs: Long = 0L
    @Volatile
    private var lastEarconTimestampMs: Long = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            when (getPreferences(Context.MODE_PRIVATE).getString("themeMode", "system")) {
                "light" -> setTheme(R.style.LaunchThemeLight)
                "dark" -> setTheme(R.style.LaunchThemeDark)
            }
        }
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { view -> view.remove() }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, launchThemeChannel)
            .setMethodCallHandler { call, result ->
                if (call.method != "setThemeMode") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val themeMode = call.arguments as? String
                if (themeMode !in setOf("light", "dark", "system")) {
                    result.error("invalid_theme", "Unsupported theme mode: $themeMode", null)
                    return@setMethodCallHandler
                }

                getPreferences(Context.MODE_PRIVATE)
                    .edit()
                    .putString("themeMode", themeMode)
                    .apply()

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val nativeMode = when (themeMode) {
                        "light" -> UiModeManager.MODE_NIGHT_NO
                        "dark" -> UiModeManager.MODE_NIGHT_YES
                        else -> UiModeManager.MODE_NIGHT_AUTO
                    }
                    getSystemService(UiModeManager::class.java)
                        .setApplicationNightMode(nativeMode)
                }
                result.success(null)
            }

        speechChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            speechChannelName
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "initialize" -> handleSpeechInitialize(result)
                    "startListening" -> {
                        val localeId = call.argument<String>("localeId")
                        handleStartListening(localeId, result)
                    }
                    "stopListening" -> handleStopListening(result)
                    "cancel" -> handleCancelListening(result)
                    "playEarcon" -> {
                        val type = call.argument<String>("type") ?: "start"
                        playSingleEarcon(type)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun hasRecordAudioPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun isSpeechRecognitionSupported(): Boolean {
        if (SpeechRecognizer.isRecognitionAvailable(this)) return true
        val services = packageManager.queryIntentServices(
            Intent(RecognitionService.SERVICE_INTERFACE),
            0
        )
        return services.isNotEmpty()
    }

    private fun handleSpeechInitialize(result: MethodChannel.Result) {
        if (hasRecordAudioPermission()) {
            result.success(isSpeechRecognitionSupported())
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            speechPermissionReqCode
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == speechPermissionReqCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            val pending = pendingPermissionResult
            pendingPermissionResult = null
            pending?.success(granted && isSpeechRecognitionSupported())
        }
    }

    private fun normalizeBcp47Locale(rawLocale: String?): String {
        val cleaned = (rawLocale ?: "").trim().replace('_', '-')
        if (cleaned.isEmpty()) return "en-US"
        val lower = cleaned.lowercase()
        return when {
            lower.startsWith("ne") -> "ne-NP"
            lower.startsWith("hi") -> "hi-IN"
            lower.startsWith("en-in") -> "en-IN"
            lower.startsWith("en") -> "en-US"
            else -> cleaned
        }
    }

    private fun createGoogleSpeechRecognizer(): SpeechRecognizer? {
        return try {
            val services = packageManager.queryIntentServices(
                Intent(RecognitionService.SERVICE_INTERFACE),
                0
            )
            val googleTtsService = services.firstOrNull {
                it.serviceInfo?.packageName == "com.google.android.tts"
            }?.serviceInfo
            val googleSearchService = services.firstOrNull {
                it.serviceInfo?.packageName == "com.google.android.googlequicksearchbox"
            }?.serviceInfo

            when {
                googleTtsService != null -> SpeechRecognizer.createSpeechRecognizer(
                    this,
                    ComponentName(googleTtsService.packageName, googleTtsService.name)
                )
                SpeechRecognizer.isRecognitionAvailable(this) ->
                    SpeechRecognizer.createSpeechRecognizer(this)
                googleSearchService != null -> SpeechRecognizer.createSpeechRecognizer(
                    this,
                    ComponentName(googleSearchService.packageName, googleSearchService.name)
                )
                services.isNotEmpty() && services.first().serviceInfo != null -> {
                    val info = services.first().serviceInfo!!
                    SpeechRecognizer.createSpeechRecognizer(
                        this,
                        ComponentName(info.packageName, info.name)
                    )
                }
                else -> SpeechRecognizer.createSpeechRecognizer(this)
            }
        } catch (_: Exception) {
            try {
                SpeechRecognizer.createSpeechRecognizer(this)
            } catch (_: Exception) {
                null
            }
        }
    }

    private fun cancelScheduledRunnables() {
        endOfSpeechRunnable?.let { mainHandler.removeCallbacks(it) }
        endOfSpeechRunnable = null
        pendingStartRunnable?.let { mainHandler.removeCallbacks(it) }
        pendingStartRunnable = null
        pendingRetryRunnable?.let { mainHandler.removeCallbacks(it) }
        pendingRetryRunnable = null
    }

    private fun cancelEndOfSpeechWatchdog() {
        endOfSpeechRunnable?.let { mainHandler.removeCallbacks(it) }
        endOfSpeechRunnable = null
    }

    private fun buildFullTranscript(activeSegmentText: String = currentSegmentPartial): String {
        val prefix = completedSegments.joinToString(" ").trim()
        val tail = activeSegmentText.trim()
        return when {
            prefix.isEmpty() -> tail
            tail.isEmpty() -> prefix
            else -> "$prefix $tail"
        }.trim()
    }

    private fun destroySpeechRecognizer() {
        speechRecognizer?.let { recognizer ->
            try {
                recognizer.setRecognitionListener(null)
                recognizer.cancel()
            } catch (_: Exception) {
            }
            try {
                recognizer.destroy()
            } catch (_: Exception) {
            }
        }
        speechRecognizer = null
    }

    private fun buildRecognizeIntent(bcp47: String): Intent {
        return Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
            )
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, bcp47)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, bcp47)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 5)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, packageName)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                // Keep a single continuous recognizer session alive across brief pauses
                // so the microphone stays open until the 2-3s silence timer stops it.
                putExtra(
                    RecognizerIntent.EXTRA_SEGMENTED_SESSION,
                    RecognizerIntent.EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS
                )
            }
            putExtra(
                RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS,
                3000
            )
            putExtra(
                RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS,
                3000
            )
            putExtra(
                RecognizerIntent.EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS,
                60000
            )
        }
    }

    private fun attachRecognitionListener(recognizer: SpeechRecognizer, sessionId: Long) {
        recognizer.setRecognitionListener(object : RecognitionListener {
            override fun onReadyForSpeech(params: Bundle?) {
                if (sessionId != activeSessionId) return
                isNativeListening = true
                speechChannel?.invokeMethod("onStatus", "listening")
            }

            override fun onBeginningOfSpeech() {
                if (sessionId != activeSessionId) return
                cancelEndOfSpeechWatchdog()
                isNativeListening = true
                speechChannel?.invokeMethod("onStatus", "listening")
            }

            override fun onRmsChanged(rmsdB: Float) {
                if (sessionId != activeSessionId) return

                val noiseFloorDb = 1.2f
                val maxSpeechDb = 9.5f
                val gated = if (rmsdB <= noiseFloorDb) {
                    0f
                } else {
                    ((rmsdB - noiseFloorDb) / (maxSpeechDb - noiseFloorDb)).coerceIn(0f, 1f)
                }
                val volumeNormalized = if (gated <= 0f) {
                    0f
                } else {
                    sqrt(gated.toDouble()).toFloat().coerceIn(0.08f, 1f)
                }

                val delta = abs(rmsdB - lastRmsDb).coerceIn(0f, 8f)
                lastRmsDb = rmsdB

                val targetFreq = if (volumeNormalized > 0.05f) {
                    if (lastBufferFrequencyHz > 60.0) {
                        lastBufferFrequencyHz
                    } else {
                        (120.0 + volumeNormalized * 245.0 + delta * 28.0).coerceIn(85.0, 680.0)
                    }
                } else {
                    0.0
                }
                smoothedFrequencyHz = if (targetFreq <= 0.0) {
                    smoothedFrequencyHz * 0.45
                } else if (smoothedFrequencyHz <= 10.0) {
                    targetFreq
                } else {
                    smoothedFrequencyHz * 0.50 + targetFreq * 0.50
                }
                val reportedFreq = if (volumeNormalized <= 0f || smoothedFrequencyHz < 25.0) {
                    0.0
                } else {
                    smoothedFrequencyHz
                }

                speechChannel?.invokeMethod(
                    "onSoundLevel",
                    mapOf(
                        "level" to (volumeNormalized * 10.0).toDouble(),
                        "normalized" to volumeNormalized.toDouble(),
                        "frequency" to reportedFreq
                    )
                )
            }

            override fun onBufferReceived(buffer: ByteArray?) {
                if (sessionId != activeSessionId) return
                if (buffer == null || buffer.size < 8) return
                var zeroCrossings = 0
                var prevSample = ((buffer[1].toInt() shl 8) or (buffer[0].toInt() and 0xFF)).toShort()
                var sampleCount = 1
                var i = 2
                while (i + 1 < buffer.size) {
                    val sample = ((buffer[i + 1].toInt() shl 8) or (buffer[i].toInt() and 0xFF)).toShort()
                    if ((prevSample >= 0 && sample < 0) || (prevSample < 0 && sample >= 0)) {
                        zeroCrossings++
                    }
                    prevSample = sample
                    sampleCount++
                    i += 2
                }
                if (sampleCount > 4) {
                    val estHz = (zeroCrossings.toDouble() * 16000.0) / (2.0 * sampleCount.toDouble())
                    if (estHz in 75.0..1200.0) {
                        lastBufferFrequencyHz = estHz
                    }
                }
            }

            override fun onEndOfSpeech() {
                if (sessionId != activeSessionId) return
            }

            override fun onPartialResults(partialResults: Bundle?) {
                if (sessionId != activeSessionId) return
                val stable = partialResults
                    ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    ?.firstOrNull()
                    ?.trim()
                    ?: ""
                val unstable = partialResults
                    ?.getStringArrayList("android.speech.extra.UNSTABLE_TEXT")
                    ?.firstOrNull()
                    ?.trim()
                    ?: ""
                val segmentText = when {
                    stable.isEmpty() -> unstable
                    unstable.isEmpty() -> stable
                    stable.endsWith(unstable, ignoreCase = true) -> stable
                    else -> "$stable $unstable"
                }.trim()

                if (segmentText.isNotEmpty()) {
                    currentSegmentPartial = segmentText
                    val fullText = buildFullTranscript(segmentText)
                    lastPartialRecognition = fullText
                    speechChannel?.invokeMethod(
                        "onResult",
                        mapOf("text" to fullText, "isFinal" to false)
                    )
                }
            }

            override fun onSegmentResults(segmentResults: Bundle) {
                if (sessionId != activeSessionId) return
                val seg = segmentResults
                    .getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    ?.firstOrNull()
                    ?.trim()
                    ?.takeUnless { it.isEmpty() }
                    ?: currentSegmentPartial.trim()
                if (seg.isNotEmpty()) {
                    completedSegments.add(seg)
                    currentSegmentPartial = ""
                    val fullText = buildFullTranscript("")
                    lastPartialRecognition = fullText
                    speechChannel?.invokeMethod(
                        "onResult",
                        mapOf("text" to fullText, "isFinal" to false)
                    )
                }
            }

            override fun onEndOfSegmentedSession() {
                if (sessionId != activeSessionId) return
                if (hasDeliveredFinalResult) return
                hasDeliveredFinalResult = true
                isNativeListening = false
                val fullText = buildFullTranscript()
                if (fullText.isNotEmpty()) {
                    lastPartialRecognition = fullText
                    speechChannel?.invokeMethod(
                        "onResult",
                        mapOf("text" to fullText, "isFinal" to true)
                    )
                }
                speechChannel?.invokeMethod("onStatus", "done")
            }

            override fun onResults(results: Bundle?) {
                if (sessionId != activeSessionId) return
                cancelEndOfSpeechWatchdog()
                if (hasDeliveredFinalResult) return
                hasDeliveredFinalResult = true
                isNativeListening = false

                val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                val seg = matches?.firstOrNull()?.trim().orEmpty()
                if (seg.isNotEmpty()) {
                    currentSegmentPartial = seg
                }
                val best = buildFullTranscript().ifEmpty { lastPartialRecognition }
                if (best.isNotEmpty()) {
                    speechChannel?.invokeMethod(
                        "onResult",
                        mapOf("text" to best, "isFinal" to true)
                    )
                }
                speechChannel?.invokeMethod("onStatus", "done")
            }

            override fun onError(error: Int) {
                if (sessionId != activeSessionId) return
                cancelEndOfSpeechWatchdog()
                if (hasDeliveredFinalResult) return

                val isRecoverableBusy = error == SpeechRecognizer.ERROR_RECOGNIZER_BUSY ||
                    error == SpeechRecognizer.ERROR_CLIENT ||
                    error == SpeechRecognizer.ERROR_AUDIO ||
                    error == SpeechRecognizer.ERROR_SERVER_DISCONNECTED
                val elapsed = System.currentTimeMillis() - sessionStartTimeMs
                if (isRecoverableBusy && currentRetryCount < 2 && elapsed < 3000L) {
                    currentRetryCount++
                    destroySpeechRecognizer()
                    val retryRunnable = Runnable {
                        pendingRetryRunnable = null
                        if (sessionId != activeSessionId) return@Runnable
                        startRecognizerSession(sessionId, currentLocaleBcp47)
                    }
                    pendingRetryRunnable = retryRunnable
                    mainHandler.postDelayed(retryRunnable, 300L)
                    return
                }

                isNativeListening = false

                val fullText = buildFullTranscript().ifEmpty { lastPartialRecognition }
                if (fullText.isNotEmpty()) {
                    hasDeliveredFinalResult = true
                    speechChannel?.invokeMethod(
                        "onResult",
                        mapOf("text" to fullText, "isFinal" to true)
                    )
                    speechChannel?.invokeMethod("onStatus", "done")
                    return
                }

                if (error == SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ||
                    error == SpeechRecognizer.ERROR_NETWORK ||
                    error == SpeechRecognizer.ERROR_NETWORK_TIMEOUT
                ) {
                    val errorMsg = when (error) {
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "error_permission"
                        else -> "error_network"
                    }
                    speechChannel?.invokeMethod(
                        "onError",
                        mapOf("errorMsg" to errorMsg, "permanent" to true)
                    )
                }
                speechChannel?.invokeMethod("onStatus", "notListening")
            }

            override fun onEvent(eventType: Int, params: Bundle?) {}
        })
    }

    private fun startRecognizerSession(sessionId: Long, bcp47: String) {
        if (sessionId != activeSessionId) return
        val recognizer = speechRecognizer ?: createGoogleSpeechRecognizer().also {
            speechRecognizer = it
        }
        if (recognizer == null) {
            isNativeListening = false
            speechChannel?.invokeMethod("onStatus", "notListening")
            return
        }
        attachRecognitionListener(recognizer, sessionId)
        val recognizeIntent = buildRecognizeIntent(bcp47)
        try {
            sessionStartTimeMs = System.currentTimeMillis()
            isNativeListening = true
            recognizer.startListening(recognizeIntent)
            speechChannel?.invokeMethod("onStatus", "listening")
        } catch (_: Exception) {
            destroySpeechRecognizer()
            val retryRecognizer = createGoogleSpeechRecognizer()
            if (retryRecognizer != null) {
                speechRecognizer = retryRecognizer
                attachRecognitionListener(retryRecognizer, sessionId)
                try {
                    sessionStartTimeMs = System.currentTimeMillis()
                    isNativeListening = true
                    retryRecognizer.startListening(recognizeIntent)
                    speechChannel?.invokeMethod("onStatus", "listening")
                    return
                } catch (_: Exception) {
                }
            }
            isNativeListening = false
            speechChannel?.invokeMethod("onStatus", "notListening")
        }
    }

    private fun handleStartListening(localeId: String?, result: MethodChannel.Result) {
        if (!hasRecordAudioPermission()) {
            result.success(false)
            return
        }
        val bcp47 = normalizeBcp47Locale(localeId)
        mainHandler.post {
            cancelScheduledRunnables()
            val wasListening = isNativeListening
            activeSessionId++
            val sessionId = activeSessionId
            currentLocaleBcp47 = bcp47
            currentRetryCount = 0
            completedSegments.clear()
            currentSegmentPartial = ""
            lastPartialRecognition = ""
            hasDeliveredFinalResult = false
            lastRmsDb = -2f
            lastBufferFrequencyHz = 0.0
            smoothedFrequencyHz = 0.0

            if (wasListening) {
                try {
                    speechRecognizer?.setRecognitionListener(null)
                    speechRecognizer?.cancel()
                } catch (_: Exception) {
                }
                isNativeListening = true
                speechChannel?.invokeMethod("onStatus", "listening")
                val startRunnable = Runnable {
                    pendingStartRunnable = null
                    startRecognizerSession(sessionId, bcp47)
                }
                pendingStartRunnable = startRunnable
                mainHandler.postDelayed(startRunnable, 220L)
            } else {
                startRecognizerSession(sessionId, bcp47)
            }
            result.success(true)
        }
    }

    private fun handleStopListening(result: MethodChannel.Result) {
        mainHandler.post {
            cancelScheduledRunnables()
            activeSessionId++
            isNativeListening = false
            val fullText = buildFullTranscript().ifEmpty { lastPartialRecognition }
            if (!hasDeliveredFinalResult && fullText.isNotEmpty()) {
                hasDeliveredFinalResult = true
                speechChannel?.invokeMethod(
                    "onResult",
                    mapOf("text" to fullText, "isFinal" to true)
                )
            }
            try {
                speechRecognizer?.setRecognitionListener(null)
                speechRecognizer?.stopListening()
            } catch (_: Exception) {
            }
            speechChannel?.invokeMethod("onStatus", "done")
            result.success(true)
        }
    }

    private fun handleCancelListening(result: MethodChannel.Result) {
        mainHandler.post {
            cancelScheduledRunnables()
            activeSessionId++
            isNativeListening = false
            hasDeliveredFinalResult = true
            completedSegments.clear()
            currentSegmentPartial = ""
            lastPartialRecognition = ""
            try {
                speechRecognizer?.setRecognitionListener(null)
                speechRecognizer?.cancel()
            } catch (_: Exception) {
            }
            speechChannel?.invokeMethod("onStatus", "notListening")
            result.success(true)
        }
    }

    /**
     * Plays ONE single, crisp tone (never two tones one after another) with a
     * 350ms debounce guard so duplicate start/stop sounds can never overlap.
     */
    private fun playSingleEarcon(type: String) {
        val now = System.currentTimeMillis()
        if (now - lastEarconTimestampMs < 350L) return
        lastEarconTimestampMs = now

        if (earconExecutor.isShutdown) return
        earconExecutor.execute {
            try {
                val sampleRate = 44100
                val (freq, durMs, amp) = when (type) {
                    "start" -> Triple(740.0, 72, 0.26) // Single crisp start tone (F#5)
                    "stop" -> Triple(523.25, 72, 0.22) // Single clean stop tone (C5)
                    "done" -> Triple(783.99, 75, 0.24) // Single completion tone (G5)
                    else -> Triple(392.0, 68, 0.18)    // Single soft cancel tone (G4)
                }

                val totalSamples = (sampleRate * durMs) / 1000
                val pcm = ShortArray(totalSamples)
                val attackSamples = (sampleRate * 0.008).toInt().coerceAtLeast(1)

                for (i in 0 until totalSamples) {
                    val t = i.toDouble() / sampleRate
                    val wave = sin(2.0 * PI * freq * t) * 0.88 +
                        sin(4.0 * PI * freq * t) * 0.12
                    val attack = if (i < attackSamples) {
                        i.toDouble() / attackSamples
                    } else {
                        1.0
                    }
                    val decay = exp(-3.4 * (i.toDouble() / totalSamples))
                    val env = attack * decay * amp
                    val sample = (wave * env * Short.MAX_VALUE).toInt()
                        .coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
                    pcm[i] = sample.toShort()
                }

                val audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                val audioFormat = AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
                val track = AudioTrack.Builder()
                    .setAudioAttributes(audioAttributes)
                    .setAudioFormat(audioFormat)
                    .setBufferSizeInBytes(pcm.size * 2)
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .build()
                track.write(pcm, 0, pcm.size)
                track.play()
                val sleepMs = (totalSamples * 1000L) / sampleRate + 40L
                Thread.sleep(sleepMs)
                track.stop()
                track.release()
            } catch (_: Exception) {
            }
        }
    }

    override fun onDestroy() {
        cancelScheduledRunnables()
        destroySpeechRecognizer()
        speechChannel?.setMethodCallHandler(null)
        speechChannel = null
        earconExecutor.shutdownNow()
        super.onDestroy()
    }
}
