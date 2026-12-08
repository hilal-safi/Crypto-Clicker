package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.TrendingUp
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.Cancel
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Dangerous
import androidx.compose.material.icons.rounded.FlashOff
import androidx.compose.material.icons.rounded.GpsFixed
import androidx.compose.material.icons.rounded.MonetizationOn
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.input.pointer.changedToDown
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hilalsafi.cryptoclicker.core.PumpCleared
import com.hilalsafi.cryptoclicker.core.PumpDumpFrame
import com.hilalsafi.cryptoclicker.core.PumpHole
import com.hilalsafi.cryptoclicker.core.PumpMark
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadePlayPage
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadeStartPage
import com.hilalsafi.cryptoclicker.ui.arcade.GameIntro
import com.hilalsafi.cryptoclicker.ui.arcade.GamePanel
import com.hilalsafi.cryptoclicker.ui.arcade.GameSession
import com.hilalsafi.cryptoclicker.ui.arcade.GameStat
import com.hilalsafi.cryptoclicker.ui.arcade.Looks
import com.hilalsafi.cryptoclicker.ui.arcade.ModeCard
import com.hilalsafi.cryptoclicker.ui.arcade.PlayButton
import com.hilalsafi.cryptoclicker.ui.arcade.RoundGameButton
import com.hilalsafi.cryptoclicker.ui.arcade.ScoreBar
import com.hilalsafi.cryptoclicker.ui.arcade.arcadeTint
import com.hilalsafi.cryptoclicker.ui.arcade.grouped
import com.hilalsafi.cryptoclicker.ui.arcade.look
import com.hilalsafi.cryptoclicker.ui.arcade.rememberLooks
import com.hilalsafi.cryptoclicker.ui.design.AutoSizeText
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
import kotlinx.coroutines.launch
import kotlin.math.sin

// Pump and Dump (iOS: PumpDumpView.swift): its start screen of boards, and the game itself.

/** The board picked last, as the start screen and today's challenge play it. */
private const val BOARD_KEY = "pumpDump.board"

/**
 * Pump and Dump's start screen (iOS: PumpDumpView): a run on the board picked (3×3, 4×4 or 5×5,
 * each in miniature with its best), and the speed, each on a card.
 */
@Composable
fun PumpDumpStartScreen(onBack: () -> Unit, bottomPadding: Dp, play: (String) -> Unit) {
    WantViews("starts")
    val prefs = LocalPrefs.current
    val boardPref = remember { prefs.gameSetting(BOARD_KEY, "3") }
    val speedPref = remember { prefs.gameSetting("speed.pumpDump", "normal") }
    val board by boardPref.state()
    val speed by speedPref.state()
    val view by LocalGame.current.game.collectAsState()
    val start = view?.starts?.pumpDump
    val tint = arcadeTint("pumpDump")
    ArcadeStartPage("pumpDump", "Pump and Dump", onBack, bottomPadding) {
        if (start == null) return@ArcadeStartPage
        val picked = start.boards.firstOrNull { it.id == board } ?: start.boards.first()
        ModeCard(
            tint, Icons.AutoMirrored.Rounded.TrendingUp, "Rounds",
            if (picked.best > 0) "Best on ${picked.name}: ${grouped(picked.best)} · furthest round ${start.furthestRound}" else "Pick a board and play",
            start.detail,
        ) {
            // The three boards in miniature, side by side, each with its best: tap one to pick it.
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                start.boards.forEach { option ->
                    val isSelected = option.id == picked.id
                    val shape = RoundedCornerShape(14.dp)
                    Column(
                        Modifier
                            .weight(1f)
                            .clip(shape)
                            .background(if (isSelected) tint.copy(alpha = 0.25f) else Color.White.copy(alpha = 0.06f))
                            .border(2.dp, if (isSelected) lerp(tint, Color.White, 0.3f) else Color.Transparent, shape)
                            .clickable { boardPref.set(option.id) }
                            .semantics(mergeDescendants = true) {
                                role = Role.RadioButton
                                selected = isSelected
                                contentDescription = "${option.name} board"
                                stateDescription = if (option.best > 0) "Best ${grouped(option.best)}" else "Not played yet"
                            }
                            .padding(vertical = 10.dp),
                        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp),
                    ) {
                        BoardPreview(option.side, Modifier.size(46.dp))
                        Text(option.name, style = Type.headline)
                        AutoSizeText(if (option.best > 0) grouped(option.best) else "–", Type.subheadline.semibold.digits,
                            color = gameColors.subtext, minScale = 0.7f)
                    }
                }
            }
            PlayButton("Play ${picked.name}", { play(picked.id) })
        }
        ModeCard(
            tint, Icons.Rounded.Tune, "Settings", "${start.speeds.firstOrNull { it.id == speed }?.name ?: "Normal"} speed",
            "How fast coins list and leave. Goals move with the speed, so Fast scores sooner but needs quicker fingers, and Slow is relaxed.",
        ) {
            SegmentedPicker(start.speeds.map { it.id }, speed, label = { id -> start.speeds.first { it.id == id }.name }, onSelect = { speedPref.set(it) })
        }
    }
}

/** A board's slots in miniature, a few lit as if coins were listed. */
@Composable
private fun BoardPreview(side: Int, modifier: Modifier) {
    Canvas(modifier.clip(RoundedCornerShape(8.dp)).background(Color(0.05f, 0.09f, 0.16f))) {
        val gap = size.width * 0.06f
        val cell = (size.width - gap * (side + 1)) / side
        val lit = setOf(1, side + 2, side * side - 2)
        for (hole in 0 until side * side) {
            drawRoundRect(
                if (hole in lit) Palette.gold else Color.White.copy(alpha = 0.18f),
                topLeft = Offset(gap + (hole % side) * (cell + gap), gap + (hole / side) * (cell + gap)),
                size = androidx.compose.ui.geometry.Size(cell, cell),
                cornerRadius = androidx.compose.ui.geometry.CornerRadius(cell * 0.22f),
            )
        }
    }
}

/**
 * Pump and Dump on one board (iOS: PumpDumpPlayView): coins list in a grid of slots; tap them
 * before they're delisted. A run is a series of 30-second rounds, each with a score goal and a
 * bonus objective; it ends when a round falls short. Every finger counts the moment it lands.
 */
@Composable
fun PumpDumpPlayScreen(mode: String, onBack: () -> Unit) {
    val game = LocalGame.current
    val prefs = LocalPrefs.current
    val boardPref by remember { prefs.gameSetting(BOARD_KEY, "3") }.state()
    val speed by remember { prefs.gameSetting("speed.pumpDump", "normal") }.state()
    // Today's challenge plays the board picked last.
    val board = remember(mode) { if (mode == "last") boardPref else mode }
    GameSession("pumpDump", mapOf("board" to board, "speed" to speed))
    val frame = game.frame.collectAsState().value?.pumpDump
    val looks = rememberLooks()
    val feedback = rememberFeedback()
    val reduceMotion = rememberReduceMotion()
    val scope = rememberCoroutineScope()
    var isPaused by remember { mutableStateOf(false) }
    val isPlaying = frame?.state?.phase == "playing"
    val isRunning = frame?.isRunning == true && !isPaused

    // The round's clock, every frame while it runs.
    LaunchedEffect(isRunning, frame?.state?.run, frame?.round) {
        if (!isRunning) return@LaunchedEffect
        var last = withFrameNanos { it }
        while (true) {
            val now = withFrameNanos { it }
            val next = game.step("advance", mapOf("seconds" to (now - last) / 1e9)) ?: break
            last = now
            if (next.pumpDump?.isRunning != true) break
        }
    }
    // A tap for each coin, success for a golden one and a cleared round, an error for a scam.
    var seen by remember { mutableStateOf<PumpDumpFrame?>(null) }
    LaunchedEffect(frame) {
        val current = frame ?: return@LaunchedEffect
        val before = seen
        seen = current
        if (before == null || before.state.run != current.state.run) return@LaunchedEffect
        when {
            current.mistakes > before.mistakes -> feedback.error()
            current.goldenHits > before.goldenHits || current.roundsCleared > before.roundsCleared -> feedback.success()
            current.hits > before.hits -> feedback.light()
        }
    }
    fun tap(hole: Int) {
        if (isRunning) scope.launch { game.step("tap", mapOf("quantity" to hole)) }
    }
    fun start() {
        isPaused = false
        game.play("start", mapOf("options" to mapOf("speed" to speed)))
    }
    val cleared = frame?.cleared

    ArcadePlayPage(
        game = "pumpDump", title = frame?.title ?: "Pump and Dump", state = frame?.state, isPaused = isPaused,
        // Between rounds there's nothing running to pause.
        setPaused = { if (!it || frame?.isRunning == true) isPaused = it },
        onBack = onBack, start = ::start, readyTitle = frame?.readyTitle ?: "Pump and Dump",
        intro = { GameIntro(best = frame?.state?.best ?: 0, note = frame?.introNote, detail = frame?.introDetail) },
        panel = if (cleared != null) ({
            RoundClearedPanel(cleared) {
                isPaused = false
                game.play("nextRound")
            }
        }) else null,
    ) {
        if (frame == null) return@ArcadePlayPage
        ScoreBar {
            GameStat("Score", grouped(frame.score))
            GameStat("Combo", frame.combo)
            GameStat("Time", "${frame.timeLeft}s")
            Spacer(Modifier.weight(1f))
            RoundGameButton(if (isPaused) "Resume" else "Pause", if (isPaused) Icons.Rounded.PlayArrow else Icons.Rounded.Pause, 40.dp,
                enabled = isPlaying && frame.isRunning || isPaused) {
                if (frame.isRunning || isPaused) isPaused = !isPaused
            }
        }
        RoundStatus(frame)
        Field(frame, looks.look("pumpBoard"), looks.look("pumpCoins"), reduceMotion, ::tap, Modifier.weight(1f).fillMaxWidth())
        ComboLine(frame)
        Legend()
    }
}

/** What a cleared round scored and what comes next (iOS: RoundClearedSummary). */
@Composable
private fun RoundClearedPanel(cleared: PumpCleared, next: () -> Unit) {
    val colors = gameColors
    GamePanel(cleared.title, cleared.button, next) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Text(cleared.scored, style = Type.title3.semibold, textAlign = TextAlign.Center)
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                Icon(if (cleared.bonusMet) Icons.Rounded.CheckCircle else Icons.Rounded.Cancel, null,
                    tint = if (cleared.bonusMet) colors.gain else colors.subtext, modifier = Modifier.size(20.dp))
                Text(cleared.bonus, style = Type.headline, color = if (cleared.bonusMet) colors.gain else colors.subtext, textAlign = TextAlign.Center)
            }
            Text(cleared.total, style = Type.subheadline, color = colors.subtext, textAlign = TextAlign.Center)
            HorizontalDivider()
            Text(cleared.nextGoal, style = Type.headline)
            Text(cleared.nextBonus, style = Type.subheadline, color = colors.subtext, textAlign = TextAlign.Center)
            Text("Coins come quicker, with more scams.", style = Type.subheadline, color = colors.subtext)
        }
    }
}

/** The round, its goal and how close the score is, and the bonus objective (iOS: RoundStatus). */
@Composable
private fun RoundStatus(frame: PumpDumpFrame) {
    val colors = gameColors
    Column(
        Modifier.fillMaxWidth().glass(colors, RoundedCornerShape(18.dp)).padding(horizontal = 14.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Row(
            Modifier.semantics(mergeDescendants = true) {
                contentDescription = "Round ${frame.round} goal: " + if (frame.goalReached) "reached" else "${frame.roundScore} of ${frame.goal} points"
            },
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Text("Round ${frame.round}", style = Type.headline)
            LinearProgressIndicator(
                progress = { (frame.roundScore.toFloat() / frame.goal.coerceAtLeast(1)).coerceIn(0f, 1f) },
                modifier = Modifier.weight(1f).height(5.dp).clip(CircleShape),
                color = if (frame.goalReached) colors.gain else Palette.gold, trackColor = Color.White.copy(alpha = 0.18f),
                drawStopIndicator = {},
            )
            Text(frame.goalText, style = Type.subheadline.semibold.digits, color = if (frame.goalReached) colors.gain else colors.text)
        }
        // The bonus objective.
        val tint = when (frame.objectiveState) {
            "failed" -> colors.loss
            "done" -> colors.gain
            else -> colors.accent
        }
        Row(
            Modifier.semantics(mergeDescendants = true) {
                contentDescription = "Bonus objective: ${frame.objective}, worth ${frame.objectiveBonus} points. ${frame.objectiveStatus}"
            },
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Icon(
                when (frame.objectiveState) {
                    "failed" -> Icons.Rounded.Cancel
                    "done" -> Icons.Rounded.CheckCircle
                    else -> Icons.Rounded.GpsFixed
                }, null, tint = tint, modifier = Modifier.size(18.dp),
            )
            AutoSizeText(frame.objective, Type.subheadline.semibold, Modifier.weight(1f), minScale = 0.7f)
            Text(frame.objectiveStatus, style = Type.subheadline.semibold.digits, color = if (frame.objectiveState == "open") colors.subtext else tint)
            Text(
                "+${frame.objectiveBonus}", style = Type.footnote.heavy.digits,
                modifier = Modifier.clip(CircleShape).background(Palette.gold.copy(alpha = 0.25f)).padding(horizontal = 6.dp, vertical = 2.dp),
            )
        }
    }
}

/** Where the slots sit in a square board, and which slot a point is in (iOS: BoardLayout). */
private class BoardLayout(val side: Float, val count: Int) {
    /** A little narrower on the bigger boards, so their slots stay big. */
    val gap = side * (if (count > 3) 0.03f else 0.04f)
    val cell = maxOf(0f, (side - gap * (count + 1)) / count)

    fun origin(hole: Int) = Offset(gap + (hole % count) * (cell + gap), gap + (hole / count) * (cell + gap))

    /** Each slot owns its cell plus half the gap around it, so a touch between two goes to the nearer. */
    fun hole(at: Offset): Int? {
        if (side <= 0f || at.x < 0f || at.y < 0f || at.x > side || at.y > side) return null
        val step = cell + gap
        val column = ((at.x - gap / 2) / step).toInt().coerceIn(0, count - 1)
        val row = ((at.y - gap / 2) / step).toInt().coerceIn(0, count - 1)
        return row * count + column
    }
}

/**
 * The board: every slot with what's listed in it, and what the last taps did. Every finger
 * counts the moment it lands, several at once if need be.
 */
@Composable
private fun Field(frame: PumpDumpFrame, look: String, coins: String, reduceMotion: Boolean, tap: (Int) -> Unit, modifier: Modifier) {
    BoxWithConstraints(modifier, contentAlignment = Alignment.Center) {
        val sideDp = minOf(maxWidth, maxHeight)
        val density = LocalDensity.current
        val layout = remember(sideDp, frame.side) { with(density) { BoardLayout(sideDp.toPx(), frame.side) } }
        val cellDp = with(density) { layout.cell.toDp() }
        Box(
            Modifier
                .size(sideDp)
                .clip(RoundedCornerShape(22.dp))
                .background(Color(0.10f, 0.05f, 0.08f).copy(alpha = 0.85f))
                .border(1.dp, Color(0.95f, 0.3f, 0.45f).copy(alpha = 0.5f), RoundedCornerShape(22.dp))
                .pointerInput(layout) {
                    awaitPointerEventScope {
                        while (true) {
                            val event = awaitPointerEvent()
                            event.changes.filter { it.changedToDown() }.forEach { change ->
                                layout.hole(change.position)?.let(tap)
                                change.consume()
                            }
                        }
                    }
                },
        ) {
            frame.holes.forEachIndexed { hole, slot ->
                val origin = layout.origin(hole)
                Box(
                    Modifier
                        .offset(with(density) { origin.x.toDp() }, with(density) { origin.y.toDp() })
                        .size(cellDp)
                        .semantics(mergeDescendants = true) {
                            contentDescription = slot.label
                            role = Role.Button
                            onClick(label = "Tap") {
                                tap(hole)
                                true
                            }
                        },
                ) {
                    HoleView(slot, frame.time, cellDp, look, coins, reduceMotion)
                }
            }
            frame.marks.forEach { mark ->
                val origin = layout.origin(mark.hole)
                Box(
                    Modifier.offset(with(density) { origin.x.toDp() }, with(density) { origin.y.toDp() }).size(cellDp),
                    contentAlignment = Alignment.Center,
                ) {
                    MarkText(mark, cellDp, reduceMotion)
                }
            }
        }
    }
}

/** One slot (iOS: HoleView): a listing slot, lit while a coin is listed, and the piece popping out of it. */
@Composable
private fun HoleView(slot: PumpHole, time: Double, size: Dp, look: String, coins: String, reduceMotion: Boolean) {
    val colors = Looks.pumpSlot(look)
    val target = slot.target
    val isListed = target != null
    val shape = RoundedCornerShape(size * 0.14f)
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        // The slot: its fill, a red flash after a scam, and its rim.
        Box(
            Modifier
                .fillMaxSize()
                .then(if (isListed && look == "pumpNeon") Modifier.shadow(size * 0.06f, shape, ambientColor = colors.rim, spotColor = colors.rim) else Modifier)
                .clip(shape)
                .background(colors.fill.copy(alpha = 0.85f))
                .background(Palette.red.copy(alpha = (0.55 * slot.flash).toFloat()))
                .border(1.5.dp, if (isListed) colors.rim.copy(alpha = 0.6f) else Color.White.copy(alpha = 0.12f), shape),
        )
        // The ticker under the piece.
        Box(
            Modifier.offset(y = size * 0.32f).size(size * 0.74f, size * 0.14f).clip(RoundedCornerShape(size * 0.05f))
                .background(Color.Black.copy(alpha = 0.55f)),
        )
        val textScale = LocalDensity.current.fontScale
        Text(
            if (isListed) "LISTED" else "— — —",
            style = TextStyle(fontSize = (maxOf(8f, size.value * 0.09f) / textScale).sp, fontWeight = FontWeight.ExtraBold, fontFamily = FontFamily.Monospace),
            color = if (isListed) colors.listed else Color.White.copy(alpha = 0.3f),
            modifier = Modifier.offset(y = -size * 0.41f),
        )
        if (target != null) {
            androidx.compose.runtime.key(target.id) {
                // Pops up out of the slot as it lists, and sinks back once its time is up.
                val appear = remember { Animatable(if (reduceMotion) 1f else 0.2f) }
                LaunchedEffect(Unit) { appear.animateTo(1f, spring(dampingRatio = 0.7f, stiffness = 900f)) }
                val shake = if (target.warning && !reduceMotion) (sin(time * 60) * 14).toFloat() else 0f
                Box(
                    Modifier
                        .offset(y = -size * 0.04f + size * 0.22f * target.sink.toFloat())
                        .graphicsLayer {
                            val scale = appear.value * (1f - 0.35f * target.sink.toFloat())
                            scaleX = scale
                            scaleY = scale
                            transformOrigin = TransformOrigin(0.5f, 1f)
                            alpha = (if (reduceMotion) 1f else appear.value.coerceIn(0f, 1f)) * (1f - 0.5f * target.sink.toFloat())
                            rotationZ = shake
                        },
                    contentAlignment = Alignment.Center,
                ) {
                    PumpPiece(target.look, size, target.warning, Looks.pumpCoin(coins))
                }
            }
        }
    }
}

/**
 * A piece popping out of a slot (iOS: PumpPiece): a coin, a golden one worth five, a scam, or a
 * rug pull (a coin with a red rim) that turns into a scam. The help sheet draws the same pieces.
 */
@Composable
fun PumpPiece(look: String, size: Dp, isWarning: Boolean = false, coinImage: Int = Looks.pumpCoin("")) {
    val textScale = LocalDensity.current.fontScale
    fun Float.textSp() = (size.value * this / textScale).sp
    when (look) {
        "golden" -> Box(Modifier.size(size * 0.72f)) {
            Image(painterResource(coinImage), null, Modifier.fillMaxSize().shadow(size * 0.12f, CircleShape, ambientColor = Color.Yellow, spotColor = Color.Yellow))
            Text(
                "×5", style = TextStyle(fontSize = 0.12f.textSp(), fontWeight = FontWeight.Black), color = Color.Black,
                modifier = Modifier.align(Alignment.TopEnd).clip(CircleShape).background(Color.Yellow).padding(horizontal = size * 0.04f),
            )
            Icon(Icons.Rounded.Star, null, tint = Color.White, modifier = Modifier.align(Alignment.TopStart).size(size * 0.14f))
        }
        "rug" -> Box(Modifier.size(size * 0.66f), contentAlignment = Alignment.Center) {
            Image(painterResource(coinImage), null, Modifier.size(size * 0.6f))
            // A dashed red rim, solid and brighter as it's about to turn.
            val piece = with(LocalDensity.current) { size.toPx() }
            Canvas(Modifier.fillMaxSize()) {
                val width = piece * (if (isWarning) 0.06f else 0.04f)
                drawCircle(
                    Color(1f, 0.2f, 0.2f), radius = this.size.minDimension / 2 - width / 2,
                    style = Stroke(width, pathEffect = if (isWarning) null else PathEffect.dashPathEffect(floatArrayOf(piece * 0.07f, piece * 0.045f))),
                )
            }
        }
        "scam", "rugPulled" -> Box(
            Modifier
                .size(size * 0.66f)
                .clip(CircleShape)
                .background(Brush.radialGradient(listOf(Color(0.95f, 0.25f, 0.25f), Color(0.45f, 0.02f, 0.05f))))
                .border(2.dp, Color.White.copy(alpha = 0.6f), CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(if (look == "rugPulled") "🪤" else "☠️", style = TextStyle(fontSize = 0.24f.textSp()))
                Text(if (look == "rugPulled") "RUG" else "SCAM", style = TextStyle(fontSize = 0.11f.textSp(), fontWeight = FontWeight.Black), color = Color.White)
            }
        }
        else -> Image(painterResource(coinImage), null, Modifier.size(size * 0.62f))
    }
}

/** What a tap or an escape left at a slot (iOS: MarkView): points float up, misses sit low. */
@Composable
private fun MarkText(mark: PumpMark, cell: Dp, reduceMotion: Boolean) {
    val age = mark.age.toFloat()
    val textScale = LocalDensity.current.fontScale
    val (scale, color) = when (mark.style) {
        "golden" -> 0.32f to Color.Yellow
        "penalty" -> 0.26f to Color(1f, 0.35f, 0.35f)
        "miss" -> 0.3f to Color.White.copy(alpha = 0.7f)
        "escaped" -> 0.15f to Color(1f, 0.55f, 0.5f)
        else -> 0.26f to Palette.gold
    }
    val offset = when (mark.style) {
        "miss" -> 0.dp
        "escaped" -> cell * 0.3f
        else -> -cell * 0.2f - (if (reduceMotion) 0.dp else cell * 0.6f * age)
    }
    Text(
        mark.text, color = color,
        style = TextStyle(fontSize = (cell.value * scale / textScale).sp, fontWeight = FontWeight.ExtraBold),
        modifier = Modifier.offset(y = offset).alpha((1f - age / 0.8f).coerceIn(0f, 1f)),
    )
}

/** The combo under the board, or a warning when one was just lost; always the same height (iOS: ComboLine). */
@Composable
private fun ComboLine(frame: PumpDumpFrame) {
    val colors = gameColors
    Box(Modifier.fillMaxWidth().height(22.dp), contentAlignment = Alignment.Center) {
        val line = frame.comboLine
        if (line != null) {
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                val tint = if (frame.comboLost) colors.loss else colors.accent
                Icon(if (frame.comboLost) Icons.Rounded.FlashOff else Icons.Rounded.Bolt, null, tint = tint, modifier = Modifier.size(18.dp))
                Text(line, style = Type.subheadline.copy(fontWeight = FontWeight.Bold), color = tint, maxLines = 1)
            }
        }
    }
}

/** What each piece is, under the board (iOS: Legend). */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun Legend() {
    FlowRow(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(14.dp, Alignment.CenterHorizontally), verticalArrangement = Arrangement.spacedBy(3.dp)) {
        LegendItem("Tap coins", Icons.Rounded.MonetizationOn, Palette.gold)
        LegendItem("Golden ×5", Icons.Rounded.Star, Color.Yellow)
        LegendItem("Avoid scams and red rims", Icons.Rounded.Dangerous, gameColors.loss)
    }
}

@Composable
private fun LegendItem(title: String, icon: androidx.compose.ui.graphics.vector.ImageVector, tint: Color) {
    Row(horizontalArrangement = Arrangement.spacedBy(5.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, tint = tint, modifier = Modifier.size(18.dp))
        Text(title, style = Type.subheadline.semibold, maxLines = 1)
    }
}
