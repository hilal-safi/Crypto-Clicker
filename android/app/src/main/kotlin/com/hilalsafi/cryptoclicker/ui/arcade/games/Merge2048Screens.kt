package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.Undo
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.GpsFixed
import androidx.compose.material.icons.rounded.Memory
import androidx.compose.material.icons.rounded.SportsScore
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.StarOutline
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hilalsafi.cryptoclicker.core.Merge2048Frame
import com.hilalsafi.cryptoclicker.core.Merge2048Miner
import com.hilalsafi.cryptoclicker.core.Merge2048Tile
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadePlayPage
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadeStartPage
import com.hilalsafi.cryptoclicker.ui.arcade.CoinAmount
import com.hilalsafi.cryptoclicker.ui.arcade.GameIntro
import com.hilalsafi.cryptoclicker.ui.arcade.GameSession
import com.hilalsafi.cryptoclicker.ui.arcade.GameStat
import com.hilalsafi.cryptoclicker.ui.arcade.Looks
import com.hilalsafi.cryptoclicker.ui.arcade.ModeCard
import com.hilalsafi.cryptoclicker.ui.arcade.PlayButton
import com.hilalsafi.cryptoclicker.ui.arcade.RoundGameButton
import com.hilalsafi.cryptoclicker.ui.arcade.ScoreBar
import com.hilalsafi.cryptoclicker.ui.arcade.arcadeTint
import com.hilalsafi.cryptoclicker.ui.arcade.boardBackdrop
import com.hilalsafi.cryptoclicker.ui.arcade.grouped
import com.hilalsafi.cryptoclicker.ui.arcade.look
import com.hilalsafi.cryptoclicker.ui.arcade.rememberLooks
import com.hilalsafi.cryptoclicker.ui.design.Effects
import com.hilalsafi.cryptoclicker.ui.design.SegmentedPicker
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.digits
import com.hilalsafi.cryptoclicker.ui.design.heavy
import com.hilalsafi.cryptoclicker.ui.design.rememberFeedback
import com.hilalsafi.cryptoclicker.ui.design.rememberReduceMotion
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import com.hilalsafi.cryptoclicker.ui.theme.glass
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.abs
import kotlin.math.max

// Merge Mining (iOS: Merge2048View.swift): its start screen of ways to play, and the game itself.

/** How long a slide takes at each speed (iOS: Merge2048Board.slideDuration). */
private fun slideMillis(speed: String): Int = when (speed) {
    "slow" -> 180
    "fast" -> 70
    else -> 120
}

/**
 * Merge Mining's start screen (iOS: Merge2048View): Classic, the Daily Puzzle and the settings,
 * each on a card.
 */
@Composable
fun Merge2048StartScreen(onBack: () -> Unit, bottomPadding: Dp, play: (String) -> Unit) {
    WantViews("starts")
    val prefs = LocalPrefs.current
    val speedPref = remember { prefs.gameSetting("speed.merge2048", "normal") }
    val valuesPref = remember { prefs.gameFlag("merge2048.showsValues", true) }
    val speed by speedPref.state()
    val showsValues by valuesPref.state()
    val view by LocalGame.current.game.collectAsState()
    val start = view?.starts?.merge2048
    val tint = arcadeTint("merge2048")
    ArcadeStartPage("merge2048", "Merge Mining", onBack, bottomPadding) {
        if (start == null) return@ArcadeStartPage
        ModeCard(tint, Icons.Rounded.Memory, "Classic", start.classic, start.classicDetail) {
            PlayButton("Play Classic", { play("classic") })
        }
        ModeCard(tint, Icons.Rounded.CalendarMonth, "Daily Puzzle", start.daily, start.dailyDetail) {
            Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                StarRow(start.dailyStars, 22.dp)
                PlayButton("Play Today's Puzzle", { play("daily") })
            }
        }
        val speedName = start.speeds.firstOrNull { it.id == speed }?.name ?: "Normal"
        ModeCard(tint, Icons.Rounded.Tune, "Settings", "$speedName slides",
            "How quickly the miners slide, and whether each shows its number under its picture. Neither changes the score.") {
            SegmentedPicker(start.speeds.map { it.id }, speed, label = { id -> start.speeds.first { it.id == id }.name }, onSelect = { speedPref.set(it) })
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text("Show numbers on miners", style = Type.body.semibold, modifier = Modifier.weight(1f))
                Switch(checked = showsValues, onCheckedChange = { valuesPref.set(it) })
            }
        }
    }
}

/** Up to three stars, lit for those earned (iOS: StarRow); [animated] lights them one after another. */
@Composable
fun StarRow(stars: Int, size: Dp, animated: Boolean = false) {
    var shown by remember(stars, animated) { mutableIntStateOf(if (animated) 0 else stars) }
    if (animated) {
        LaunchedEffect(stars) {
            for (star in 0..stars) {
                shown = star
                delay(320)
            }
        }
    }
    Row(
        Modifier.semantics(mergeDescendants = true) { contentDescription = "$stars of 3 stars" },
        horizontalArrangement = Arrangement.spacedBy(size * 0.25f),
    ) {
        for (star in 1..3) {
            val lit = star <= shown
            val scale by animateFloatAsState(if (lit && animated) 1.15f else 1f, spring(dampingRatio = 0.5f), label = "star")
            Icon(
                if (lit) Icons.Rounded.Star else Icons.Rounded.StarOutline, null,
                tint = if (lit) Palette.gold else Color.White.copy(alpha = 0.5f),
                modifier = Modifier.size(size * 1.2f).scale(scale),
            )
        }
    }
}

/**
 * Merge Mining itself (iOS: Merge2048PlayView): swipe anywhere in the play area to slide every
 * miner one way; two of the same merge into the next miner up the Shop's ladder, and its value is
 * scored. Classic goes on until the board locks up, with goals and three undos; the Daily Puzzle
 * has a fixed number of moves and stars for the score. Points pay coins when the game ends, which
 * the player can do at any time to collect; leaving the screen ends it too.
 */
@Composable
fun Merge2048PlayScreen(mode: String, onBack: () -> Unit) {
    val game = LocalGame.current
    val prefs = LocalPrefs.current
    val speed by remember { prefs.gameSetting("speed.merge2048", "normal") }.state()
    val showsValues by remember { prefs.gameFlag("merge2048.showsValues", true) }.state()
    GameSession("merge2048", mapOf("mode" to mode))
    val frame = game.frame.collectAsState().value?.merge2048
    val looks = rememberLooks()
    val feedback = rememberFeedback()
    val reduceMotion = rememberReduceMotion()
    val effects = remember { Effects { reduceMotion } }
    val scope = rememberCoroutineScope()
    var confirmsEnd by remember { mutableStateOf(false) }
    var winBanner by remember { mutableStateOf(false) }
    var goalBanner by remember { mutableStateOf<Pair<Merge2048Miner, Merge2048Miner?>?>(null) }
    val gains = remember { mutableStateListOf<Pair<Int, Int>>() }
    val isPlaying = frame?.state?.phase == "playing"

    // What each new frame brings: haptics, the points floating up, and the banners.
    var seen by remember { mutableStateOf<Merge2048Frame?>(null) }
    LaunchedEffect(frame) {
        val current = frame ?: return@LaunchedEffect
        val before = seen
        seen = current
        if (before == null || before.state.run != current.state.run) {
            winBanner = false
            goalBanner = null
            gains.clear()
            return@LaunchedEffect
        }
        if (current.state.phase == "over" && before.state.phase == "playing") {
            winBanner = false
            goalBanner = null
            if (current.endedByPlayer || (current.resultStars ?: 0) > 0) feedback.success() else feedback.error()
            return@LaunchedEffect
        }
        if (current.slides > before.slides) {
            if (current.merges > before.merges) feedback.light()
            if (current.gained > 0) {
                val id = (gains.lastOrNull()?.first ?: 0) + 1
                gains.add(id to current.gained)
                scope.launch {
                    delay(800)
                    gains.removeAll { it.first == id }
                }
            }
            val reached = current.goalReached
            if (current.justWon) {
                feedback.success()
                goalBanner = null
                effects.confetti(120, 0.5f, 0.45f)
                effects.coinFountain(20, 0.5f, 0.6f)
                winBanner = true
                scope.launch {
                    delay(3_500)
                    winBanner = false
                }
            } else if (reached != null) {
                val banner = reached to current.goalAfter
                goalBanner = banner
                effects.confetti(40, 0.5f, 0.4f)
                scope.launch {
                    delay(1_800)
                    if (goalBanner == banner) goalBanner = null
                }
            }
        }
        if (current.undosUsed > before.undosUsed) feedback.medium()
    }
    // A locked board shows for a moment before the summary.
    LaunchedEffect(frame?.isLocked, frame?.state?.run) {
        if (frame?.isLocked != true) return@LaunchedEffect
        delay(700)
        game.play("end", mapOf("flag" to false))
    }
    fun slide(direction: String) {
        if (isPlaying) game.play("slide", mapOf("kind" to direction))
    }
    fun undo() {
        if (isPlaying && frame?.canUndo == true) game.play("undo")
    }

    ArcadePlayPage(
        game = "merge2048", title = frame?.title ?: "Merge Mining", state = frame?.state, isPaused = false, setPaused = {},
        onBack = onBack, start = { game.play("start") }, readyTitle = frame?.title ?: "Merge Mining", effects = effects,
        intro = {
            if (frame?.isDaily == true) StarRow(frame.starsToday, 22.dp)
            GameIntro(best = frame?.state?.best ?: 0, detail = frame?.introDetail)
        },
        overTop = { frame?.resultStars?.let { StarRow(it, 30.dp, animated = !reduceMotion) } },
    ) {
        if (frame == null) return@ArcadePlayPage
        ScoreBar {
            Box {
                GameStat("Score", grouped(frame.score))
                // Points just scored, rising from the score.
                Box(Modifier.align(Alignment.TopEnd).offset(20.dp, (-4).dp)) {
                    gains.forEach { (id, points) -> key(id) { FloatingGain(points, reduceMotion) } }
                }
            }
            val left = frame.movesLeft
            if (left != null) GameStat("Moves left", "$left") else GameStat("Top miner", "${frame.top.emoji} ${grouped(frame.top.value)}")
            Spacer(Modifier.weight(1f))
            Box {
                RoundGameButton("Undo, ${frame.undosLeft} left", Icons.AutoMirrored.Rounded.Undo, 40.dp, enabled = isPlaying && frame.canUndo) { undo() }
                Text(
                    "${frame.undosLeft}", style = Type.caption.heavy.digits, color = Color.White, textAlign = TextAlign.Center,
                    modifier = Modifier.align(Alignment.TopEnd).offset(4.dp, (-4).dp).size(18.dp)
                        .clip(CircleShape).background(lerp(Palette.gold, Color.Black, 0.35f)),
                )
            }
            RoundGameButton(if (frame.isDaily) "End puzzle" else "End game", Icons.Rounded.SportsScore, 40.dp, enabled = isPlaying) {
                confirmsEnd = true
            }
        }
        // The square board sits in all the space left, and swipes work anywhere in it.
        Box(
            Modifier
                .weight(1f)
                .fillMaxWidth()
                .semantics {
                    contentDescription = "Merge Mining board. ${frame.accessibility}"
                    customActions = listOf("up", "down", "left", "right").map { direction ->
                        CustomAccessibilityAction("Slide $direction") {
                            slide(direction)
                            true
                        }
                    } + CustomAccessibilityAction("Undo") {
                        undo()
                        true
                    }
                }
                .slideSwipes(::slide),
            contentAlignment = Alignment.Center,
        ) {
            Merge2048Board(frame, looks.look("mergeTiles"), looks.look("mergeBoard"), slideMillis(speed), showsValues, reduceMotion)
            Box(Modifier.align(Alignment.TopCenter)) {
                SlidingBanner(winBanner) {
                    Banner(Palette.gold) {
                        Text("🌕 Lunar Base built!", style = Type.title2.copy(fontWeight = FontWeight.ExtraBold), color = Color.White)
                        Text("You reached the Moon: +${frame.tileBonus} coins when the game ends. Keep going!",
                            style = Type.subheadline.semibold, color = Color.White, textAlign = TextAlign.Center)
                    }
                }
                val banner = goalBanner
                SlidingBanner(!winBanner && banner != null) {
                    if (banner != null) {
                        Banner(Looks.mergeTile(banner.first.value, looks.look("mergeTiles")).background) {
                            Text("${banner.first.name} built!", style = Type.title3.copy(fontWeight = FontWeight.ExtraBold), color = Color.White)
                            banner.second?.let { Text("Next goal: the ${it.name}", style = Type.subheadline.semibold, color = Color.White) }
                        }
                    }
                }
            }
        }
        // The next tile goal (Classic), or the stars the score has earned (Daily).
        Row(
            Modifier.fillMaxWidth().heightIn(min = 28.dp).alpha(if (isPlaying) 1f else 0f).semantics(mergeDescendants = true) {},
            horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally), verticalAlignment = Alignment.CenterVertically,
        ) {
            val subtext = gameColors.subtext
            if (frame.isDaily) {
                StarRow(frame.stars, 15.dp)
                Text(frame.starLine, style = Type.subheadline.semibold, color = subtext)
            } else {
                val goal = frame.nextGoal
                if (goal != null) {
                    Icon(Icons.Rounded.GpsFixed, null, tint = Palette.gold, modifier = Modifier.size(18.dp))
                    Text("Goal: build the", style = Type.subheadline.semibold, color = subtext)
                    MergeTileFace(goal.value, looks.look("mergeTiles"), 30.dp, showsValue = false)
                    Text(goal.name, style = Type.subheadline.semibold, color = subtext, maxLines = 1)
                }
            }
        }
        Row(
            Modifier.fillMaxWidth().alpha(if (isPlaying) 1f else 0f),
            horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally), verticalAlignment = Alignment.CenterVertically,
        ) {
            Text("Worth so far", style = Type.subheadline.semibold, color = gameColors.subtext)
            CoinAmount(frame.worthText, Type.headline.digits, 18.dp)
        }
    }
    if (confirmsEnd && frame != null) {
        AlertDialog(
            onDismissRequest = { confirmsEnd = false },
            title = { Text(frame.endTitle) },
            text = { Text(frame.endMessage) },
            confirmButton = {
                TextButton(onClick = {
                    confirmsEnd = false
                    game.play("end", mapOf("flag" to true))
                }) { Text("End and Collect") }
            },
            dismissButton = { TextButton(onClick = { confirmsEnd = false }) { Text("Keep Playing") } },
        )
    }
}

/** A banner sliding down over the top of the board, and away again. */
@Composable
private fun SlidingBanner(visible: Boolean, content: @Composable () -> Unit) {
    AnimatedVisibility(visible, enter = slideInVertically { -it } + fadeIn(), exit = slideOutVertically { -it } + fadeOut()) {
        content()
    }
}

/** A banner over the top of the board. */
@Composable
private fun Banner(tint: Color, content: @Composable () -> Unit) {
    Column(
        Modifier
            .padding(top = 10.dp, start = 12.dp, end = 12.dp)
            .glass(gameColors, RoundedCornerShape(20.dp), tint, tintShare = 0.5f)
            .padding(horizontal = 18.dp, vertical = 10.dp),
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp),
    ) { content() }
}

/** Points rising from the score and fading (iOS: FloatingGain). */
@Composable
private fun FloatingGain(points: Int, reduceMotion: Boolean) {
    val risen = remember { Animatable(0f) }
    LaunchedEffect(Unit) { risen.animateTo(1f, tween(750)) }
    Text(
        "+${grouped(points)}", style = Type.subheadline.heavy.digits, color = Palette.gold,
        modifier = Modifier.offset(y = if (reduceMotion) 0.dp else (-26).dp * risen.value).alpha(1f - risen.value),
    )
}

/** Each swipe slides the board once, as soon as it's long enough. */
private fun Modifier.slideSwipes(slide: (String) -> Unit): Modifier = pointerInput(Unit) {
    val threshold = 24.dp.toPx()
    awaitEachGesture {
        val origin = awaitFirstDown(requireUnconsumed = false).position
        while (true) {
            val event = awaitPointerEvent()
            val change = event.changes.firstOrNull() ?: break
            if (!change.pressed) break
            val dx = change.position.x - origin.x
            val dy = change.position.y - origin.y
            if (max(abs(dx), abs(dy)) >= threshold) {
                slide(if (abs(dx) > abs(dy)) (if (dx > 0) "right" else "left") else (if (dy > 0) "down" else "up"))
                // One slide per swipe: wait for the finger to lift.
                while (true) {
                    val rest = awaitPointerEvent().changes.firstOrNull() ?: break
                    if (!rest.pressed) break
                }
                break
            }
        }
    }
}

/**
 * The 4×4 board (iOS: Merge2048Board): empty slots, then every tile at its cell. Tiles keep their
 * identity as they slide, a merged tile pops, and one that merged away slides into its partner
 * before it goes.
 */
@Composable
private fun Merge2048Board(frame: Merge2048Frame, tilesLook: String, boardLook: String, slideMillis: Int, showsValues: Boolean, reduceMotion: Boolean) {
    val board = Looks.boardLook(boardLook)
    BoxWithConstraints(
        Modifier.widthIn(max = 560.dp).aspectRatio(1f).boardBackdrop(board, 18.dp, rim = false)
            .border(1.dp, board.rim, RoundedCornerShape(18.dp)),
    ) {
        val size = frame.size
        val gap = maxWidth * 0.028f
        val cell = (maxWidth - gap * (size + 1)) / size
        // The empty slots under the tiles.
        for (index in 0 until size * size) {
            Box(
                Modifier
                    .offset(gap + (cell + gap) * (index % size), gap + (cell + gap) * (index / size))
                    .size(cell)
                    .clip(RoundedCornerShape(cell * 0.14f))
                    .background(Color.White.copy(alpha = 0.07f)),
            )
        }
        // One list, so a tile that merges away keeps its identity and slides into place, under
        // the one it merges into.
        (frame.mergedAway + frame.tiles).forEach { tile ->
            key(tile.id) {
                SlidingTile(tile, cell, gap, tilesLook, slideMillis, showsValues, reduceMotion)
            }
        }
    }
}

@Composable
private fun SlidingTile(tile: Merge2048Tile, cell: Dp, gap: Dp, look: String, slideMillis: Int, showsValues: Boolean, reduceMotion: Boolean) {
    val x by animateFloatAsState(tile.column.toFloat(), tween(slideMillis), label = "x")
    val y by animateFloatAsState(tile.row.toFloat(), tween(slideMillis), label = "y")
    // A new tile grows in once the others have slid; a merged one pops.
    val appear = remember { Animatable(if (tile.isNew && !reduceMotion) 0f else 1f) }
    LaunchedEffect(Unit) {
        if (appear.value < 1f) {
            delay(100)
            appear.animateTo(1f, tween(140))
        }
    }
    val pop = remember { Animatable(1f) }
    var firstValue by remember { mutableStateOf(true) }
    LaunchedEffect(tile.value) {
        if (firstValue) {
            firstValue = false
            if (!tile.isMerged) return@LaunchedEffect
        }
        if (reduceMotion) return@LaunchedEffect
        delay(80)
        pop.animateTo(1.14f, spring(stiffness = Spring.StiffnessHigh))
        pop.animateTo(1f, spring(dampingRatio = 0.6f, stiffness = Spring.StiffnessMedium))
    }
    Box(
        Modifier
            .offset(gap + (cell + gap) * x, gap + (cell + gap) * y)
            .size(cell)
            .alpha(appear.value)
            .scale((0.3f + 0.7f * appear.value) * pop.value),
    ) {
        MergeTileFace(tile.value, look, cell, showsValues, emoji = tile.emoji, label = tile.label)
    }
}

/**
 * One miner tile (iOS: Merge2048TileView): the miner's picture, with its number under it on tiles
 * big enough when the setting is on.
 */
@Composable
internal fun MergeTileFace(value: Int, look: String, side: Dp, showsValue: Boolean, emoji: String? = null, label: String? = null) {
    val style = Looks.mergeTile(value, look)
    val shape = RoundedCornerShape(side * 0.14f)
    val showsNumber = showsValue && side >= 44.dp
    val density = LocalDensity.current
    val fontScale = density.fontScale
    Box(
        Modifier
            .size(side)
            .then(if (value >= 2_048) Modifier.shadow(side * 0.12f, shape, ambientColor = Palette.gold, spotColor = Palette.gold) else Modifier)
            .clip(shape)
            .background(Brush.verticalGradient(listOf(lerp(style.background, Color.White, 0.08f), lerp(style.background, Color.Black, 0.06f))))
            .border(if (look == "mergeMidnight") maxOf(1.5.dp, side * 0.05f) else 1.dp, style.rim, shape),
        contentAlignment = Alignment.Center,
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(side * 0.01f)) {
            // Sizes follow the tile, not the phone's text size.
            val emojiSize = (side.value * (if (showsNumber) 0.42f else 0.56f) / fontScale).sp
            Text(emoji ?: mergeEmoji(value), style = TextStyle(fontSize = emojiSize))
            if (showsNumber) {
                Text(
                    label ?: grouped(value), maxLines = 1, color = style.foreground,
                    style = TextStyle(fontSize = (side.value * 0.17f / fontScale).sp, fontWeight = FontWeight.ExtraBold).digits,
                    modifier = Modifier.padding(horizontal = side * 0.06f),
                )
            }
        }
    }
}

/**
 * The miner on a tile when the game hasn't said, for the Style preview: the Shop's ladder from
 * the Chromebook at 2 (iOS: Merge2048Game.miner(for:)).
 */
private val mergeLadder = listOf("💻", "🖥️", "🎮", "📡", "🏢", "⛏️", "🤖", "🧠", "🔮", "🚀", "🌕", "☄️", "🌌")

private fun mergeEmoji(value: Int): String =
    mergeLadder[(Integer.numberOfTrailingZeros(maxOf(value, 2)) - 1).coerceIn(0, mergeLadder.lastIndex)]
