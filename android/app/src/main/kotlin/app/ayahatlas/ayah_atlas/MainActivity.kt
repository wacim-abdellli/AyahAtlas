package app.ayahatlas.ayah_atlas

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val mediaChannelName = "app.ayahatlas.ayah_atlas/media_session"
    private var mediaChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Keep screen awake while the learner is actively inside Mathani.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, mediaChannelName)
        mediaChannel = channel

        MathaniMediaService.actionListener = { actionId ->
            runOnUiThread {
                channel.invokeMethod("onMediaAction", actionId)
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val intent = Intent(this, MathaniMediaService::class.java).apply {
                        action = MathaniMediaService.ACTION_UPDATE
                        putExtra(MathaniMediaService.EXTRA_TITLE, call.argument<String>("title") ?: "مَثاني")
                        putExtra(MathaniMediaService.EXTRA_SUBTITLE, call.argument<String>("subtitle") ?: "")
                        putExtra(MathaniMediaService.EXTRA_RIWAYA, call.argument<String>("riwaya") ?: "")
                        putExtra(MathaniMediaService.EXTRA_PAUSED, call.argument<Boolean>("isPaused") ?: false)
                        putExtra(
                            MathaniMediaService.EXTRA_POSITION_MS,
                            (call.argument<Number>("positionMs")?.toLong()) ?: 0L
                        )
                        putExtra(
                            MathaniMediaService.EXTRA_DURATION_MS,
                            (call.argument<Number>("durationMs")?.toLong()) ?: 0L
                        )
                    }
                    try {
                        val isPaused = call.argument<Boolean>("isPaused") ?: false
                        if (!isPaused && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                    } catch (_: Exception) {
                        runCatching { startService(intent) }
                    }
                    result.success(null)
                }
                "stop" -> {
                    val intent = Intent(this, MathaniMediaService::class.java).apply {
                        action = MathaniMediaService.ACTION_STOP_SERVICE
                    }
                    runCatching { startService(intent) }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        MathaniMediaService.actionListener = null
        mediaChannel = null
        super.onDestroy()
    }
}
