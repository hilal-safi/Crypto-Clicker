package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.CallSplit
import androidx.compose.material.icons.automirrored.rounded.DirectionsRun
import androidx.compose.material.icons.automirrored.rounded.DirectionsWalk
import androidx.compose.material.icons.automirrored.rounded.TrendingDown
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.CardGiftcard
import androidx.compose.material.icons.rounded.Casino
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.FavoriteBorder
import androidx.compose.material.icons.rounded.GridView
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Speed
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material.icons.rounded.UnfoldLess
import androidx.compose.material.icons.rounded.WaterDrop
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.positionChanged
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.R
import com.hilalsafi.cryptoclicker.core.BrickBoss
import com.hilalsafi.cryptoclicker.core.BrickFrame
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadePlayPage
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadeStartPage
import com.hilalsafi.cryptoclicker.ui.arcade.ControlHint
import com.hilalsafi.cryptoclicker.ui.arcade.EffectsColumn
import com.hilalsafi.cryptoclicker.ui.arcade.GameIntro
import com.hilalsafi.cryptoclicker.ui.arcade.GameSession
import com.hilalsafi.cryptoclicker.ui.arcade.GameStat
import com.hilalsafi.cryptoclicker.ui.arcade.LevelTrack
import com.hilalsafi.cryptoclicker.ui.arcade.LivesColumn
import com.hilalsafi.cryptoclicker.ui.arcade.ModeCard
import com.hilalsafi.cryptoclicker.ui.arcade.PlayButton
import com.hilalsafi.cryptoclicker.ui.arcade.RoundGameButton
import com.hilalsafi.cryptoclicker.ui.arcade.ScoreBar
import com.hilalsafi.cryptoclicker.ui.arcade.StartPayNote
import com.hilalsafi.cryptoclicker.ui.arcade.TimedEffect
import com.hilalsafi.cryptoclicker.ui.arcade.arcadeTint
import com.hilalsafi.cryptoclicker.ui.arcade.grouped
import com.hilalsafi.cryptoclicker.ui.arcade.look
import com.hilalsafi.cryptoclicker.ui.arcade.rememberLooks
import com.hilalsafi.cryptoclicker.ui.design.Effects
import com.hilalsafi.cryptoclicker.ui.design.EffectsLayer
import com.hilalsafi.cryptoclicker.ui.design.FishIcon
import com.hilalsafi.cryptoclicker.ui.design.SegmentedPicker
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.rememberFeedback
import com.hilalsafi.cryptoclicker.ui.design.rememberReduceMotion
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import kotlin.math.roundToInt
import kotlin.math.sin

// Hash Smash (iOS: BrickBreakerView.swift): its start screen of levels, random walls and the
// difficulty, and the game itself.

private val red = Color(1f, 0.231f, 0.188f)
private val cyan = Color(0.196f, 0.678f, 0.902f)

/** Each row of blocks' colour, top down (iOS: BrickField.rowColors). */
private val rowColors = listOf(
    red,
    Color(1f, 0.584f, 0f), // orange
    Color(1f, 0.8f, 0f), // yellow
    Color(0.204f, 0.78f, 0.349f), // green
    Color(0f, 0.78f, 0.745f), // mint
    cyan,
    Color(0f, 0.478f, 1f), // blue
    Color(0.686f, 0.322f, 0.871f), // purple
)

/** Short hashes for the blocks to wear (iOS: BrickField.hashLabels). */
private val hashes = listOf("#3fa9", "#0c7e", "#b41d", "#9e02", "#d7c5", "#61af", "#e8b3", "#27d0")

/** A power-up's colour (iOS: PowerUp.color): a Fork, Deep Liquidity, a Gas Limit, Hash Rate, and the shrunk paddle. */
private fun powerUpColor(kind: String, loss: Color): Color = when (kind) {
    "multiBall" -> Color(1f, 0.176f, 0.333f)
    "widePaddle" -> Color(0.204f, 0.78f, 0.349f)
    "slowBall" -> cyan
    "laser" -> red
    else -> loss
}

/** A power-up's icon (iOS: PowerUp.symbol). */
private fun powerUpIcon(kind: String): ImageVector = when (kind) {
    "multiBall" -> Icons.AutoMirrored.Rounded.CallSplit
    "widePaddle" -> Icons.Rounded.WaterDrop
    "slowBall" -> Icons.Rounded.Speed
    "laser" -> Icons.Rounded.Bolt
    else -> Icons.Rounded.UnfoldLess
}

/** A difficulty's pace (iOS: GameSpeed.icon): walking for Easy, the gauge for Regular, running for Hard. */
internal fun difficultyIcon(id: String): ImageVector = when (id) {
    "easy" -> Icons.AutoMirrored.Rounded.DirectionsWalk
    "hard" -> Icons.AutoMirrored.Rounded.DirectionsRun
    else -> Icons.Rounded.Speed
}

/** What a game started further in pays (iOS: StartPay.label); nothing from the first level or wave. */
internal fun startPayNote(start: Int, slope: Double, noun: String = "level"): String? {
    if (start <= 1) return null
    val percent = (100 / (1 + slope * (start - 1))).roundToInt()
    return "From $noun $start, points pay $percent%. ${noun.replaceFirstChar { it.uppercase() }} 1 pays them all."
}

/**
 * Hash Smash's paddle in a look (iOS: Cosmetic.drawPaddle): gold, neon with a glow, or cut
 * diamond. A shrunk paddle is grey.
 */
internal fun DrawScope.drawPaddle(look: String, frame: Rect, isShrunk: Boolean = false) {
    val (fill, glow) = when (look) {
        "paddleNeon" -> listOf(Color(0.4f, 1f, 0.95f), Color(0.1f, 0.45f, 1f)) to cyan
        "paddleDiamond" -> listOf(Color.White, Color(0.72f, 0.88f, 1f), Color(0.45f, 0.62f, 0.85f)) to Color.White
        else -> listOf(Palette.gold, Palette.bitcoin) to null
    }
    val colors = if (isShrunk) listOf(Color(0.7f, 0.7f, 0.7f), Color(0.45f, 0.45f, 0.45f)) else fill
    if (glow != null && !isShrunk) {
        // A soft glow: wider, fainter bars behind the paddle.
        for (step in 3 downTo 1) {
            val spread = frame.height * 0.22f * step
            drawRoundRect(
                glow.copy(alpha = 0.14f), Offset(frame.left - spread, frame.top - spread),
                Size(frame.width + spread * 2, frame.height + spread * 2), CornerRadius(frame.height / 2 + spread),
            )
        }
    }
    val corner = CornerRadius(frame.height / 2)
    drawRoundRect(Brush.verticalGradient(colors, frame.top, frame.bottom), frame.topLeft, frame.size, corner)
    if (look == "paddleDiamond" && !isShrunk) {
        // Facets: slanted cuts across the stone.
        for (step in 1 until 6) {
            val x = frame.left + frame.width * step / 6
            drawLine(
                Color.White.copy(alpha = 0.7f), Offset(x - frame.height * 0.4f, frame.top + 1f),
                Offset(x + frame.height * 0.4f, frame.bottom - 1f), 1.dp.toPx(),
            )
        }
    } else if (look == "paddleNeon" && !isShrunk) {
        drawRoundRect(Color.White.copy(alpha = 0.8f), frame.topLeft, frame.size, corner, style = Stroke(1.dp.toPx()))
    }
}

/** One Hash Smash ball (iOS: Cosmetic.drawBall): the coin, or a glowing orb of plasma or embers. */
internal fun DrawScope.drawBall(look: String, center: Offset, radius: Float, coin: ImageBitmap) {
    fun glow(color: Color, strength: Float) {
        val outer = radius + 6.dp.toPx()
        drawCircle(
            Brush.radialGradient(
                0f to color.copy(alpha = strength * 0.55f), radius / outer to color.copy(alpha = strength * 0.55f), 1f to Color.Transparent,
                center = center, radius = outer,
            ),
            outer, center,
        )
    }
    when (look) {
        "ballPlasma", "ballEmber" -> {
            val plasma = look == "ballPlasma"
            glow(if (plasma) cyan else Color(1f, 0.584f, 0f), 0.9f)
            val colors = if (plasma) listOf(Color.White, Color(0.55f, 1f, 1f), Color(0.1f, 0.5f, 1f))
            else listOf(Color.White, Color(1f, 0.88f, 0.4f), Color(1f, 0.45f, 0.1f), Color(0.75f, 0.1f, 0.05f))
            drawCircle(Brush.radialGradient(colors, Offset(center.x - radius * 0.3f, center.y - radius * 0.3f), radius * 1.35f), radius, center)
        }
        else -> {
            glow(Palette.gold, 0.8f)
            val side = (radius * 2).roundToInt().coerceAtLeast(1)
            drawImage(
                coin, IntOffset.Zero, IntSize(coin.width, coin.height),
                IntOffset((center.x - radius).roundToInt(), (center.y - radius).roundToInt()), IntSize(side, side),
            )
        }
    }
}

/**
 * Hash Smash's start screen (iOS: BrickBreakerView): the classic levels from any level reached on
 * the track, random walls, and the difficulty, each on a card.
 */
@Composable
fun BrickBreakerStartScreen(onBack: () -> Unit, bottomPadding: Dp, play: (String) -> Unit) {
    WantViews("starts")
    val prefs = LocalPrefs.current
    val difficultyPref = remember { prefs.gameSetting("difficulty.brickBreaker", "regular") }
    val difficulty by difficultyPref.state()
    val pickedPref = remember { prefs.gameSetting("start.brickBreaker", "1") }
    val picked by pickedPref.state()
    val view by LocalGame.current.game.collectAsState()
    val start = view?.starts?.brickBreaker
    val tint = arcadeTint("brickBreaker")
    ArcadeStartPage("brickBreaker", "Hash Smash", onBack, bottomPadding) {
        if (start == null) return@ArcadeStartPage
        // The picked level, kept within those reached.
        val startLevel = (picked.toIntOrNull() ?: 1).coerceIn(1, maxOf(1, start.startLevels))
        ModeCard(tint, Icons.Rounded.GridView, "Levels", start.levels, start.levelsDetail) {
            LevelTrack(start.bestLevel, start.bossEvery, tint, FishIcon, "level", selection = startLevel, select = { pickedPref.set("$it") })
            StartPayNote(startPayNote(startLevel, start.startPaySlope))
            PlayButton("Play Level $startLevel", { play(if (startLevel > 1) "classic.$startLevel" else "classic") })
        }
        ModeCard(tint, Icons.Rounded.Casino, "Random Walls", start.random, start.randomDetail) {
            PlayButton("Play Random Walls", { play("generated") })
        }
        val index = start.difficulties.indexOfFirst { it.id == difficulty }.coerceAtLeast(0)
        ModeCard(
            tint, Icons.Rounded.Tune, "Difficulty", start.difficulties.getOrNull(index)?.name ?: "Regular",
            "The paddle's width, the ball's speed, and what a point pays.",
        ) {
            SegmentedPicker(
                start.difficulties.map { it.id }, start.difficulties.getOrNull(index)?.id ?: "regular",
                label = { id -> start.difficulties.first { it.id == id }.name }, onSelect = { difficultyPref.set(it) },
            )
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                Icon(difficultyIcon(start.difficulties.getOrNull(index)?.id ?: "regular"), null, tint = gameColors.subtext, modifier = Modifier.size(16.dp))
                Text(start.summaries.getOrElse(index) { "" }, style = Type.footnote, color = gameColors.subtext)
            }
        }
    }
}

/**
 * Hash Smash itself (iOS: BrickBreakerPlayView): drag anywhere on the field to move the paddle,
 * and lift the finger to serve. Bonus blocks drop power-ups to catch, liquidation blocks break
 * their neighbours, and the whale comes every fifth level. Lives run down the field's left, and
 * the power-ups running down its right.
 */
@Composable
fun BrickBreakerPlayScreen(mode: String, onBack: () -> Unit) {
    val game = LocalGame.current
    val prefs = LocalPrefs.current
    val difficulty by remember { prefs.gameSetting("difficulty.brickBreaker", "regular") }.state()
    val levels = if (mode == "generated") "generated" else "classic"
    val startLevel = mode.substringAfter('.', "1").toIntOrNull() ?: 1
    GameSession("brickBreaker", mapOf("levels" to levels, "start" to "$startLevel", "difficulty" to difficulty))
    val frame = game.frame.collectAsState().value?.brickBreaker
    val looks = rememberLooks()
    val feedback = rememberFeedback()
    val reduceMotion = rememberReduceMotion()
    val effects = remember { Effects() }
    val loss = gameColors.loss
    var isPaused by remember { mutableStateOf(false) }
    val isPlaying = frame?.state?.phase == "playing"
    val isRunning = isPlaying && !isPaused
    // Where the finger last put the paddle (0 to 1 across the field), sent with the next frame.
    val target = remember { DoubleArray(1) { Double.NaN } }
    fun takeTarget(): Map<String, Any?> {
        val x = target[0]
        target[0] = Double.NaN
        return if (x.isNaN()) emptyMap() else mapOf("amount" to x)
    }

    // The physics, on the display's frame clock while the game runs.
    LaunchedEffect(isRunning, frame?.state?.run) {
        if (!isRunning) return@LaunchedEffect
        var last = withFrameNanos { it }
        while (true) {
            val now = withFrameNanos { it }
            val next = game.step("frame", takeTarget() + ("seconds" to (now - last) / 1e9)) ?: break
            last = now
            if (next.brickBreaker?.state?.phase != "playing") break
        }
    }
    // Taps for blocks and the paddle, thumps for blasts and the whale, success for a power-up, an
    // error for a lost life, and confetti for blasts, new levels and beaten whales.
    var seen by remember { mutableStateOf<BrickFrame?>(null) }
    LaunchedEffect(frame) {
        val current = frame ?: return@LaunchedEffect
        val before = seen
        seen = current
        if (before == null || before.state.run != current.state.run) return@LaunchedEffect
        if (current.explosionCount > before.explosionCount) {
            current.explosions.chunked(2).forEach { spot ->
                if (spot.size == 2) effects.confetti(if (reduceMotion) 6 else 18, spot[0].toFloat(), spot[1].toFloat())
            }
        }
        if (current.level > before.level) effects.confetti(80, 0.5f, 0.35f)
        if (current.bossesDefeated > before.bossesDefeated) effects.confetti(140, 0.5f, 0.2f)
        when {
            current.lives < before.lives -> feedback.error()
            current.explosionCount > before.explosionCount || current.bossHits > before.bossHits -> feedback.heavy()
            current.powerUpsCaught > before.powerUpsCaught -> feedback.success()
            current.paddleHits > before.paddleHits -> feedback.medium()
            current.bricksBroken > before.bricksBroken -> feedback.light()
        }
    }
    fun start() {
        isPaused = false
        target[0] = Double.NaN
        game.play("start", mapOf("options" to mapOf("difficulty" to difficulty)))
    }
    val phase by rememberUpdatedState(frame?.phase ?: "over")
    val running by rememberUpdatedState(isRunning)

    ArcadePlayPage(
        game = "brickBreaker", title = frame?.title ?: "Hash Smash", state = frame?.state, isPaused = isPaused, setPaused = { isPaused = it },
        onBack = onBack, start = ::start, readyTitle = frame?.readyTitle ?: "Hash Smash", effects = null, showsControlHint = false,
        intro = { GameIntro(best = frame?.state?.best ?: 0, detail = frame?.introDetail) },
    ) {
        if (frame == null) return@ArcadePlayPage
        ScoreBar {
            GameStat("Score", grouped(frame.score))
            GameStat("Level", if (frame.isBossLevel) "${frame.level} · Whale" else "${frame.level}")
            Box(Modifier.semantics(mergeDescendants = true) { contentDescription = "${frame.bricks.size} blocks left" }) {
                GameStat("Blocks", grouped(frame.bricks.size))
            }
            Box(Modifier.weight(1f))
            RoundGameButton(if (isPaused) "Resume" else "Pause", if (isPaused) Icons.Rounded.PlayArrow else Icons.Rounded.Pause, 40.dp, enabled = isPlaying) {
                if (isPlaying) isPaused = !isPaused
            }
        }
        // The field just under the score, as tall as its width allows, with the columns beside it.
        BoxWithConstraints(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
            val column = 28.dp
            val gap = 4.dp
            val aspect = (frame.height / frame.width).toFloat()
            val fieldWidth = minOf(maxWidth - (column + gap) * 2, maxHeight / aspect)
            val fieldHeight = fieldWidth * aspect
            Row(Modifier.height(fieldHeight), horizontalArrangement = Arrangement.spacedBy(gap)) {
                Box(Modifier.width(column)) {
                    LivesColumn(frame.lives, frame.totalLives, Icons.Rounded.Favorite, Icons.Rounded.FavoriteBorder, red, "${frame.lives} lives left")
                }
                Box(
                    Modifier
                        .size(fieldWidth, fieldHeight)
                        .semantics {
                            contentDescription = "Hash Smash field: ${frame.accessibility}"
                            val middle = frame.paddle.getOrElse(0) { 0.0 } + frame.paddle.getOrElse(2) { 0.0 } / 2
                            customActions = listOf(
                                CustomAccessibilityAction("Move the paddle left") { target[0] = (middle - 0.15).coerceIn(0.0, 1.0); true },
                                CustomAccessibilityAction("Move the paddle right") { target[0] = (middle + 0.15).coerceIn(0.0, 1.0); true },
                                CustomAccessibilityAction("Launch") {
                                    if (running && phase == "serving") game.play("launch")
                                    true
                                },
                            )
                        }
                        .pointerInput(Unit) {
                            awaitEachGesture {
                                val down = awaitFirstDown(requireUnconsumed = false)
                                // Only a drag that began on a waiting ball serves it, so a new
                                // ball never flies off by surprise.
                                val beganServing = phase == "serving"
                                var x = down.position.x
                                if (running) target[0] = (x / size.width).toDouble()
                                while (true) {
                                    val event = awaitPointerEvent()
                                    val change = event.changes.firstOrNull { it.id == down.id } ?: break
                                    x = change.position.x
                                    if (running && change.positionChanged()) target[0] = (x / size.width).toDouble()
                                    change.consume()
                                    if (!change.pressed) break
                                }
                                if (running && beganServing && phase == "serving") {
                                    target[0] = Double.NaN
                                    game.play("launch", mapOf("amount" to (x / size.width).toDouble()))
                                }
                            }
                        },
                ) {
                    BrickField(frame, looks.look("paddle"), looks.look("ball"), reduceMotion, loss, Modifier.fillMaxSize())
                    EffectsLayer(effects, Modifier.matchParentSize())
                }
                Box(Modifier.width(column).fillMaxHeight()) {
                    EffectsColumn(
                        frame.effects.map { effect ->
                            TimedEffect(effect.id, powerUpIcon(effect.id), powerUpColor(effect.id, loss), effect.name, effect.share?.toFloat(), effect.label)
                        },
                    )
                }
            }
        }
        ControlHint(
            if (frame.phase == "serving") "Drag to move, lift your finger to launch" else "Drag anywhere to move the paddle",
            Modifier.align(Alignment.CenterHorizontally),
        )
    }
}

/**
 * The field (iOS: BrickField): the blocks with their hashes, the whale and its dumps, falling
 * power-ups, laser bolts, the paddle and the balls.
 */
@Composable
private fun BrickField(frame: BrickFrame, paddleLook: String, ballLook: String, reduceMotion: Boolean, loss: Color, modifier: Modifier) {
    val coin = ImageBitmap.imageResource(R.drawable.coin_small)
    val measurer = rememberTextMeasurer(cacheSize = 16)
    val gift = rememberVectorPainter(Icons.Rounded.CardGiftcard)
    val crash = rememberVectorPainter(Icons.AutoMirrored.Rounded.TrendingDown)
    val capsuleIcons = listOf("multiBall", "widePaddle", "slowBall", "laser").associateWith { rememberVectorPainter(powerUpIcon(it)) }
    // The field's dark glass and its rim.
    val shape = RoundedCornerShape(16.dp)
    Canvas(modifier.background(Color(0.06f, 0.06f, 0.12f).copy(alpha = 0.9f), shape).border(1.dp, Color.White.copy(alpha = 0.15f), shape)) {
        val scale = size.width / frame.width.toFloat()
        val time = System.nanoTime() / 1e9
        fun rect(x: Double, y: Double, width: Double, height: Double) =
            Rect(Offset(x.toFloat() * scale, y.toFloat() * scale), Size(width.toFloat() * scale, height.toFloat() * scale))

        val hashStyle = TextStyle(
            fontSize = maxOf(6.dp.toPx(), 0.045f * scale * 0.5f).toSp(), fontWeight = FontWeight.Black,
            fontFamily = FontFamily.Monospace, color = Color.Black.copy(alpha = 0.4f),
        )
        val labels = hashes.map { measurer.measure(it, hashStyle) }
        for (brick in frame.bricks) {
            val spot = rect(brick.x, brick.y, brick.width, brick.height)
            val corner = CornerRadius(spot.height * 0.3f)
            when (brick.kind) {
                "explosive" -> {
                    drawRoundRect(
                        Brush.verticalGradient(listOf(Color(0.95f, 0.25f, 0.3f), Color(0.45f, 0.02f, 0.08f)), spot.top, spot.bottom),
                        spot.topLeft, spot.size, corner,
                    )
                    drawIcon(crash, Rect(spot.left + spot.width * 0.34f, spot.top + spot.height * 0.12f, spot.right - spot.width * 0.34f, spot.bottom - spot.height * 0.12f))
                }
                "bonus" -> {
                    val pulse = if (reduceMotion) 0.8f else (0.65 + 0.35 * (sin(time * 5) + 1) / 2).toFloat()
                    drawRoundRect(
                        Brush.verticalGradient(listOf(Color(0.6f, 0.9f, 1f).copy(alpha = pulse), Color(0.2f, 0.4f, 0.95f)), spot.top, spot.bottom),
                        spot.topLeft, spot.size, corner,
                    )
                    drawIcon(gift, Rect(spot.left + spot.width * 0.36f, spot.top + spot.height * 0.12f, spot.right - spot.width * 0.36f, spot.bottom - spot.height * 0.12f))
                }
                else -> {
                    val color = rowColors[brick.row.mod(rowColors.size)]
                    drawRoundRect(Brush.verticalGradient(listOf(lerp(color, Color.White, 0.25f), color), spot.top, spot.bottom), spot.topLeft, spot.size, corner)
                    if (brick.kind == "armored") {
                        // Steel plating: one band per hit left.
                        val rim = Color(0.9f, 0.9f, 0.9f)
                        drawRoundRect(rim, spot.topLeft + Offset(1f, 1f), Size(spot.width - 2f, spot.height - 2f), corner, style = Stroke(2.5.dp.toPx()))
                        for (band in 1 until maxOf(1, brick.hitsLeft)) {
                            val x = spot.left + spot.width * band / brick.hitsLeft
                            drawLine(rim.copy(alpha = 0.8f), Offset(x, spot.top + 2.dp.toPx()), Offset(x, spot.bottom - 2.dp.toPx()), 2.dp.toPx())
                        }
                    }
                    val label = labels[brick.id.mod(labels.size)]
                    drawText(label, topLeft = Offset(spot.center.x - label.size.width / 2f, spot.center.y - label.size.height / 2f))
                }
            }
        }
        frame.boss?.let { drawWhale(it, rect(it.x, it.y, it.width, it.height), time, reduceMotion) }
        for (capsule in frame.capsules) {
            val spot = rect(capsule.x - 0.045, capsule.y - 0.0175, 0.09, 0.035)
            val corner = CornerRadius(spot.height / 2)
            drawRoundRect(powerUpColor(capsule.kind, loss), spot.topLeft, spot.size, corner)
            drawRoundRect(Color.White.copy(alpha = 0.9f), spot.topLeft, spot.size, corner, style = Stroke(1.5.dp.toPx()))
            capsuleIcons[capsule.kind]?.let { icon ->
                drawIcon(icon, Rect(spot.left + spot.width * 0.3f, spot.top + spot.height * 0.12f, spot.right - spot.width * 0.3f, spot.bottom - spot.height * 0.12f))
            }
        }
        for (index in 0 until frame.bolts.size / 2) {
            val start = Offset(frame.bolts[index * 2].toFloat() * scale, frame.bolts[index * 2 + 1].toFloat() * scale)
            drawLine(red, start, start + Offset(0f, 14.dp.toPx()), 3.dp.toPx())
        }
        for (index in 0 until frame.debris.size / 2) {
            // A dump: a red candle falling, wick and all.
            val center = Offset(frame.debris[index * 2].toFloat() * scale, frame.debris[index * 2 + 1].toFloat() * scale)
            val radius = 0.02f * scale
            drawLine(loss, Offset(center.x, center.y - radius * 1.5f), Offset(center.x, center.y + radius * 1.5f), maxOf(1f, radius * 0.25f))
            drawRoundRect(loss, Offset(center.x - radius * 0.7f, center.y - radius), Size(radius * 1.4f, radius * 2), CornerRadius(radius * 0.2f))
        }
        if (frame.paddle.size == 4) {
            val paddle = rect(frame.paddle[0], frame.paddle[1], frame.paddle[2], frame.paddle[3])
            drawPaddle(paddleLook, paddle, frame.isShrunk)
            if (frame.laser) {
                // Two cannons where the bolts come from.
                for (x in listOf(paddle.center.x - paddle.width * 0.4f, paddle.center.x + paddle.width * 0.4f)) {
                    drawRoundRect(red, Offset(x - 3.dp.toPx(), paddle.top - 6.dp.toPx()), Size(6.dp.toPx(), 8.dp.toPx()), CornerRadius(2.dp.toPx()))
                }
            }
        }
        val radius = frame.ballRadius.toFloat() * scale * 1.25f
        for (index in 0 until frame.balls.size / 2) {
            drawBall(ballLook, Offset(frame.balls[index * 2].toFloat() * scale, frame.balls[index * 2 + 1].toFloat() * scale), radius, coin)
        }
    }
}

/** A white icon in a rectangle, kept square in its middle. */
private fun DrawScope.drawIcon(icon: Painter, frame: Rect) {
    val side = minOf(frame.width, frame.height)
    if (side <= 0f) return
    translate(frame.center.x - side / 2, frame.center.y - side / 2) {
        with(icon) { draw(Size(side, side), colorFilter = ColorFilter.tint(Color.White)) }
    }
}

/** Hash Smash's whale (iOS: BrickField.drawWhale): swimming along the top, spouting, with its health bar. */
private fun DrawScope.drawWhale(boss: BrickBoss, frame: Rect, time: Double, reduceMotion: Boolean) {
    val body = Rect(Offset(frame.left, frame.top + frame.height * 0.12f), Size(frame.width * 0.84f, frame.height * 0.82f))
    val blue = listOf(Color(0.3f, 0.55f, 0.95f), Color(0.08f, 0.2f, 0.55f))
    // The tail, at the back (the right).
    val tail = Path().apply {
        moveTo(body.right - body.width * 0.06f, body.center.y)
        lineTo(frame.right, frame.top + frame.height * 0.08f)
        lineTo(frame.right - frame.width * 0.05f, body.center.y)
        lineTo(frame.right, frame.bottom - frame.height * 0.08f)
        close()
    }
    drawPath(tail, Brush.verticalGradient(blue, frame.top, frame.bottom))
    drawOval(Brush.verticalGradient(blue, body.top, body.bottom), body.topLeft, body.size)
    // A paler belly, and an eye toward the front.
    drawOval(
        Color(0.75f, 0.86f, 1f).copy(alpha = 0.7f), Offset(body.left + body.width * 0.12f, body.center.y + body.height * 0.08f),
        Size(body.width * 0.62f, body.height * 0.36f),
    )
    val eye = Offset(body.left + body.width * 0.2f, body.top + body.height * 0.34f)
    drawCircle(Color.White, 4.dp.toPx(), eye)
    drawCircle(Color.Black, 2.dp.toPx(), eye + Offset(0f, 0.5.dp.toPx()))
    // The spout, swaying.
    val sway = if (reduceMotion) 0f else (sin(time * 4) * 3).toFloat().dp.toPx()
    val spoutX = body.left + body.width * 0.35f
    for (offset in listOf(-6f, 0f, 6f)) {
        // A quadratic curve (from the blowhole, bending toward the control point), as a cubic.
        val from = Offset(spoutX, body.top + 2.dp.toPx())
        val control = Offset(spoutX + (offset * 0.4f).dp.toPx(), frame.top)
        val to = Offset(spoutX + (offset * 1.6f).dp.toPx() + sway, frame.top - 6.dp.toPx())
        val first = from + (control - from) * (2f / 3f)
        val second = to + (control - to) * (2f / 3f)
        val jet = Path().apply {
            moveTo(from.x, from.y)
            cubicTo(first.x, first.y, second.x, second.y, to.x, to.y)
        }
        drawPath(jet, cyan.copy(alpha = 0.8f), style = Stroke(2.dp.toPx(), cap = StrokeCap.Round))
    }
    // Its health.
    val bar = Rect(Offset(frame.left, frame.top - 9.dp.toPx()), Size(frame.width, 5.dp.toPx()))
    val corner = CornerRadius(2.5.dp.toPx())
    drawRoundRect(Color.White.copy(alpha = 0.25f), bar.topLeft, bar.size, corner)
    val share = boss.hitsLeft.toFloat() / maxOf(1, boss.maxHits)
    drawRoundRect(if (share > 0.3f) Color(0.204f, 0.78f, 0.349f) else red, bar.topLeft, Size(bar.width * share, bar.height), corner)
}
