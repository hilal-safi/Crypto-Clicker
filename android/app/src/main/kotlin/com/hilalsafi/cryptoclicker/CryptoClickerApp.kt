package com.hilalsafi.cryptoclicker

import android.app.Application
import android.provider.Settings
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.ProcessLifecycleOwner
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import com.hilalsafi.cryptoclicker.core.GameController
import com.hilalsafi.cryptoclicker.core.NativeEngine
import com.hilalsafi.cryptoclicker.services.Backups
import com.hilalsafi.cryptoclicker.services.BalanceWidget
import com.hilalsafi.cryptoclicker.services.Reminders
import com.hilalsafi.cryptoclicker.services.StepCounter
import com.hilalsafi.cryptoclicker.ui.AppPrefs
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import java.io.File
import java.util.TimeZone

/**
 * Owns the one game for the whole process, so it outlives screen rotations. The game's clock runs
 * while the app is on screen, like the iOS app's scene phases: foreground pays the time away,
 * background stops the clock and saves.
 */
class CryptoClickerApp : Application() {
    private companion object {
        /** How often steps are read while the app is open. */
        const val STEP_SYNC_MILLIS = 5 * 60_000L
        /** How often the backup folder gets a fresh copy while the app is open (iOS: every ten minutes or so). */
        const val FOLDER_BACKUP_MILLIS = 10 * 60_000L
    }

    lateinit var game: GameController
        private set
    lateinit var prefs: AppPrefs
        private set
    lateinit var backups: Backups
        private set

    override fun onCreate() {
        super.onCreate()
        prefs = AppPrefs(this)
        // The save is game.json in the app's private files, the same format as on iPhone.
        game = GameController(
            NativeEngine(), File(filesDir, "CryptoClicker"),
            timeZone = { TimeZone.getDefault().id },
            canTrackSteps = { StepCounter.isAvailable(this) },
            exactNumbers = { prefs.exactNumbers.value },
            device = { Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) },
        )
        game.start()
        backups = Backups(this, game, prefs)
        Reminders.createChannel(this)
        // The game writes amounts in the form the Numbers setting picks: ask again when it changes.
        prefs.onChange { key -> if (key == prefs.exactNumbers.key) game.refresh() }

        val process = ProcessLifecycleOwner.get()
        process.lifecycle.addObserver(LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_START -> {
                    game.enterForeground()
                    // Reminders only arrive while the game is closed.
                    Reminders.clear(this)
                }
                Lifecycle.Event.ON_STOP -> {
                    game.enterBackground()
                    process.lifecycleScope.launch {
                        // The widget and the reminders follow the balance the game left; the
                        // backup folder gets a copy after the game's own backup.
                        game.widget(prefs.coinFinish.value)?.let { BalanceWidget.share(this@CryptoClickerApp, it) }
                        Reminders.replace(this@CryptoClickerApp, game.reminders(prefs.notifyMiners.value, prefs.notifyDaily.value))
                        backups.syncFolder()
                    }
                }
                else -> Unit
            }
        })
        process.lifecycleScope.launch {
            process.repeatOnLifecycle(Lifecycle.State.STARTED) {
                while (true) {
                    delay(FOLDER_BACKUP_MILLIS)
                    backups.syncFolder()
                }
            }
        }
        process.lifecycleScope.launch {
            process.repeatOnLifecycle(Lifecycle.State.STARTED) {
                while (true) {
                    delay(GameController.TICK_MILLIS)
                    game.tick()
                }
            }
        }
        // Steps (iOS: StepTracker): read from Health Connect on coming back, then every few minutes
        // while the app is open. Each step is paid once, however often a day is sent again.
        process.lifecycleScope.launch {
            process.repeatOnLifecycle(Lifecycle.State.STARTED) {
                // Once the game has opened.
                game.game.first { it != null }
                while (true) {
                    val view = game.game.value
                    if (view?.stepsConnected == true) StepCounter.sync(this@CryptoClickerApp, game, view.stepWindowDays)
                    delay(STEP_SYNC_MILLIS)
                }
            }
        }
    }
}
