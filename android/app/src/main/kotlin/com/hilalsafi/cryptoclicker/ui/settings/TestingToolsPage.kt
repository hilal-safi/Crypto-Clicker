package com.hilalsafi.cryptoclicker.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.design.CoinIcon
import com.hilalsafi.cryptoclicker.ui.design.ListHeader
import com.hilalsafi.cryptoclicker.ui.design.SettingsNote
import com.hilalsafi.cryptoclicker.ui.design.SoftButton
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.ValueRow
import com.hilalsafi.cryptoclicker.ui.design.digits
import com.hilalsafi.cryptoclicker.ui.design.semibold

/** The coin buttons, labelled as CoinFormat.short writes them (iOS: TestingToolsView.coinAmounts). */
private val coinAmounts = listOf(
    "1.00M" to 1e6,
    "1.00B" to 1e9,
    "1.00T" to 1e12,
    "1.00Qa" to 1e15,
    "1.00Qi" to 1e18,
    "1.00Sx" to 1e21,
)

/**
 * Shortcuts for testing every part of the game (iOS: TestingToolsView), in builds run from
 * Android Studio only: Google Play builds leave them out, in the game as well as here. Airdrops
 * and time away go back to Settings first, so they can be seen.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun TestingToolsPage(contentPadding: PaddingValues, onBack: () -> Unit) {
    WantViews("testingTools")
    val game = LocalGame.current
    val prefs = LocalPrefs.current
    val view by game.game.collectAsState()
    val tools = view?.testingTools
    val stepsInviteDismissed by prefs.stepsInviteDismissed.state()
    /** Back to Settings, then [cmd] once the page is out of the way (iOS: closeThen). */
    fun closeThen(cmd: String, seconds: Double? = null, kind: String? = null) {
        onBack()
        game.debug(cmd, seconds = seconds, kind = kind)
    }
    SettingsPage("Testing Tools", contentPadding, onBack) {
        if (tools == null) {
            Loading()
            return@SettingsPage
        }
        ListHeader("Right now")
        SettingsCard {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("Balance", style = Type.body, modifier = Modifier.weight(1f))
                CoinIcon(18.dp)
                Text(" ${tools.balance}", style = Type.body.semibold.digits)
            }
            ValueRow("Income", tools.income)
            ValueRow("Each tap", tools.eachTap)
            ValueRow("Lifetime coins", tools.lifetimeCoins)
            ValueRow("Prestige", tools.prestigeReady)
        }
        SettingsNote("These tools are only in builds you run from Android Studio. Google Play builds don't include them.")

        ListHeader("Coins")
        SettingsCard {
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                coinAmounts.forEach { (label, amount) ->
                    SoftButton("+$label", { game.debug("debugAddCoins", amount = amount) },
                        Modifier.semantics { contentDescription = "Add $label coins" }, style = Type.subheadline.semibold.digits)
                }
            }
            SettingsAction("Add 1 Hour of Income (${tools.hourIncome})", enabled = tools.hasIncome) { game.debug("debugAddIncome", seconds = 3_600.0) }
            SettingsAction("Add 1 Day of Income (${tools.dayIncome})", enabled = tools.hasIncome) { game.debug("debugAddIncome", seconds = 86_400.0) }
        }
        SettingsNote("Added coins count as mined, so upgrades appear, achievements unlock and prestige points build up just as they would in play.")

        ListHeader("Shop")
        SettingsCard {
            SettingsAction("Add 10 of Every Miner") { game.debug("debugAddMiners", quantity = 10) }
            SettingsAction("Add 100 of Every Miner") { game.debug("debugAddMiners", quantity = 100) }
            SettingsAction("Give Every Upgrade", enabled = !tools.hasEveryUpgrade) { game.debug("debugGiveAllUpgrades") }
            SettingsAction("Max Every Power-up") { game.debug("debugMaxPowerUps") }
        }
        SettingsNote("Added miners include the three that normally wait for the first prestige. Mk upgrades appear at 25, 50, 100, 200 and 400 of a miner.")

        ListHeader("Prestige")
        SettingsCard {
            ValueRow("Points", tools.points)
            SettingsAction("Add 10 Prestige Points") { game.debug("debugAddPrestigePoints", quantity = 10) }
            SettingsAction("Add 1,000 Prestige Points") { game.debug("debugAddPrestigePoints", quantity = 1_000) }
            SettingsAction("Add 10,000 Prestige Points") { game.debug("debugAddPrestigePoints", quantity = 10_000) }
            SettingsAction("Count 5 More Prestiges") { game.debug("debugCountPrestiges", quantity = 5) }
        }
        SettingsNote("Points added here raise production and can be spent on perks, without starting over. Counted prestiges unlock the coin finishes and achievements that prestiges earn, but don't appear in the run history.")

        ListHeader("Daily")
        SettingsCard {
            SettingsAction("Complete Today's Quests", enabled = !tools.questsDone) { game.debug("debugCompleteQuests") }
            SettingsAction("New Day: Reward, Quests and Challenge") { game.debug("debugResetDaily") }
        }
        SettingsNote("A new day makes the daily reward, fresh quests and a new daily challenge available again, and keeps the streak going.")

        ListHeader("Offline Mining")
        SettingsCard {
            ValueRow(tools.offlineTitle, tools.offlineValue)
            SettingsAction("Add 4 Hours", enabled = !tools.offlineMaxed) { game.debug("debugAddOfflineMining", seconds = 4 * 3_600.0) }
            SettingsAction("Max It Out (${tools.offlineMax})", enabled = !tools.offlineMaxed) { game.debug("debugAddOfflineMining", seconds = 72 * 3_600.0) }
            SettingsAction("Turn It Off", destroys = true, enabled = !tools.offlineOff) { game.debug("debugAddOfflineMining", seconds = -72 * 3_600.0) }
        }
        SettingsNote("Without it, miners stop a minute after the app closes. Use Pretend I Was Away below to see the welcome-back screen.")

        ListHeader("Looks")
        SettingsCard {
            SettingsAction("Unlock Every Look", enabled = !tools.hasEveryLook) { game.debug("debugUnlockEveryLook") }
            SettingsAction("Arcade Rank ${tools.legendRank} (${tools.legendTitle})", enabled = !tools.hasLegendRank) {
                game.debug("debugReachArcadeRank", quantity = tools.legendRank)
            }
            SettingsAction("Earn Every Achievement Star", enabled = !tools.hasEveryStar) { game.debug("debugEarnAllAchievements") }
        }
        SettingsNote(tools.looksFooter)

        ListHeader("Arcade")
        SettingsCard {
            SettingsAction("Unlock Every Mini-Game", enabled = !tools.hasEveryGame) { game.debug("debugUnlockAllGames") }
            SettingsAction("Add 100 of Every Token") { game.debug("debugAddTokens", quantity = 100) }
            SettingsAction("Add 10,000 of Every Token") { game.debug("debugAddTokens", quantity = 10_000) }
            SettingsAction("Show Each Game's How to Play Again") { tools.games.forEach { prefs.helpSeen(it).set(false) } }
        }

        ListHeader("Steps")
        SettingsCard {
            ValueRow("Taps", tools.taps)
            SettingsAction("Unlock Steps Now", enabled = !tools.stepsUnlocked) { game.debug("debugUnlockSteps") }
            SettingsAction("Show the Steps Invitation Again", enabled = stepsInviteDismissed) { prefs.stepsInviteDismissed.set(false) }
        }
        SettingsNote(tools.stepsFooter)

        ListHeader("Events")
        SettingsCard {
            SettingsAction("Start a Bull Run") { game.debug("debugBullRun") }
            SettingsAction("Drop an Airdrop") { closeThen("debugDropAirdrop") }
            SettingsAction("Drop a Whale Airdrop") { closeThen("debugDropAirdrop", kind = "whale") }
            SettingsAction("Pretend I Was Away for 1 Hour") { closeThen("debugRewind", seconds = 3_600.0) }
            SettingsAction("Pretend I Was Away for 8 Hours") { closeThen("debugRewind", seconds = 8 * 3_600.0) }
        }
        SettingsNote(tools.eventsFooter, Modifier.padding(bottom = 8.dp))
    }
}
