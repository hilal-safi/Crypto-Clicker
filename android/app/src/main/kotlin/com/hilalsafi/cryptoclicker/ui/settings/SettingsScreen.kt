package com.hilalsafi.cryptoclicker.ui.settings

import android.Manifest
import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.BuildConfig
import com.hilalsafi.cryptoclicker.core.Difficulty
import com.hilalsafi.cryptoclicker.core.StepSettings
import com.hilalsafi.cryptoclicker.services.BalanceWidget
import com.hilalsafi.cryptoclicker.services.Reminders
import com.hilalsafi.cryptoclicker.services.StepCounter
import com.hilalsafi.cryptoclicker.services.rememberStepConnector
import com.hilalsafi.cryptoclicker.ui.Appearance
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.NavHost
import com.hilalsafi.cryptoclicker.ui.PageScaffold
import com.hilalsafi.cryptoclicker.ui.Requests
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.design.CoinArt
import com.hilalsafi.cryptoclicker.ui.design.LineRow
import com.hilalsafi.cryptoclicker.ui.design.NumberFormatPicker
import com.hilalsafi.cryptoclicker.ui.design.SettingsNote
import com.hilalsafi.cryptoclicker.ui.design.Symbol
import com.hilalsafi.cryptoclicker.ui.design.TabTitle
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.ValueRow
import com.hilalsafi.cryptoclicker.ui.design.relativeDate
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.rememberNavigator
import com.hilalsafi.cryptoclicker.ui.shop.RunHistoryList
import com.hilalsafi.cryptoclicker.ui.theme.AppBackground
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import kotlinx.coroutines.launch

/**
 * Settings (iOS: SettingsView): How to Play and Statistics, then the coin's looks, feedback,
 * notifications, the widget, difficulty, Health Connect, About and Progress. Its pages are pushed
 * on the tab's own stack, and the back gesture returns from them.
 */
@Composable
fun SettingsScreen(contentPadding: PaddingValues, requests: Requests) {
    val navigator = rememberNavigator()
    // The Mine tab's first tip asks for How to Play.
    LaunchedEffect(requests.howToPlay) {
        if (!requests.howToPlay) return@LaunchedEffect
        requests.howToPlay = false
        navigator.reset("howToPlay")
    }
    NavHost(navigator, root = { SettingsRoot(contentPadding, open = navigator::push) }) { route ->
        val back: () -> Unit = navigator::pop
        when (route) {
            "howToPlay" -> HowToPlayPage(contentPadding, back)
            "stats" -> StatsPage(contentPadding, back, open = navigator::push)
            "journey" -> JourneyPage(contentPadding, back)
            "runHistory" -> SettingsPage("Run History", contentPadding, back) { RunHistoryList() }
            "coinFinish" -> CoinLookPage(CoinLookKind.Finish, contentPadding, back)
            "coinRim" -> CoinLookPage(CoinLookKind.Rim, contentPadding, back)
            "tapEffect" -> CoinLookPage(CoinLookKind.TapEffect, contentPadding, back)
            "backup" -> SettingsPage("Backup and Save Files", contentPadding, back) { BackupPage() }
            "testingTools" -> TestingToolsPage(contentPadding, back)
        }
    }
}

/** A page pushed in Settings: its title bar with back over the Settings background, then its list. */
@Composable
internal fun SettingsPage(
    title: String,
    contentPadding: PaddingValues,
    onBack: () -> Unit,
    actions: @Composable androidx.compose.foundation.layout.RowScope.() -> Unit = {},
    content: @Composable androidx.compose.foundation.layout.ColumnScope.() -> Unit,
) {
    PageScaffold(title, onBack, contentPadding, actions = actions, background = { AppBackground(Palette.settings) }) { padding ->
        SettingsList(padding, content)
    }
}

@Composable
private fun SettingsRoot(contentPadding: PaddingValues, open: (String) -> Unit) {
    WantViews("settings", "coinLooks")
    val game = LocalGame.current
    val view by game.game.collectAsState()
    val settings = view?.settings
    Box(Modifier.fillMaxSize()) {
        AppBackground(Palette.settings)
        Box(Modifier.fillMaxSize().verticalScroll(rememberScrollState()), contentAlignment = Alignment.TopCenter) {
            Column(
                Modifier
                    .widthIn(max = 700.dp)
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp)
                    .padding(bottom = contentPadding.calculateBottomPadding() + 28.dp),
            ) {
                TabTitle("Settings", Modifier.statusBarsPadding())
                SettingsCard(Modifier.padding(top = 14.dp)) {
                    SettingsLink("How to Play", "Rules for every part of the game", "questionmark.circle.fill", gameColors.accent) { open("howToPlay") }
                    SettingsLink("Statistics", "Income chart, records and your journey", "chart.bar.xaxis", Palette.blue) { open("stats") }
                }
                AppearanceSection(open)
                FeedbackSection()
                NotificationsSection()
                WidgetSection()
                if (settings != null) {
                    DifficultySection(settings.difficulties, settings.difficultyNote)
                    HealthSection(settings.steps)
                }
                AboutSection(view?.debugTools == true, open)
                ProgressSection(open)
            }
        }
    }
}

// MARK: - Appearance and feedback

@Composable
private fun AppearanceSection(open: (String) -> Unit) {
    val prefs = LocalPrefs.current
    val view by LocalGame.current.game.collectAsState()
    val looks = view?.coinLooks
    val appearance by prefs.appearance.state()
    val finish by prefs.coinFinish.state()
    val rim by prefs.coinRim.state()
    val tapEffect by prefs.coinTapEffect.state()
    // A look that's locked again (after a reset) shows as the one it falls back to.
    val shownFinish = looks?.finishes?.firstOrNull { it.id == finish && it.isUnlocked } ?: looks?.finishes?.firstOrNull { it.id == "gold" }
    val shownRim = looks?.rims?.firstOrNull { it.id == rim && it.isUnlocked } ?: looks?.rims?.firstOrNull()
    val shownEffect = looks?.tapEffects?.firstOrNull { it.id == tapEffect && it.isUnlocked } ?: looks?.tapEffects?.firstOrNull()
    SettingsHeader("Appearance")
    SettingsCard {
        SettingsMenu("Theme", Appearance.entries, appearance, { it.title }, prefs.appearance::set)
        NumberFormatPicker()
        SettingsValueLink("Coin Finish", shownFinish?.name, onClick = { open("coinFinish") }) {
            CoinArt(shownFinish?.id ?: "gold", Modifier.size(24.dp), still = true)
        }
        SettingsValueLink("Coin Rim", shownRim?.name, onClick = { open("coinRim") })
        SettingsValueLink("Tap Effect", shownEffect?.name, onClick = { open("tapEffect") })
    }
}

private val tapStrengths = listOf("light" to "Light", "medium" to "Medium", "strong" to "Strong")

@Composable
private fun FeedbackSection() {
    val prefs = LocalPrefs.current
    val haptics by prefs.haptics.state()
    val strength by prefs.tapHapticStrength.state()
    val sounds by prefs.sounds.state()
    SettingsHeader("Feedback")
    SettingsCard {
        SettingsToggle("Haptics", haptics, prefs.haptics::set)
        if (haptics) {
            SettingsMenu("Coin Tap Strength", tapStrengths.map { it.first }, strength, { key -> tapStrengths.firstOrNull { it.first == key }?.second ?: "Strong" },
                prefs.tapHapticStrength::set)
        }
        SettingsToggle("Tap Sound", sounds, prefs.sounds::set)
    }
}

// MARK: - Notifications and the widget

@Composable
private fun NotificationsSection() {
    val prefs = LocalPrefs.current
    val context = LocalContext.current
    val notifyMiners by prefs.notifyMiners.state()
    val notifyDaily by prefs.notifyDaily.state()
    var deniedFor by remember { mutableStateOf<String?>(null) }
    var showsDenied by remember { mutableStateOf(false) }
    // Android 13 and later ask before an app may post notifications; before that they're allowed
    // unless the player turned them off in the system's settings.
    val asker = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (!granted) {
            when (deniedFor) {
                "miners" -> prefs.notifyMiners.set(false)
                "daily" -> prefs.notifyDaily.set(false)
            }
            showsDenied = true
        }
        deniedFor = null
    }
    fun turnOn(which: String) {
        when {
            Reminders.areAllowed(context) -> Unit
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU -> {
                deniedFor = which
                asker.launch(Manifest.permission.POST_NOTIFICATIONS)
            }
            else -> {
                if (which == "miners") prefs.notifyMiners.set(false) else prefs.notifyDaily.set(false)
                showsDenied = true
            }
        }
    }
    SettingsHeader("Notifications", info = "Sent only while the game is closed: when Offline Mining runs out (if you have half an hour of it or more), and when a daily reward is waiting to be claimed.")
    SettingsCard {
        SettingsToggle("When Miners Stop", notifyMiners, { on ->
            prefs.notifyMiners.set(on)
            if (on) turnOn("miners")
        })
        SettingsToggle("Daily Reward", notifyDaily, { on ->
            prefs.notifyDaily.set(on)
            if (on) turnOn("daily")
        })
    }
    SettingsNote("Sent only while the game is closed.")
    if (showsDenied) {
        AlertDialog(
            onDismissRequest = { showsDenied = false },
            title = { Text("Notifications are off") },
            text = { Text("Allow notifications for Crypto Clicker in the Settings app to get these reminders.") },
            confirmButton = {
                TextButton(onClick = {
                    showsDenied = false
                    context.startActivity(
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                }) { Text("Open Settings") }
            },
            dismissButton = { TextButton(onClick = { showsDenied = false }) { Text("Not Now") } },
        )
    }
}

@Composable
private fun WidgetSection() {
    val context = LocalContext.current
    val canPin = remember { BalanceWidget.canPin(context) }
    SettingsHeader("Home Screen Widget", info = "The Balance widget shows your coin and balance on the home screen while the game is closed: what your miners earn a second, how long they keep going, and what you'll have when they stop. Its number grows as your miners earn, and it updates each time you leave the game.\n\nTo add it, touch and hold an empty spot on the home screen, tap Widgets, and pick Crypto Clicker.")
    if (canPin) {
        SettingsCard {
            SettingsAction("Add the Balance Widget", "rectangle.stack.fill") { BalanceWidget.requestPin(context) }
        }
        SettingsNote("Or add it from your home screen's widgets.")
    } else {
        SettingsCard {
            Text("Add the Balance widget from your home screen's widgets.", style = Type.body, color = gameColors.subtext)
        }
    }
}

// MARK: - Difficulty and Health Connect

@Composable
private fun DifficultySection(difficulties: List<Difficulty>, note: String?) {
    val game = LocalGame.current
    SettingsHeader("Difficulty", info = "Easy mines faster, but prestiges pay fewer points; Hard mines slower and pays more. Everything that follows your income moves with it (the income part of each tap, steps, airdrops and game prizes); prices stay the same.\n\nA run's prestige points use the easiest difficulty picked since it began, so switching to Hard just before prestiging doesn't pay extra. Before your first miner, a new difficulty applies in full.")
    SettingsCard {
        difficulties.forEach { difficulty ->
            DifficultyRow(difficulty) { if (!difficulty.isSelected) game.command("setDifficulty", mapOf("id" to difficulty.id)) }
        }
        if (note != null) {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.Top) {
                Icon(Icons.Rounded.Info, null, tint = gameColors.accent, modifier = Modifier.size(20.dp))
                Text(note, style = Type.subheadline.semibold, color = gameColors.accent)
            }
        }
    }
}

/** A difficulty: its gauge, name and what it does to mining and prestige points, ticked when picked (iOS: DifficultyRow). */
@Composable
private fun DifficultyRow(difficulty: Difficulty, onClick: () -> Unit) {
    val colors = gameColors
    val tint = when (difficulty.id) {
        "easy" -> Palette.green
        "hard" -> Palette.red
        else -> Palette.orange
    }
    val gauge = when (difficulty.id) {
        "easy" -> "gauge.with.dots.needle.0percent"
        "hard" -> "gauge.with.dots.needle.100percent"
        else -> "gauge.with.dots.needle.50percent"
    }
    Row(
        Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .semantics(mergeDescendants = true) {
                role = Role.RadioButton
                selected = difficulty.isSelected
            }
            .padding(vertical = 2.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Symbol(gauge, tint = tint, size = 24.dp)
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(1.dp)) {
            Text(difficulty.name, style = Type.body.semibold)
            Text("Mining ${difficulty.mining} · Prestige ${difficulty.prestige}", style = Type.subheadline, color = colors.subtext)
        }
        if (difficulty.isSelected) Icon(Icons.Rounded.CheckCircle, "Selected", tint = colors.accent, modifier = Modifier.size(24.dp))
    }
}

@Composable
private fun HealthSection(steps: StepSettings) {
    val game = LocalGame.current
    val context = LocalContext.current
    val view by game.game.collectAsState()
    val days = view?.stepWindowDays ?: 7
    val scope = rememberCoroutineScope()
    var syncing by remember { mutableStateOf(false) }
    val connector = rememberStepConnector(game, days)
    SettingsHeader("Health Connect", info = "Steps are paid as you walk, each time the game reads Health Connect, and count toward quests and achievements right away. Your first day's steps are the exception: they're paid the next day, a coin each, so walking can't skip the opening. Health Connect combines the steps from your phone and your watch, and each one is paid once.\n\nIf no steps appear, allow access in Health Connect under App permissions › Crypto Clicker.")
    SettingsCard {
        when (steps.state) {
            "unavailable" -> Text("Health Connect isn't available on this phone.", style = Type.body, color = gameColors.subtext)
            "locked" -> ValueRow(steps.lockedTitle.orEmpty(), steps.lockedValue.orEmpty())
            "connected" -> {
                steps.lines.forEach { LineRow(it) }
                steps.lastSync?.let { ValueRow("Last synced", relativeDate(it)) }
                Row(
                    Modifier.fillMaxWidth().clickable(enabled = !syncing) {
                        syncing = true
                        scope.launch {
                            StepCounter.sync(context, game, days)
                            syncing = false
                        }
                    }.padding(vertical = 4.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text("Sync Now", style = Type.body, color = if (syncing) gameColors.subtext else gameColors.accent, modifier = Modifier.weight(1f))
                    if (syncing) CircularProgressIndicator(Modifier.size(20.dp), strokeWidth = 2.dp)
                }
                SettingsAction("Stop Rewarding Steps", destroys = true) { game.command("disconnectSteps") }
            }
            else -> {
                if (!StepCounter.isReady(context)) {
                    SettingsAction("Install Health Connect", "arrow.down.circle") { StepCounter.openInstall(context) }
                } else {
                    SettingsAction(if (connector.isConnecting) "Connecting…" else "Connect Health Connect", enabled = !connector.isConnecting) { connector.connect() }
                }
            }
        }
    }
    SettingsNote(steps.footer)
}

// MARK: - About and progress

@Composable
private fun AboutSection(debugTools: Boolean, open: (String) -> Unit) {
    SettingsHeader("About")
    SettingsCard {
        ValueRow("Version", "${BuildConfig.VERSION_NAME} (${BuildConfig.VERSION_CODE})")
        if (debugTools) SettingsAction("Testing Tools", "ladybug") { open("testingTools") }
    }
    if (debugTools) SettingsNote("Testing Tools are only in builds run from Android Studio.")
}

@Composable
private fun ProgressSection(open: (String) -> Unit) {
    val game = LocalGame.current
    var confirmsReset by remember { mutableStateOf(false) }
    SettingsHeader("Progress")
    SettingsCard {
        SettingsAction("Backup and Save Files", "clock.arrow.circlepath") { open("backup") }
        SettingsAction("Reset All Progress", destroys = true) { confirmsReset = true }
    }
    SettingsNote("Backups, restoring, and save files to export and import. Reset erases everything, prestige and achievements included.")
    if (confirmsReset) {
        AlertDialog(
            onDismissRequest = { confirmsReset = false },
            title = { Text("Reset all progress?") },
            text = { Text("Your coins, miners, prestige, achievements and records will be erased. A snapshot of the game is kept in Settings › Backup and Save Files, and the copy in a backup folder isn't replaced by the new game unless you choose to.") },
            confirmButton = {
                TextButton(onClick = {
                    confirmsReset = false
                    game.resetGame()
                }) { Text("Reset Everything", color = gameColors.loss) }
            },
            dismissButton = { TextButton(onClick = { confirmsReset = false }) { Text("Cancel") } },
        )
    }
}
