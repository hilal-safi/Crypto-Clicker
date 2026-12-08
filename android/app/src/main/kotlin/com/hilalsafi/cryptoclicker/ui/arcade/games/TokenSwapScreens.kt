package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.Undo
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.Casino
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material.icons.rounded.Lightbulb
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.StarOutline
import androidx.compose.material.icons.rounded.Timer
import androidx.compose.material.icons.rounded.ViewModule
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hilalsafi.cryptoclicker.core.SwapGoal
import com.hilalsafi.cryptoclicker.core.SwapIntro
import com.hilalsafi.cryptoclicker.core.SwapLevelTile
import com.hilalsafi.cryptoclicker.core.SwapOutcome
import com.hilalsafi.cryptoclicker.core.SwapTile
import com.hilalsafi.cryptoclicker.core.SwapWave
import com.hilalsafi.cryptoclicker.core.TokenSwapFrame
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadePlayPage
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadeStartPage
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadeXPEarned
import com.hilalsafi.cryptoclicker.ui.arcade.CoinAmount
import com.hilalsafi.cryptoclicker.ui.arcade.GameIntro
import com.hilalsafi.cryptoclicker.ui.arcade.GamePanel
import com.hilalsafi.cryptoclicker.ui.arcade.GameSession
import com.hilalsafi.cryptoclicker.ui.arcade.GameStat
import com.hilalsafi.cryptoclicker.ui.arcade.ModeCard
import com.hilalsafi.cryptoclicker.ui.arcade.PlayButton
import com.hilalsafi.cryptoclicker.ui.arcade.RoundGameButton
import com.hilalsafi.cryptoclicker.ui.arcade.ScoreBar
import com.hilalsafi.cryptoclicker.ui.arcade.SecondaryButton
import com.hilalsafi.cryptoclicker.ui.arcade.arcadeTint
import com.hilalsafi.cryptoclicker.ui.arcade.grouped
import com.hilalsafi.cryptoclicker.ui.arcade.look
import com.hilalsafi.cryptoclicker.ui.arcade.rememberLooks
import com.hilalsafi.cryptoclicker.ui.design.SegmentedPicker
import com.hilalsafi.cryptoclicker.ui.design.Symbol
import com.hilalsafi.cryptoclicker.ui.design.TokenImage
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.bold
import com.hilalsafi.cryptoclicker.ui.design.digits
import com.hilalsafi.cryptoclicker.ui.design.heavy
import com.hilalsafi.cryptoclicker.ui.design.rememberFeedback
import com.hilalsafi.cryptoclicker.ui.design.rememberReduceMotion
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import com.hilalsafi.cryptoclicker.ui.theme.glassCard
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

// Token Swap (iOS: TokenSwapView.swift and TokenSwapPlayView.swift): the hub of Levels, the daily
// puzzle, random levels and Classic with the specials explained, the levels page, and the game.

/**
 * Token Swap's hub (iOS: TokenSwapView): Levels, the daily puzzle, random levels and Classic, with
 * the specials explained. [play] opens a mode: "level.3", "levels", "daily", "random.2" or "classic".
 */
@Composable
fun TokenSwapStartScreen(onBack: () -> Unit, bottomPadding: Dp, play: (String) -> Unit) {
    WantViews("starts")
    val prefs = LocalPrefs.current
    val difficultyPref = remember { prefs.gameSetting("tokenSwap.randomDifficulty", "2") }
    val difficulty by difficultyPref.state()
    val view by LocalGame.current.game.collectAsState()
    val start = view?.starts?.tokenSwap
    val tint = arcadeTint("tokenSwap")
    ArcadeStartPage("tokenSwap", "Token Swap", onBack, bottomPadding) {
        if (start == null) return@ArcadeStartPage
        ModeCard(tint, Icons.Rounded.ViewModule, "Levels", start.levels, start.levelsDetail, start.levelsNote) {
            PlayButton(if (start.allWon) "Replay Level ${start.nextLevel}" else "Play Level ${start.nextLevel}", { play("level.${start.nextLevel}") })
            SecondaryButton("All Levels", Icons.Rounded.GridView, { play("levels") })
        }
        ModeCard(tint, Icons.Rounded.CalendarMonth, "Daily Puzzle", start.daily, start.dailyDetail, start.dailyNote) {
            PlayButton(if (start.dailyWon) "Play Again" else "Play Today's Puzzle", { play("daily") })
        }
        val index = start.difficulties.indexOfFirst { it.id == difficulty }.let { if (it < 0) 1 else it }
        val chosen = start.difficulties.getOrNull(index)?.id ?: "2"
        ModeCard(tint, Icons.Rounded.Casino, "Random Level", start.random, start.randomDetails.getOrElse(index) { "" }) {
            SegmentedPicker(
                start.difficulties.map { it.id }, chosen,
                label = { id -> start.difficulties.first { it.id == id }.name }, onSelect = { difficultyPref.set(it) },
            )
            PlayButton("Play a Random Level", { play("random.$chosen") })
        }
        ModeCard(tint, Icons.Rounded.Timer, "Classic", start.classic, start.classicDetail) {
            PlayButton("Play Classic", { play("classic") })
        }
        SpecialsGuide()
    }
}

/** The four specials, drawn as they look on the board (iOS: SpecialsGuide). */
@Composable
private fun SpecialsGuide() {
    val colors = gameColors
    val looks = rememberLooks()
    val rows = listOf(
        Triple(SwapTile(0, 0, 0, 2, "propeller", false), "Propeller", "A 2×2 square. Clears beside it, then flies to what you need."),
        Triple(SwapTile(0, 0, 0, 0, "rocketAcross", false), "Rocket", "Four in a row. Four across clears its row; four down its column."),
        Triple(SwapTile(0, 0, 0, 1, "bomb", false), "Bomb", "Five in an L or T. Clears the 5×5 square around it."),
        Triple(SwapTile(0, 0, 0, null, "colorClear", false), "Color Clear", "Five in a row. Swap it with a token to clear that whole color."),
    )
    Column(Modifier.fillMaxWidth().glassCard(colors, cornerRadius = 22.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("Specials", style = Type.headline, modifier = Modifier.semantics { heading() })
        for ((tile, title, detail) in rows) {
            Row(Modifier.semantics(mergeDescendants = true) {}, horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                SwapTilePicture(tile, 46.dp, looks.look("swapTiles"))
                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(title, style = Type.subheadline.bold)
                    Text(detail, style = Type.subheadline)
                }
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Icon(Icons.Rounded.AutoAwesome, null, tint = colors.accent, modifier = Modifier.padding(top = 2.dp).size(16.dp))
            Text(
                "A special goes off when it's matched, blasted, or swapped with any neighbor. Swap two specials together for a bigger combination.",
                style = Type.subheadline.semibold, color = colors.accent,
            )
        }
    }
}

/** One tile, still, for the specials guide and the rules sheet. */
@Composable
internal fun SwapTilePicture(tile: SwapTile, size: Dp, look: String) {
    val art = rememberSwapArt()
    Canvas(Modifier.size(size)) { drawSwapTile(tile, Rect(Offset.Zero, this.size), look, art) }
}

/** The rules sheet's picture for a Token Swap item, or false for one without (iOS: TokenSwapSpecialIcon). */
@Composable
internal fun TokenSwapGuidePicture(itemId: String, size: Dp): Boolean {
    val looks = rememberLooks()
    val look = looks.look("swapTiles")
    val tile = when (itemId) {
        "swap.propeller" -> SwapTile(0, 0, 0, 2, "propeller", false)
        "swap.rocket" -> SwapTile(0, 0, 0, 0, "rocketAcross", false)
        "swap.bomb" -> SwapTile(0, 0, 0, 1, "bomb", false)
        "swap.colorClear" -> SwapTile(0, 0, 0, null, "colorClear", false)
        "swap.gold" -> SwapTile(0, 0, 0, null, null, true)
        else -> null
    }
    if (tile != null) {
        SwapTilePicture(tile, size, look)
        return true
    }
    val art = rememberSwapArt()
    when (itemId) {
        "swap.crate" -> Canvas(Modifier.size(size)) { drawCrate(Rect(Offset.Zero, this.size), 2, art) }
        "swap.ice", "swap.chain" -> Canvas(Modifier.size(size)) {
            val cell = Rect(Offset.Zero, this.size)
            drawSwapTile(SwapTile(0, 0, 0, 3, null, false), cell, look, art)
            drawObstacle(cell, if (itemId == "swap.ice") 2 else 0, itemId == "swap.chain", art)
        }
        "swap.combo" -> Canvas(Modifier.size(size)) {
            val small = this.size.width * 0.7f
            drawSwapTile(SwapTile(0, 0, 0, 0, "rocketAcross", false), Rect(Offset.Zero, Size(small, small)), look, art)
            drawSwapTile(SwapTile(0, 0, 0, 1, "bomb", false), Rect(Offset(this.size.width - small, this.size.height - small), Size(small, small)), look, art)
        }
        else -> return false
    }
    return true
}

/** Every level, with its stars; levels open one at a time (iOS: TokenSwapLevelsView). */
@Composable
fun TokenSwapLevelsScreen(onBack: () -> Unit, bottomPadding: Dp, play: (Int) -> Unit) {
    WantViews("starts")
    val view by LocalGame.current.game.collectAsState()
    val start = view?.starts?.tokenSwap
    ArcadeStartPage("tokenSwap", "Levels", onBack, bottomPadding) {
        if (start == null) return@ArcadeStartPage
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Rounded.Star, null, tint = Palette.gold, modifier = Modifier.size(20.dp))
            Text(start.stars, style = Type.headline)
        }
        for (chapter in start.chapters) {
            Row(
                Modifier.fillMaxWidth().padding(top = 6.dp).semantics(mergeDescendants = true) {},
                verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Text(chapter.title, style = Type.title3.bold, modifier = Modifier.weight(1f).semantics { heading() })
                Text(chapter.detail, style = Type.subheadline.semibold.digits, color = gameColors.subtext)
            }
            BoxWithConstraints(Modifier.fillMaxWidth()) {
                val columns = maxOf(2, ((maxWidth + 10.dp) / (96.dp + 10.dp)).toInt())
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    chapter.levels.chunked(columns).forEach { row ->
                        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            row.forEach { level -> LevelTile(level, Modifier.weight(1f)) { play(level.id) } }
                            repeat(columns - row.size) { Box(Modifier.weight(1f)) }
                        }
                    }
                }
            }
        }
    }
}

/** The colour of a level's difficulty (iOS: TokenSwapLevel.Difficulty.color, or the tile's). */
@Composable
private fun difficultyColor(difficulty: String, tile: Boolean = false): Color = when (difficulty) {
    "easy" -> gameColors.gain
    "hard" -> gameColors.loss
    else -> if (tile) Palette.gold else systemOrange
}

@Composable
private fun LevelTile(level: SwapLevelTile, modifier: Modifier, open: () -> Unit) {
    val color = difficultyColor(level.difficulty, tile = true)
    val shape = RoundedCornerShape(16.dp)
    Column(
        modifier
            .alpha(if (level.isOpen) 1f else 0.7f)
            .clip(shape)
            .background(Color.Black.copy(alpha = if (level.isOpen) 0.22f else 0.18f))
            .background(color.copy(alpha = if (level.isOpen) 0.3f else 0.14f))
            .border(1.dp, color.copy(alpha = if (level.isOpen) 0.7f else 0.3f), shape)
            .clickable(enabled = level.isOpen, onClick = open)
            .padding(vertical = 10.dp, horizontal = 6.dp)
            .clearAndSetSemantics {
                contentDescription = "Level ${level.id}, ${level.name}, ${level.difficultyName}, " +
                    if (level.isOpen) "${level.stars} of 3 stars" else "Locked: win level ${level.id - 1} first"
            },
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        if (level.isOpen) {
            Text("${level.id}", style = Type.title.bold.digits)
        } else {
            Box(Modifier.height(34.dp), contentAlignment = Alignment.Center) { Icon(Icons.Rounded.Lock, null, modifier = Modifier.size(24.dp)) }
        }
        Box(Modifier.height(36.dp), contentAlignment = Alignment.Center) {
            Text(level.name, style = Type.footnote.bold, textAlign = TextAlign.Center, maxLines = 2)
        }
        StarRow(level.stars, 13.dp)
    }
}

/** A goal's picture (iOS: GoalIcon): the token it asks for, a gold bar, or the obstacle or special. */
@Composable
private fun GoalIcon(goal: SwapGoal, size: Dp = 22.dp) {
    when (goal.icon) {
        "token" -> TokenImage(goal.token ?: "bitcoin", size)
        "gold" -> {
            val art = rememberSwapArt()
            Canvas(Modifier.size(size)) { drawGoldBar(center, this.size.width * 1.2f, art) }
        }
        else -> {
            val (symbol, color) = when (goal.icon) {
                "ice" -> "snowflake" to Color(0.55f, 0.85f, 1f)
                "chain" -> "link" to Color(0.8f, 0.8f, 0.8f)
                "crate" -> "shippingbox.fill" to Color(0.75f, 0.5f, 0.25f)
                "rocket" -> "arrow.left.and.right" to Palette.gold
                "bomb" -> "flame.fill" to Palette.gold
                "propeller" -> "fanblades.fill" to Palette.gold
                "colorClear" -> "sparkles" to Palette.gold
                "special" -> "star.fill" to Palette.gold
                else -> "star.circle.fill" to Palette.gold
            }
            Box(Modifier.size(size), contentAlignment = Alignment.Center) { Symbol(symbol, tint = color, size = size * 0.8f) }
        }
    }
}

/** The goals and how far each has come, in a row under the score (iOS: GoalStrip). */
@Composable
private fun GoalStrip(goals: List<SwapGoal>) {
    val colors = gameColors
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        for (goal in goals) {
            val finished = goal.done >= goal.target
            val left = goal.target - goal.done
            Row(
                Modifier
                    .weight(1f)
                    .clip(CircleShape)
                    .background(if (finished) lerp(colors.base, colors.gain, 0.25f).copy(alpha = 0.8f) else colors.base.copy(alpha = 0.55f))
                    .padding(horizontal = 10.dp, vertical = 6.dp)
                    .clearAndSetSemantics { contentDescription = goal.description + if (finished) ", done" else ", $left to go" },
                horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally), verticalAlignment = Alignment.CenterVertically,
            ) {
                GoalIcon(goal, 22.dp)
                if (finished) {
                    Icon(Icons.Rounded.CheckCircle, null, tint = colors.gain, modifier = Modifier.size(20.dp))
                } else {
                    Text(if (goal.isScore) grouped(left) else "$left", style = Type.headline.digits, maxLines = 1)
                }
            }
        }
    }
}

/** Goals written out, for the start and end of a level (iOS: GoalList). */
@Composable
private fun GoalList(goals: List<SwapGoal>, showsProgress: Boolean) {
    val colors = gameColors
    Column(Modifier.widthIn(max = 320.dp).fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        for (goal in goals) {
            Row(
                Modifier.fillMaxWidth().semantics(mergeDescendants = true) {},
                horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically,
            ) {
                GoalIcon(goal, 24.dp)
                Text(goal.description, style = Type.headline, modifier = Modifier.weight(1f))
                if (showsProgress) {
                    val done = goal.done >= goal.target
                    Text(
                        if (done) "Done" else "${grouped(goal.done)} / ${grouped(goal.target)}",
                        style = Type.subheadline.semibold.digits, color = if (done) colors.gain else colors.subtext,
                    )
                }
            }
        }
    }
}

/** How close the score is to the second and third stars (iOS: StarMeter); winning earns the first. */
@Composable
private fun StarMeter(score: Int, thresholds: List<Int>) {
    val top = (thresholds.lastOrNull() ?: 1).coerceAtLeast(1).toFloat()
    Row(
        Modifier.fillMaxWidth().clearAndSetSemantics {
            contentDescription = "Star score: " + thresholds.joinToString(", ") { if (score >= it) "$it reached" else "$it to go" }
        },
        horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        Canvas(Modifier.weight(1f).height(6.dp)) {
            val radius = androidx.compose.ui.geometry.CornerRadius(size.height / 2)
            drawRoundRect(Color.White.copy(alpha = 0.15f), cornerRadius = radius)
            drawRoundRect(Palette.gold, size = Size(size.width * minOf(1f, score / top), size.height), cornerRadius = radius)
            for (mark in thresholds) {
                val x = size.width * mark / top
                drawRect(Color.White.copy(alpha = 0.8f), Offset(x - 1.dp.toPx(), 0f), Size(2.dp.toPx(), size.height))
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(1.dp)) {
            for (mark in thresholds) {
                val lit = score >= mark
                Icon(if (lit) Icons.Rounded.Star else Icons.Rounded.StarOutline, null, tint = if (lit) Palette.gold else gameColors.subtext, modifier = Modifier.size(15.dp))
            }
        }
    }
}

/** What makes each special, under the board (iOS: SpecialsLegend): one line when it fits, two when it doesn't. */
@Composable
private fun SpecialsLegend() {
    val items = listOf(
        Triple("Square", "fanblades.fill", Color(0.19f, 0.69f, 0.78f)),
        Triple("4 in a row", "arrow.left.and.right", systemOrange),
        Triple("L or T", "flame.fill", systemRed),
        Triple("5 in a row", "sparkles", Color(0.686f, 0.322f, 0.871f)),
    )
    @Composable
    fun Item(title: String, symbol: String, color: Color) {
        Row(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically) {
            Symbol(symbol, tint = color, size = 16.dp)
            Text(title, style = Type.subheadline.semibold, maxLines = 1)
        }
    }
    BoxWithConstraints(
        Modifier.fillMaxWidth().clearAndSetSemantics {
            contentDescription = "A square makes a Propeller, four in a row a Rocket, an L or T a Bomb, and five in a row a Color Clear."
        },
        contentAlignment = Alignment.Center,
    ) {
        if (maxWidth >= 380.dp) {
            Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) { items.forEach { (title, symbol, color) -> Item(title, symbol, color) } }
        } else {
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                items.chunked(2).forEach { pair ->
                    Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                        pair.forEach { (title, symbol, color) -> Box(Modifier.width(150.dp)) { Item(title, symbol, color) } }
                    }
                }
            }
        }
    }
}

/** A fact about a level on its start card: the moves, or the difficulty (iOS: LevelFact). */
@Composable
private fun LevelFact(text: String, symbol: String, color: Color) {
    Row(
        Modifier.clip(CircleShape).background(color.copy(alpha = 0.18f)).padding(horizontal = 12.dp, vertical = 7.dp),
        horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically,
    ) {
        Symbol(symbol, tint = color, size = 18.dp)
        Text(text, style = Type.headline)
    }
}

private fun isNeighbor(a: Pair<Int, Int>, b: Pair<Int, Int>): Boolean =
    kotlin.math.abs(a.first - b.first) + kotlin.math.abs(a.second - b.second) == 1

private fun onBoard(position: Pair<Int, Int>): Boolean = position.first in 0 until SWAP_SIZE && position.second in 0 until SWAP_SIZE

/**
 * Token Swap itself (iOS: TokenSwapPlayView), in one of its modes: Classic (a minute on the clock,
 * paid per point), a level (goals in a limited number of moves, up to three stars), the daily
 * puzzle, or a random level. Each wave of a move clears with a pause after it, so it can be seen.
 */
@Composable
fun TokenSwapPlayScreen(mode: String, onBack: () -> Unit) {
    val game = LocalGame.current
    GameSession("tokenSwap", mapOf("mode" to mode))
    val frame = game.frame.collectAsState().value?.tokenSwap
    val looks = rememberLooks()
    val feedback = rememberFeedback()
    val reduceMotion = rememberReduceMotion()
    val scope = rememberCoroutineScope()
    val tint = arcadeTint("tokenSwap")
    var isPaused by remember { mutableStateOf(false) }
    val isPlaying = frame?.state?.phase == "playing"
    val isRunning = isPlaying && !isPaused
    var selected by remember { mutableStateOf<Pair<Int, Int>?>(null) }
    var refused by remember { mutableStateOf(setOf<Int>()) }
    var nudge by remember { mutableStateOf<SwapNudge?>(null) }
    val effects = remember { mutableStateListOf<BoardEffect>() }
    val popups = remember { mutableStateListOf<BoardPopup>() }

    // The clock: Classic's minute, and the hint after a few idle seconds.
    LaunchedEffect(isRunning, frame?.state?.run) {
        if (!isRunning) return@LaunchedEffect
        var last = System.nanoTime()
        while (true) {
            delay(50)
            val now = System.nanoTime()
            val next = game.step("clock", mapOf("seconds" to (now - last) / 1e9))?.tokenSwap ?: break
            last = now
            if (next.state.phase != "playing") break
        }
    }
    // After a swap, wave after wave, pausing between them so each can be seen.
    val resolving = isRunning && frame?.isResolving == true
    LaunchedEffect(resolving, frame?.swaps) {
        if (!resolving) return@LaunchedEffect
        while (true) {
            delay(if (reduceMotion) 120 else 220)
            val next = game.step("step")?.tokenSwap ?: break
            if (!next.isResolving || next.state.phase != "playing") break
        }
    }
    fun show(wave: SwapWave) {
        val now = System.nanoTime()
        effects.removeAll { now - it.born > it.duration }
        effects += BoardEffect.of(wave, now)
        if (wave.cleared.isEmpty()) return
        val count = wave.cleared.size / 2
        val x = (0 until count).sumOf { wave.cleared[it * 2 + 1] }.toFloat() / count + 0.5f
        val y = (0 until count).sumOf { wave.cleared[it * 2] }.toFloat() / count + 0.5f
        popups.removeAll { now - it.born > 1_000_000_000L }
        popups += BoardPopup("+${grouped(wave.points)}", x, y, wave.blasts.isNotEmpty(), now)
        if (wave.chain >= 2) popups += BoardPopup("Chain ×${wave.chain}", x, y - 0.7f, true, now)
    }
    // A tap for each wave, a thump for specials, a warning for a refused swap, and success or an
    // error when a level ends.
    var seen by remember { mutableStateOf<TokenSwapFrame?>(null) }
    LaunchedEffect(frame) {
        val current = frame ?: return@LaunchedEffect
        val before = seen
        seen = current
        if (before == null || before.state.run != current.state.run) return@LaunchedEffect
        val wave = current.wave
        if (wave != null && wave.number != before.wave?.number) {
            if (wave.blasts.isNotEmpty() || wave.made.isNotEmpty()) feedback.heavy() else feedback.light()
            show(wave)
        }
        if (current.refusals > before.refusals) feedback.warning()
        val outcome = current.outcome
        if (outcome != null && before.outcome == null) if (outcome.won) feedback.success() else feedback.error()
    }
    fun attemptSwap(a: Pair<Int, Int>, b: Pair<Int, Int>) {
        val current = frame ?: return
        if (!isRunning || current.isResolving || !onBoard(a) || !onBoard(b)) return
        selected = null
        scope.launch {
            val next = game.step("swap", mapOf("options" to mapOf("from" to "${a.first},${a.second}", "to" to "${b.first},${b.second}")))?.tokenSwap
                ?: return@launch
            if (next.refusals <= current.refusals) return@launch
            // Not a move: the two tiles lean toward each other and back, outlined in red.
            val first = current.tiles.firstOrNull { it.row == a.first && it.column == a.second }?.id
            val second = current.tiles.firstOrNull { it.row == b.first && it.column == b.second }?.id
            val ids = setOfNotNull(first, second)
            if (first != null && second != null && isNeighbor(a, b)) nudge = SwapNudge(first, second, b.first - a.first, b.second - a.second)
            refused = refused + ids
            delay(140)
            nudge = null
            delay(220)
            refused = refused - ids
        }
    }
    fun tap(position: Pair<Int, Int>) {
        if (!isRunning) return
        val picked = selected
        selected = if (picked != null && isNeighbor(picked, position)) {
            attemptSwap(picked, position)
            null
        } else if (picked == position) null else position
    }
    fun start() {
        isPaused = false
        selected = null
        refused = emptySet()
        nudge = null
        effects.clear()
        popups.clear()
        game.play("start")
    }
    fun command(action: String) {
        effects.clear()
        popups.clear()
        game.play(action)
    }

    val intro = frame?.intro
    val outcome = frame?.outcome
    ArcadePlayPage(
        game = "tokenSwap", title = frame?.title ?: "Token Swap", state = frame?.state, isPaused = isPaused, setPaused = { isPaused = it },
        onBack = onBack, start = ::start, readyTitle = frame?.readyTitle ?: "Classic", showsControlHint = false,
        intro = { GameIntro(best = frame?.state?.best ?: 0, detail = "A minute on the clock. Every point pays coins.") },
        card = when {
            frame == null || frame.isClassic -> null
            outcome != null -> ({ OutcomeCard(outcome, reduceMotion, ::start, onBack) { command(it) } })
            intro != null -> ({ IntroCard(frame.readyTitle, intro, ::start) { command("another") } })
            else -> null
        },
    ) {
        if (frame == null) return@ArcadePlayPage
        if (frame.isClassic) {
            ScoreBar {
                GameStat("Score", grouped(frame.score))
                GameStat("Chain", if (frame.chain > 1) "×${frame.chain}" else "–")
                GameStat("Time", frame.timeText)
                Box(Modifier.weight(1f))
                PauseButton(isPaused, isPlaying) { isPaused = !isPaused }
            }
            LinearProgressIndicator(
                progress = { (frame.timeLeft / frame.roundLength).toFloat().coerceIn(0f, 1f) },
                modifier = Modifier.fillMaxWidth().height(4.dp).clip(CircleShape)
                    .clearAndSetSemantics { contentDescription = "Time left: ${frame.timeText}" },
                color = if (frame.timeLeft < 10) gameColors.loss else tint, trackColor = Color.White.copy(alpha = 0.18f), drawStopIndicator = {},
            )
        } else {
            ScoreBar {
                Column(
                    Modifier.widthIn(min = 54.dp).clearAndSetSemantics { contentDescription = "Moves left: ${frame.movesLeft}" },
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Text("${frame.movesLeft}", style = Type.title.bold.digits, color = if (frame.movesLeft <= 3) gameColors.loss else gameColors.text)
                    Text("MOVES", style = Type.footnote.heavy, color = gameColors.accent)
                }
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.Bottom) {
                        GameStat("Score", grouped(frame.score))
                        if (frame.chain > 1) Text("Chain ×${frame.chain}", style = Type.subheadline.bold, color = gameColors.accent)
                    }
                    if (frame.starScores.isNotEmpty()) StarMeter(frame.score, frame.starScores)
                }
                PauseButton(isPaused, isPlaying) { isPaused = !isPaused }
            }
            GoalStrip(frame.goals)
        }
        TokenSwapBoard(
            frame, looks.look("swapTiles"), looks.look("swapBoard"), tint, selected, refused, nudge, effects, popups, reduceMotion,
            isInteractive = isRunning && !frame.isResolving, onSwap = ::attemptSwap, onTap = ::tap, modifier = Modifier.weight(1f).fillMaxWidth(),
        )
        SpecialsLegend()
    }
}

@Composable
private fun PauseButton(isPaused: Boolean, isPlaying: Boolean, toggle: () -> Unit) {
    RoundGameButton(if (isPaused) "Resume" else "Pause", if (isPaused) Icons.Rounded.PlayArrow else Icons.Rounded.Pause, 40.dp, enabled = isPlaying) {
        if (isPlaying) toggle()
    }
}

/** A level's, the daily puzzle's or a random level's start card (iOS: startPanel). */
@Composable
private fun IntroCard(title: String, intro: SwapIntro, start: () -> Unit, another: () -> Unit) {
    val colors = gameColors
    val tint = arcadeTint("tokenSwap")
    GamePanel(title, "Play", start) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Text(intro.name, style = Type.title2.bold, textAlign = TextAlign.Center)
            if (intro.stars > 0) StarRow(intro.stars, 22.dp)
            GoalList(intro.goals, showsProgress = false)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                LevelFact(intro.moves, "hand.draw.fill", Color(0f, 0.478f, 1f))
                LevelFact(
                    intro.difficultyName,
                    when (intro.difficulty) {
                        "easy" -> "gauge.with.dots.needle.0percent"
                        "hard" -> "gauge.with.dots.needle.100percent"
                        else -> "gauge.with.dots.needle.50percent"
                    },
                    difficultyColor(intro.difficulty),
                )
            }
            Row(
                Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(tint.copy(alpha = 0.18f)).padding(12.dp)
                    .semantics(mergeDescendants = true) {},
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Icon(Icons.Rounded.Lightbulb, null, tint = Palette.gold, modifier = Modifier.size(20.dp))
                Text(intro.tip, style = Type.body.copy(fontWeight = FontWeight.Medium))
            }
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                Symbol("bitcoinsign.circle.fill", tint = colors.accent, size = 20.dp)
                Text(intro.reward, style = Type.headline, color = colors.accent)
            }
            if (intro.isRandom) SecondaryButton("Another Level", Icons.Rounded.Casino, another)
        }
    }
}

/** How a level, the daily puzzle or a random level ended (iOS: outcomePanel and randomOutcomePanel). */
@Composable
private fun OutcomeCard(outcome: SwapOutcome, reduceMotion: Boolean, start: () -> Unit, leave: () -> Unit, command: (String) -> Unit) {
    val colors = gameColors
    val action: () -> Unit = when (outcome.action) {
        "next" -> ({ command("next") })
        "another" -> ({ command("another") })
        else -> start
    }
    GamePanel(outcome.title, outcome.button, action) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
            if (outcome.won) {
                StarRow(outcome.stars, if (outcome.isRandom) 30.dp else 34.dp, animated = !reduceMotion)
                Text(outcome.score, style = Type.largeTitle.heavy.digits.copy(fontSize = 44.sp), maxLines = 1)
                outcome.bonusLine?.let { Text(it, style = Type.subheadline, color = colors.subtext) }
                if (outcome.isNewBest) {
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Rounded.Star, null, tint = colors.accent, modifier = Modifier.size(18.dp))
                        Text("New best score!", style = Type.headline, color = colors.accent)
                    }
                }
            } else {
                if (!outcome.isRandom) Text("So close. Here's how far you got:", style = Type.subheadline, color = colors.subtext)
                if (outcome.isRandom) Text(outcome.score, style = Type.largeTitle.heavy.digits.copy(fontSize = 44.sp), maxLines = 1)
                GoalList(outcome.goals, showsProgress = true)
                if (!outcome.isRandom) Text("Score ${outcome.score}", style = Type.headline)
            }
            val label = outcome.coinsLabel
            val coins = outcome.coins
            if (label != null && coins != null) {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(label, style = Type.title3.semibold)
                    CoinAmount(coins, Type.title2.bold, 26.dp)
                }
            } else {
                outcome.note?.let { Text(it, style = Type.subheadline, color = colors.subtext, textAlign = TextAlign.Center) }
            }
            ArcadeXPEarned(outcome.xp)
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                if (outcome.replay) {
                    SecondaryButton(if (outcome.isRandom) "Retry" else "Replay", Icons.AutoMirrored.Rounded.Undo, start, Modifier.weight(1f))
                }
                SecondaryButton(outcome.leave, if (outcome.leave == "Levels") Icons.Rounded.GridView else Icons.Rounded.Check, leave, Modifier.weight(1f))
            }
        }
    }
}
