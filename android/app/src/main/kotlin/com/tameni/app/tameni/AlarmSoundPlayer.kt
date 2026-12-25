package com.tameni.app.tameni

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import kotlin.math.ceil

/**
 * Native Android alarm ringtone & continuous vibration engine using USAGE_ALARM.
 * Works reliably even when media/ringer volume is muted, with multi-tier fallbacks.
 */
object AlarmSoundPlayer {
    private val lock = Any()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var mediaPlayer: MediaPlayer? = null
    private var toneGenerator: ToneGenerator? = null
    private var autoStopRunnable: Runnable? = null

    fun playAlarm(context: Context, urgent: Boolean, maxDurationMs: Long = 0L) {
        synchronized(lock) {
            stopAlarmLocked(context)
            ensureAudibleAlarmVolume(context, urgent)

            val playedWithMediaPlayer = startMediaPlayerRingtone(context, urgent)
            if (!playedWithMediaPlayer) {
                startToneFallback(urgent)
            }

            startVibration(context, urgent)

            if (maxDurationMs > 0L) {
                val stopTask = Runnable { stopAlarm(context) }
                autoStopRunnable = stopTask
                mainHandler.postDelayed(stopTask, maxDurationMs)
            }
        }
    }

    fun stopAlarm(context: Context) {
        synchronized(lock) {
            stopAlarmLocked(context)
        }
    }

    fun playConfirmationChime(context: Context) {
        synchronized(lock) {
            stopAlarmLocked(context)
            try {
                val generator = ToneGenerator(AudioManager.STREAM_ALARM, 75)
                toneGenerator = generator
                generator.startTone(ToneGenerator.TONE_PROP_ACK, 240)
                val cleanup = Runnable {
                    synchronized(lock) {
                        if (toneGenerator === generator) {
                            try {
                                generator.release()
                            } catch (_: Throwable) {
                            }
                            toneGenerator = null
                        }
                    }
                }
                autoStopRunnable = cleanup
                mainHandler.postDelayed(cleanup, 350L)
            } catch (_: Throwable) {
            }
        }
    }

    private fun stopAlarmLocked(context: Context) {
        autoStopRunnable?.let { mainHandler.removeCallbacks(it) }
        autoStopRunnable = null

        try {
            mediaPlayer?.let { player ->
                if (player.isPlaying) {
                    player.stop()
                }
                player.reset()
                player.release()
            }
        } catch (_: Throwable) {
        } finally {
            mediaPlayer = null
        }

        try {
            toneGenerator?.let { gen ->
                gen.stopTone()
                gen.release()
            }
        } catch (_: Throwable) {
        } finally {
            toneGenerator = null
        }

        stopVibration(context)
    }

    private fun ensureAudibleAlarmVolume(context: Context, urgent: Boolean) {
        try {
            val audioManager =
                context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            val maxVol = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            if (maxVol <= 0) return
            val currentVol = audioManager.getStreamVolume(AudioManager.STREAM_ALARM)
            val minFraction = if (urgent) 0.85 else 0.65
            val minTarget = ceil(maxVol * minFraction).toInt().coerceIn(1, maxVol)
            if (currentVol < minTarget) {
                audioManager.setStreamVolume(AudioManager.STREAM_ALARM, minTarget, 0)
            }
        } catch (_: Throwable) {
            // Device policy or DND may block volume changes; proceed with current stream level.
        }
    }

    private fun startMediaPlayerRingtone(context: Context, urgent: Boolean): Boolean {
        val candidateUris = if (urgent) {
            listOfNotNull(
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM),
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE),
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            )
        } else {
            // Prefer phone incoming call ringtone for fake-call Stage 1/2 wake experience
            listOfNotNull(
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE),
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM),
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            )
        }

        for (uri in candidateUris) {
            if (tryStartUri(context, uri, urgent)) {
                return true
            }
        }
        return false
    }

    private fun tryStartUri(context: Context, uri: Uri, urgent: Boolean): Boolean {
        var player: MediaPlayer? = null
        return try {
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(context.applicationContext, uri)
                isLooping = true
                val gain = if (urgent) 1.0f else 0.78f
                setVolume(gain, gain)
                prepare()
                start()
            }
            mediaPlayer = player
            true
        } catch (_: Throwable) {
            try {
                player?.release()
            } catch (_: Throwable) {
            }
            false
        }
    }

    private fun startToneFallback(urgent: Boolean) {
        try {
            val generator = ToneGenerator(
                AudioManager.STREAM_ALARM,
                if (urgent) 100 else 80
            )
            toneGenerator = generator
            val toneType = if (urgent) {
                ToneGenerator.TONE_CDMA_EMERGENCY_RINGBACK
            } else {
                ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD
            }
            generator.startTone(toneType, 2500)
        } catch (_: Throwable) {
        }
    }

    private fun resolveVibrator(context: Context): Vibrator? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager =
                    context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                manager?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun startVibration(context: Context, urgent: Boolean) {
        try {
            val vibrator = resolveVibrator(context) ?: return
            if (!vibrator.hasVibrator()) return
            val pattern = if (urgent) {
                longArrayOf(0, 700, 300, 700, 300, 700, 500)
            } else {
                longArrayOf(0, 450, 650, 450, 1100)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = VibrationEffect.createWaveform(pattern, 0)
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                @Suppress("DEPRECATION")
                vibrator.vibrate(effect, attrs)
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(pattern, 0)
            }
        } catch (_: Throwable) {
        }
    }

    private fun stopVibration(context: Context) {
        try {
            resolveVibrator(context)?.cancel()
        } catch (_: Throwable) {
        }
    }
}
