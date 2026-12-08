package com.hilalsafi.cryptoclicker.ui.arcade

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.Navigator
import com.hilalsafi.cryptoclicker.ui.arcade.casino.BlackjackScreen
import com.hilalsafi.cryptoclicker.ui.arcade.casino.MoonScreen
import com.hilalsafi.cryptoclicker.ui.arcade.casino.PokerScreen
import com.hilalsafi.cryptoclicker.ui.arcade.casino.SlotsScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.BrickBreakerPlayScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.BrickBreakerStartScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.BubblePlayScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.BubbleStartScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.InvadersPlayScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.InvadersStartScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.Merge2048PlayScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.Merge2048StartScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.PumpDumpPlayScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.PumpDumpStartScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.SnakePlayScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.SnakeStartScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.TetrisPlayScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.TetrisStartScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.TokenSwapLevelsScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.TokenSwapPlayScreen
import com.hilalsafi.cryptoclicker.ui.arcade.games.TokenSwapStartScreen

/**
 * A page pushed in the Arcade: "game/<id>" opens a game's screen, and "play/<id>/<mode>" opens it
 * straight into a mode (today's challenge).
 */
@Composable
fun GameRoute(route: String, navigator: Navigator, contentPadding: PaddingValues) {
    val parts = route.split('/')
    val id = parts.getOrNull(1) ?: return
    val mode = if (parts.firstOrNull() == "play") parts.getOrNull(2) else null
    val back: () -> Unit = { navigator.pop() }
    val bottom = contentPadding.calculateBottomPadding()
    // Opening a game notes it for the Arcade's Jump back in.
    val prefs = LocalPrefs.current
    LaunchedEffect(id) { prefs.noteOpened(id) }
    when (id) {
        "blackjack" -> BlackjackScreen(back)
        "videoPoker" -> PokerScreen(back)
        "slots" -> SlotsScreen(back)
        "moon" -> MoonScreen(back)
        "snake" -> if (mode != null) SnakePlayScreen(mode, back) else SnakeStartScreen(back, bottom) { navigator.push("play/snake/$it") }
        "merge2048" -> if (mode != null) Merge2048PlayScreen(mode, back) else Merge2048StartScreen(back, bottom) { navigator.push("play/merge2048/$it") }
        "pumpDump" -> if (mode != null) PumpDumpPlayScreen(mode, back) else PumpDumpStartScreen(back, bottom) { navigator.push("play/pumpDump/$it") }
        "tetris" -> if (mode != null) TetrisPlayScreen(mode, back) else TetrisStartScreen(back, bottom) { navigator.push("play/tetris/$it") }
        "brickBreaker" -> if (mode != null) BrickBreakerPlayScreen(mode, back) else BrickBreakerStartScreen(back, bottom) { navigator.push("play/brickBreaker/$it") }
        "invaders" -> if (mode != null) InvadersPlayScreen(mode, back) else InvadersStartScreen(back, bottom) { navigator.push("play/invaders/$it") }
        "bubbleBlaster" -> if (mode != null) BubblePlayScreen(mode, back) else BubbleStartScreen(back, bottom) { navigator.push("play/bubbleBlaster/$it") }
        "tokenSwap" -> when (mode) {
            null -> TokenSwapStartScreen(back, bottom) { navigator.push("play/tokenSwap/$it") }
            "levels" -> TokenSwapLevelsScreen(back, bottom) { navigator.push("play/tokenSwap/level.$it") }
            else -> TokenSwapPlayScreen(mode, back)
        }
        else -> LaunchedEffect(route) { navigator.pop() }
    }
}
