package com.tameni.app.tameni

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var safetyChannel: MethodChannel? = null
    private var pendingAction: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingAction = extractAllowedAction(intent)

        safetyChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumeInitialAction" -> {
                        val action = pendingAction
                        pendingAction = null
                        result.success(action)
                    }
                    "playGentleAlarm" -> {
                        val maxDurationMs =
                            (call.argument<Number>("maxDurationMs")?.toLong()) ?: 0L
                        AlarmSoundPlayer.playAlarm(
                            context = this,
                            urgent = false,
                            maxDurationMs = maxDurationMs
                        )
                        result.success(true)
                    }
                    "playUrgentAlarm" -> {
                        val maxDurationMs =
                            (call.argument<Number>("maxDurationMs")?.toLong()) ?: 0L
                        AlarmSoundPlayer.playAlarm(
                            context = this,
                            urgent = true,
                            maxDurationMs = maxDurationMs
                        )
                        result.success(true)
                    }
                    "stopAlarm" -> {
                        AlarmSoundPlayer.stopAlarm(this)
                        result.success(true)
                    }
                    "playConfirmationChime" -> {
                        AlarmSoundPlayer.playConfirmationChime(this)
                        result.success(true)
                    }
                    "setSosLockNotificationEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val serviceIntent = Intent(this, SosLockNotificationService::class.java)
                        try {
                            if (enabled) {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                    startForegroundService(serviceIntent)
                                } else {
                                    startService(serviceIntent)
                                }
                            } else {
                                stopService(serviceIntent)
                            }
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = extractAllowedAction(intent) ?: return
        pendingAction = action
        safetyChannel?.invokeMethod("onNativeAction", action)
    }

    override fun onDestroy() {
        if (isFinishing) {
            AlarmSoundPlayer.stopAlarm(this)
        }
        super.onDestroy()
    }

    private fun extractAllowedAction(intent: Intent?): String? {
        val raw = intent?.getStringExtra(EXTRA_TAMENI_ACTION)
        return if (raw == ACTION_QUICK_CHECKIN || raw == ACTION_QUICK_SOS) raw else null
    }

    companion object {
        const val CHANNEL_NAME = "tameni/native_safety"
        const val EXTRA_TAMENI_ACTION = "tameni_action"
        const val ACTION_QUICK_CHECKIN = "quick_checkin"
        const val ACTION_QUICK_SOS = "quick_sos"
    }
}
