package app.ayahatlas.ayah_atlas

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import android.os.IBinder
import android.support.v4.media.MediaMetadataCompat
import android.support.v4.media.session.MediaSessionCompat
import android.support.v4.media.session.PlaybackStateCompat
import androidx.core.app.NotificationCompat
import androidx.media.app.NotificationCompat.MediaStyle

/**
 * Real native Android `MediaSessionCompat` + `mediaPlayback` foreground service.
 * Ensures Mathani appears natively inside the Android/Infinix Control Center
 * (replacing "Not Playing"), Lock Screen, Notification Shade, and Bluetooth/headset
 * transport controls with working Prev / Play-Pause / Next / Close actions.
 */
class MathaniMediaService : Service() {

    companion object {
        const val CHANNEL_ID = "mathani_media_session"
        const val NOTIFICATION_ID = 801

        const val ACTION_UPDATE = "app.ayahatlas.ayah_atlas.MEDIA_UPDATE"
        const val ACTION_STOP_SERVICE = "app.ayahatlas.ayah_atlas.MEDIA_STOP_SERVICE"
        const val ACTION_PREV = "app.ayahatlas.ayah_atlas.MEDIA_PREV"
        const val ACTION_TOGGLE = "app.ayahatlas.ayah_atlas.MEDIA_TOGGLE"
        const val ACTION_NEXT = "app.ayahatlas.ayah_atlas.MEDIA_NEXT"
        const val ACTION_CLOSE = "app.ayahatlas.ayah_atlas.MEDIA_CLOSE"

        const val EXTRA_TITLE = "title"
        const val EXTRA_SUBTITLE = "subtitle"
        const val EXTRA_RIWAYA = "riwaya"
        const val EXTRA_PAUSED = "isPaused"
        const val EXTRA_POSITION_MS = "positionMs"
        const val EXTRA_DURATION_MS = "durationMs"

        @Volatile
        var actionListener: ((String) -> Unit)? = null
    }

    private lateinit var mediaSession: MediaSessionCompat
    private var artwork: Bitmap? = null
    private var lastTitle: String = "مَثاني"
    private var lastSubtitle: String = ""
    private var lastRiwaya: String = ""
    private var lastPaused: Boolean = false
    private var lastPositionMs: Long = 0L
    private var lastDurationMs: Long = 0L

    override fun onCreate() {
        super.onCreate()
        createChannel()
        artwork = runCatching {
            BitmapFactory.decodeResource(resources, R.mipmap.ic_launcher)
        }.getOrNull()

        mediaSession = MediaSessionCompat(this, "MathaniMediaSession").apply {
            setCallback(object : MediaSessionCompat.Callback() {
                override fun onPlay() {
                    dispatchAction("media_toggle")
                }

                override fun onPause() {
                    dispatchAction("media_toggle")
                }

                override fun onSkipToPrevious() {
                    dispatchAction("media_prev")
                }

                override fun onSkipToNext() {
                    dispatchAction("media_next")
                }

                override fun onStop() {
                    dispatchAction("media_stop")
                    stopPlaybackService()
                }
            })
            isActive = true
        }
    }

    private fun dispatchAction(actionId: String) {
        actionListener?.invoke(actionId)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PREV -> dispatchAction("media_prev")
            ACTION_TOGGLE -> dispatchAction("media_toggle")
            ACTION_NEXT -> dispatchAction("media_next")
            ACTION_CLOSE -> {
                dispatchAction("media_stop")
                stopPlaybackService()
            }
            ACTION_STOP_SERVICE -> stopPlaybackService()
            ACTION_UPDATE -> {
                lastTitle = intent.getStringExtra(EXTRA_TITLE) ?: lastTitle
                lastSubtitle = intent.getStringExtra(EXTRA_SUBTITLE) ?: lastSubtitle
                lastRiwaya = intent.getStringExtra(EXTRA_RIWAYA) ?: lastRiwaya
                lastPaused = intent.getBooleanExtra(EXTRA_PAUSED, lastPaused)
                lastPositionMs = intent.getLongExtra(EXTRA_POSITION_MS, lastPositionMs)
                lastDurationMs = intent.getLongExtra(EXTRA_DURATION_MS, lastDurationMs)
                updateSessionAndNotification()
            }
        }
        return START_NOT_STICKY
    }

    private fun updateSessionAndNotification() {
        val state = if (lastPaused) {
            PlaybackStateCompat.STATE_PAUSED
        } else {
            PlaybackStateCompat.STATE_PLAYING
        }

        val actions = PlaybackStateCompat.ACTION_PLAY or
            PlaybackStateCompat.ACTION_PAUSE or
            PlaybackStateCompat.ACTION_PLAY_PAUSE or
            PlaybackStateCompat.ACTION_SKIP_TO_PREVIOUS or
            PlaybackStateCompat.ACTION_SKIP_TO_NEXT or
            PlaybackStateCompat.ACTION_STOP

        mediaSession.setPlaybackState(
            PlaybackStateCompat.Builder()
                .setActions(actions)
                .setState(state, lastPositionMs.coerceAtLeast(0L), if (lastPaused) 0f else 1f)
                .build()
        )

        val metaBuilder = MediaMetadataCompat.Builder()
            .putString(MediaMetadataCompat.METADATA_KEY_TITLE, lastTitle)
            .putString(MediaMetadataCompat.METADATA_KEY_ARTIST, lastSubtitle)
            .putString(MediaMetadataCompat.METADATA_KEY_ALBUM, lastRiwaya.ifEmpty { "مَثاني" })
        if (lastDurationMs > 0L) {
            metaBuilder.putLong(MediaMetadataCompat.METADATA_KEY_DURATION, lastDurationMs)
        }
        artwork?.let {
            metaBuilder.putBitmap(MediaMetadataCompat.METADATA_KEY_ALBUM_ART, it)
            metaBuilder.putBitmap(MediaMetadataCompat.METADATA_KEY_DISPLAY_ICON, it)
        }
        mediaSession.setMetadata(metaBuilder.build())
        mediaSession.isActive = true

        val notification = buildNotification()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            if (lastPaused) {
                // Keep card visible and dismissible when paused while allowing instant resume.
                val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
                nm.notify(NOTIFICATION_ID, notification)
                stopForeground(STOP_FOREGROUND_DETACH)
            }
        } catch (_: Exception) {
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(NOTIFICATION_ID, notification)
        }
    }

    private fun buildNotification(): Notification {
        val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPending = PendingIntent.getActivity(
            this,
            0,
            openAppIntent ?: Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        fun serviceActionIntent(action: String, reqCode: Int): PendingIntent {
            val i = Intent(this, MathaniMediaService::class.java).apply {
                this.action = action
            }
            return PendingIntent.getService(
                this,
                reqCode,
                i,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        val toggleIcon = if (lastPaused) {
            android.R.drawable.ic_media_play
        } else {
            android.R.drawable.ic_media_pause
        }
        val toggleLabel = if (lastPaused) "استئناف" else "إيقاف مؤقت"

        val mediaStyle = MediaStyle()
            .setMediaSession(mediaSession.sessionToken)
            .setShowActionsInCompactView(0, 1, 2)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(artwork)
            .setContentTitle(lastTitle)
            .setContentText(lastSubtitle)
            .setSubText(lastRiwaya.ifEmpty { "مَثاني" })
            .setContentIntent(contentPending)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_TRANSPORT)
            .setOngoing(!lastPaused)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(false)
            .setDeleteIntent(serviceActionIntent(ACTION_CLOSE, 14))
            .addAction(
                NotificationCompat.Action(
                    android.R.drawable.ic_media_previous,
                    "السابقة",
                    serviceActionIntent(ACTION_PREV, 10)
                )
            )
            .addAction(
                NotificationCompat.Action(
                    toggleIcon,
                    toggleLabel,
                    serviceActionIntent(ACTION_TOGGLE, 11)
                )
            )
            .addAction(
                NotificationCompat.Action(
                    android.R.drawable.ic_media_next,
                    "التالية",
                    serviceActionIntent(ACTION_NEXT, 12)
                )
            )
            .addAction(
                NotificationCompat.Action(
                    android.R.drawable.ic_menu_close_clear_cancel,
                    "إغلاق",
                    serviceActionIntent(ACTION_CLOSE, 13)
                )
            )
            .setStyle(mediaStyle)
            .build()
    }

    private fun stopPlaybackService() {
        runCatching {
            mediaSession.setPlaybackState(
                PlaybackStateCompat.Builder()
                    .setState(PlaybackStateCompat.STATE_STOPPED, 0L, 0f)
                    .build()
            )
            mediaSession.isActive = false
        }
        val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(NOTIFICATION_ID)
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID,
                "مشغّل التلاوة",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "التحكم في التلاوة من شريط الإشعارات ومركز التحكم وشاشة القفل"
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(ch)
        }
    }

    override fun onDestroy() {
        runCatching {
            mediaSession.isActive = false
            mediaSession.release()
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
