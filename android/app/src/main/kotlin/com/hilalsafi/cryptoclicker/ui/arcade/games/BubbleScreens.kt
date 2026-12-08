package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.TrendingDown
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.LocalFireDepartment
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material.icons.rounded.Waves
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.core.BubbleFrame
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadePlayPage
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadeStartPage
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
import com.hilalsafi.cryptoclicker.ui.design.EffectsLayer
import com.hilalsafi.cryptoclicker.ui.design.SegmentedPicker
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.digits
import com.hilalsafi.cryptoclicker.ui.design.heavy
import com.hilalsafi.cryptoclicker.ui.design.rememberFeedback
import com.hilalsafi.cryptoclicker.ui.design.rememberReduceMotion
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import kotlinx.coroutines.delay
import kotlin.math.atan2
import kotlin.math.hypot

// Bubble Market (iOS: BubbleBlasterView.swift): its start screen of Waves, Flash Market, Today's
// Market and the settings, and the game itself.

/** A bubble colour, 1 to 6 (iOS: Theme.bubble). */
internal fun bubbleColor(color: Int): Color = when (color) {
    1 -> Color(0.96f, 0.26f, 0.30f)
    2 -> Color(1f, 0.80f, 0.15f)
    3 -> Color(0.25f, 0.80f, 0.40f)
    4 -> Color(0.25f, 0.55f, 1f)
    5 -> Color(0.70f, 0.35f, 0.95f)
    else -> Color(1f, 0.55f, 0.15f)
}

/** Bubble Market's bubbles are tokens, each colour with its sign (iOS: BubbleField.tokenSigns). */
private val tokenSigns = listOf("✕", "Ð", "₮", "₳", "Ξ", "₿")

/** A bubble of [base] colour in a finish (iOS: Cosmetic.drawBubble): glossy, a neon ring, or soft pearl. */
internal fun DrawScope.drawBubbleFinish(finish: String, base: Color, center: Offset, radius: Float) {
    val highlight = Offset(center.x - radius * 0.35f, center.y - radius * 0.35f)
    when (finish) {
        "bubblesNeon" -> {
            drawCircle(lerp(base, Color.Black, 0.72f), radius, center)
            val ring = maxOf(1.5f, radius * 0.18f)
            drawCircle(base.copy(alpha = 0.35f), radius * 0.9f, center, style = Stroke(ring * 2.4f))
            drawCircle(lerp(base, Color.White, 0.2f), radius * 0.9f, center, style = Stroke(ring))
        }
        "bubblesPearl" -> {
            drawCircle(
                Brush.radialGradient(listOf(Color.White, lerp(base, Color.White, 0.62f), lerp(base, Color.White, 0.3f)), highlight, radius * 1.6f),
                radius, center,
            )
            drawCircle(Color.White.copy(alpha = 0.55f), radius, center, style = Stroke(maxOf(1f, radius * 0.06f)))
        }
        else -> drawCircle(
            Brush.radialGradient(listOf(lerp(base, Color.White, 0.55f), base, lerp(base, Color.Black, 0.25f)), highlight, radius * 1.5f),
            radius, center,
        )
    }
}

/** A white icon fitted in the middle of [frame]. */
private fun DrawScope.drawWhiteIcon(icon: Painter, frame: Rect) {
    val side = minOf(frame.width, frame.height)
    if (side <= 0f) return
    translate(frame.center.x - side / 2, frame.center.y - side / 2) {
        with(icon) { draw(Size(side, side), colorFilter = ColorFilter.tint(Color.White)) }
    }
}

/** Text centred on [at]. */
private fun DrawScope.drawCentered(measurer: TextMeasurer, text: String, style: TextStyle, at: Offset) {
    val layout = measurer.measure(text, style)
    drawText(layout, topLeft = Offset(at.x - layout.size.width / 2f, at.y - layout.size.height / 2f))
}

/**
 * A Stablecoin, a Flash Crash or a blue chip (iOS: BubbleSpecialBadge), for the streak line and the
 * rules sheet.
 */
@Composable
internal fun BubbleSpecialBadge(look: String, size: Dp) {
    val measurer = rememberTextMeasurer()
    val crash = rememberVectorPainter(Icons.AutoMirrored.Rounded.TrendingDown)
    val star = rememberVectorPainter(Icons.Rounded.Star)
    val gain = gameColors.gain
    Canvas(Modifier.size(size)) {
        val radius = this.size.minDimension / 2
        val highlight = Offset(center.x - radius * 0.3f, center.y - radius * 0.3f)
        when (look) {
            "rainbow" -> {
                drawCircle(Brush.radialGradient(listOf(Color.White, Color(0.72f, 0.72f, 0.72f)), highlight, radius * 1.4f), radius, center)
                drawCentered(measurer, "$", TextStyle(fontSize = (radius * 1.1f).toSp(), fontWeight = FontWeight.Black, color = gain), center)
            }
            "bomb" -> {
                drawCircle(Brush.radialGradient(listOf(Color(0.75f, 0.15f, 0.2f), Color(0.3f, 0.02f, 0.06f)), highlight, radius * 1.4f), radius, center)
                drawWhiteIcon(crash, Rect(center, radius * 0.4f))
            }
            else -> {
                drawCircle(Brush.radialGradient(listOf(lerp(bubbleColor(4), Color.White, 0.55f), bubbleColor(4)), highlight, radius * 1.4f), radius, center)
                val ring = maxOf(1.5.dp.toPx(), radius * 0.16f)
                drawCircle(Color.White, radius - ring / 2, center, style = Stroke(ring))
                drawWhiteIcon(star, Rect(center, radius * 0.4f))
            }
        }
        // A highlight, so it reads as a bubble.
        drawCircle(
            Brush.radialGradient(listOf(Color.White.copy(alpha = 0.45f), Color.Transparent), Offset(center.x - radius * 0.36f, center.y - radius * 0.4f), radius * 0.7f),
            radius, center,
        )
    }
}

/** The rules sheet's picture for a Bubble Market item, or `null` for one without. */
internal fun bubbleGuideLook(itemId: String): String? = when (itemId) {
    "bubble.rainbow" -> "rainbow"
    "bubble.bomb" -> "bomb"
    "bubble.bonus" -> "gold"
    else -> null
}

/**
 * Bubble Market's start screen (iOS: BubbleBlasterView): Waves, Flash Market, Today's Market and
 * the settings (the shots' speed and the aiming guide), each on a card.
 */
@Composable
fun BubbleStartScreen(onBack: () -> Unit, bottomPadding: Dp, play: (String) -> Unit) {
    WantViews("starts")
    val prefs = LocalPrefs.current
    val speedPref = remember { prefs.gameSetting("speed.bubbleBlaster", "normal") }
    val speed by speedPref.state()
    val aimPref = remember { prefs.gameSetting("bubble.aim", "full") }
    val aim by aimPref.state()
    val view by LocalGame.current.game.collectAsState()
    val start = view?.starts?.bubbleBlaster
    val tint = arcadeTint("bubbleBlaster")
    ArcadeStartPage("bubbleBlaster", "Bubble Market", onBack, bottomPadding) {
        if (start == null) return@ArcadeStartPage
        ModeCard(tint, Icons.Rounded.Waves, "Waves", start.waves, start.wavesDetail) {
            PlayButton("Play Waves", { play("waves") })
        }
        ModeCard(tint, Icons.Rounded.Bolt, "Flash Market", start.flash, start.flashDetail) {
            PlayButton("Play Flash Market", { play("flash") })
        }
        ModeCard(tint, Icons.Rounded.CalendarMonth, "Today's Market", start.todays, start.todaysDetail) {
            PlayButton("Play Today's Market", { play("todays") })
        }
        val speedName = start.speeds.firstOrNull { it.id == speed }?.name ?: "Normal"
        val aimName = start.aims.firstOrNull { it.id == aim }?.name ?: "Full path"
        ModeCard(
            tint, Icons.Rounded.Tune, "Settings", "$speedName shots · $aimName",
            "How fast shots fly, and how much of their path the guide shows. Neither changes what a point pays.",
        ) {
            SegmentedPicker(start.speeds.map { it.id }, speed, label = { id -> start.speeds.first { it.id == id }.name }, onSelect = { speedPref.set(it) })
            SegmentedPicker(start.aims.map { it.id }, aim, label = { id -> start.aims.first { it.id == id }.name }, onSelect = { aimPref.set(it) })
        }
    }
}

/**
 * Bubble Market itself (iOS: BubblePlayView), with token bubbles and a crash line: drag on the
 * field to aim (a guide shows the path and a ring where the bubble will stick, or only the first
 * bounce with the short guide), and lift to fire. Tap the loaded bubble or the next one to swap
 * them. Waves and Today's Market bring rows with misses; Flash Market brings them on its clock.
 */
@Composable
fun BubblePlayScreen(mode: String, onBack: () -> Unit) {
    val game = LocalGame.current
    val prefs = LocalPrefs.current
    val speed by remember { prefs.gameSetting("speed.bubbleBlaster", "normal") }.state()
    val aimGuide by remember { prefs.gameSetting("bubble.aim", "full") }.state()
    GameSession("bubbleBlaster", mapOf("mode" to mode, "speed" to speed, "aim" to aimGuide))
    val frame = game.frame.collectAsState().value?.bubbleBlaster
    val looks = rememberLooks()
    val feedback = rememberFeedback()
    val reduceMotion = rememberReduceMotion()
    val effects = remember { Effects() }
    var isPaused by remember { mutableStateOf(false) }
    val isPlaying = frame?.state?.phase == "playing"
    val isRunning = isPlaying && !isPaused
    var banner by remember { mutableStateOf<Pair<Int, String>?>(null) }
    var blast by remember { mutableIntStateOf(0) }
    // The aim the finger last asked for, sent to the game once a frame while it aims.
    var aiming by remember { mutableStateOf(false) }
    val pendingAim = remember { DoubleArray(1) { Double.NaN } }

    // Waves only need frames while a shot flies; Flash Market's clock always runs.
    val needsClock = isRunning && (frame?.mode == "flash" || frame?.shot != null)
    LaunchedEffect(needsClock, frame?.state?.run) {
        if (!needsClock) return@LaunchedEffect
        var last = withFrameNanos { it }
        while (true) {
            val now = withFrameNanos { it }
            val next = game.step("frame", mapOf("seconds" to (now - last) / 1e9))?.bubbleBlaster ?: break
            last = now
            if (next.state.phase != "playing" || (next.mode != "flash" && next.shot == null)) break
        }
    }
    LaunchedEffect(aiming) {
        if (!aiming) return@LaunchedEffect
        while (true) {
            withFrameNanos { }
            val angle = pendingAim[0]
            if (!angle.isNaN()) {
                pendingAim[0] = Double.NaN
                game.step("aim", mapOf("amount" to angle))
            }
        }
    }
    // A tap for each shot, success for a clear, a thump for a Flash Crash; pops for what cleared,
    // banners for specials and new waves, and confetti for a new wave.
    var seen by remember { mutableStateOf<BubbleFrame?>(null) }
    LaunchedEffect(frame) {
        val current = frame ?: return@LaunchedEffect
        val before = seen
        seen = current
        if (before == null || before.state.run != current.state.run) return@LaunchedEffect
        if (current.clears > before.clears) {
            for (bubble in current.cleared) {
                val x = (bubble.x / current.width).toFloat()
                val y = (bubble.y / current.height).toFloat()
                effects.pop(bubbleColor(bubble.color), x, y)
                if (bubble.isBonus) effects.coinFountain(6, x, y)
            }
            if (current.bomb != null) {
                blast = current.clears
                feedback.heavy()
            } else {
                feedback.success()
            }
        } else if (current.shots > before.shots) {
            feedback.light()
        }
        if (current.specialsEarned > before.specialsEarned && current.lastEarned != null) {
            banner = ((banner?.first ?: 0) + 1) to "${current.lastEarned} earned!"
        }
        if (current.wave > before.wave) {
            effects.confetti(90, 0.5f, 0.3f)
            banner = ((banner?.first ?: 0) + 1) to "Wave ${current.wave}!"
        }
    }
    LaunchedEffect(banner?.first) {
        if (banner == null) return@LaunchedEffect
        delay(1100)
        banner = null
    }
    fun start() {
        isPaused = false
        banner = null
        blast = 0
        aiming = false
        game.play("start", mapOf("options" to mapOf("speed" to speed)))
    }
    val running by rememberUpdatedState(isRunning)
    val latest by rememberUpdatedState(frame)

    ArcadePlayPage(
        game = "bubbleBlaster", title = frame?.title ?: "Bubble Market", state = frame?.state, isPaused = isPaused, setPaused = { isPaused = it },
        onBack = onBack, start = ::start, readyTitle = frame?.title ?: "Bubble Market",
        intro = { GameIntro(best = frame?.state?.best ?: 0, detail = frame?.introDetail) },
    ) {
        if (frame == null) return@ArcadePlayPage
        ScoreBar {
            GameStat("Score", grouped(frame.score))
            if (frame.mode == "flash") {
                Column(Modifier.semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(1.dp)) {
                    Text("TIME", style = Type.footnote.heavy, color = gameColors.accent, maxLines = 1)
                    Text(frame.timeLeft, style = Type.headline.digits, color = if (frame.timeLow) gameColors.loss else gameColors.text, maxLines = 1)
                }
                GameStat("Row in", frame.rowIn)
            } else {
                GameStat("Wave", "${frame.wave}")
                GameStat("New row in", "${frame.newRowIn}")
            }
            Box(Modifier.weight(1f))
            RoundGameButton(if (isPaused) "Resume" else "Pause", if (isPaused) Icons.Rounded.PlayArrow else Icons.Rounded.Pause, 40.dp, enabled = isPlaying) {
                if (isPlaying) isPaused = !isPaused
            }
        }
        StreakLine(frame)
        BoxWithConstraints(Modifier.weight(1f).fillMaxWidth(), contentAlignment = Alignment.Center) {
            val aspect = (frame.width / frame.height).toFloat()
            val fieldWidth = minOf(maxWidth, maxHeight * aspect)
            Box(
                Modifier
                    .size(fieldWidth, fieldWidth / aspect)
                    .semantics { contentDescription = "Bubble market: ${frame.accessibility}" }
                    .pointerInput(Unit) {
                        // Drag to aim and lift to fire. A tap on the loaded or the next bubble swaps
                        // them; any other tap does nothing, so a stray touch never wastes a shot.
                        awaitEachGesture {
                            val down = awaitFirstDown(requireUnconsumed = false)
                            val origin = down.position
                            var last = origin
                            var moved = false
                            fun angle(at: Offset): Double {
                                val now = latest ?: return Math.PI / 2
                                val scale = size.width / now.width
                                return atan2(now.launcher[1] - at.y / scale, at.x / scale - now.launcher[0])
                            }
                            while (true) {
                                val event = awaitPointerEvent()
                                val change = event.changes.firstOrNull { it.id == down.id } ?: break
                                last = change.position
                                if (!moved && hypot(last.x - origin.x, last.y - origin.y) > 10.dp.toPx()) moved = true
                                if (moved && running && latest?.shot == null) {
                                    pendingAim[0] = angle(last)
                                    aiming = true
                                }
                                change.consume()
                                if (!change.pressed) break
                            }
                            val wasAiming = aiming
                            aiming = false
                            pendingAim[0] = Double.NaN
                            val now = latest
                            if (!running || now == null || now.shot != null) {
                                if (wasAiming) game.play("aim")
                                return@awaitEachGesture
                            }
                            if (moved) {
                                game.play("fire", mapOf("amount" to angle(last)))
                            } else {
                                val scale = size.width / now.width
                                val tapX = last.x / scale
                                val tapY = last.y / scale
                                val onLauncher = hypot(tapX - now.launcher[0], tapY - now.launcher[1]) < 1.3
                                val onNext = hypot(tapX - now.nextSpot[0], tapY - now.nextSpot[1]) < 1.0
                                if (onLauncher || onNext) game.play("swap")
                            }
                        }
                    },
            ) {
                BubbleField(frame, looks.look("bubbles"), looks.look("bubbleBoard"), Modifier.fillMaxSize())
                BlastRing(frame, blast, reduceMotion)
                EffectsLayer(effects, Modifier.matchParentSize())
                BubbleBanner(banner, reduceMotion, Modifier.align(Alignment.TopCenter))
            }
        }
    }
}

/** The streak, what the next pop is worth, and the special it's working toward (iOS: StreakLine). */
@Composable
private fun StreakLine(frame: BubbleFrame) {
    val colors = gameColors
    Row(
        Modifier.fillMaxWidth().padding(horizontal = 6.dp).semantics(mergeDescendants = true) {},
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Icon(Icons.Rounded.LocalFireDepartment, null, tint = if (frame.streak > 0) systemOrange else colors.subtext, modifier = Modifier.size(16.dp))
        Text(
            if (frame.streak > 0) "Streak ${frame.streak} · next ×${frame.nextMultiplier}" else "Pop in a row for a streak",
            style = Type.subheadline.semibold.digits, maxLines = 1, modifier = Modifier.weight(1f),
        )
        BubbleSpecialBadge(frame.nextSpecialEarned, 18.dp)
        Text("${frame.nextSpecialName} in ${frame.shotsToSpecial}", style = Type.subheadline.semibold.digits, maxLines = 1)
    }
}

/** A banner for a special earned or a new wave, at the top of the field. */
@Composable
private fun BubbleBanner(banner: Pair<Int, String>?, reduceMotion: Boolean, modifier: Modifier = Modifier) {
    AnimatedContent(
        targetState = banner, modifier = modifier, label = "banner",
        transitionSpec = {
            if (reduceMotion) fadeIn() togetherWith fadeOut()
            else (fadeIn() + scaleIn(initialScale = 0.6f)) togetherWith (fadeOut() + scaleOut(targetScale = 0.6f))
        },
    ) { shown ->
        if (shown == null) {
            Box(Modifier)
        } else {
            Text(
                shown.second, modifier = Modifier.padding(top = 24.dp), color = Palette.gold,
                style = Type.title2.heavy.copy(shadow = Shadow(Color.Black.copy(alpha = 0.7f), blurRadius = 6f)),
            )
        }
    }
}

/** A Flash Crash's shock wave (iOS: BlastRing): a ring that grows to the blast's reach and fades. */
@Composable
private fun BlastRing(frame: BubbleFrame, blast: Int, reduceMotion: Boolean) {
    val progress = remember { Animatable(1f) }
    val bomb = frame.bomb
    LaunchedEffect(blast) {
        if (blast == 0) return@LaunchedEffect
        progress.snapTo(0f)
        progress.animateTo(1f, tween(550, easing = FastOutSlowInEasing))
    }
    if (blast == 0 || bomb == null || bomb.size < 2 || progress.value >= 1f) return
    val color = gameColors.loss
    Canvas(Modifier.fillMaxSize()) {
        val scale = size.width / frame.width.toFloat()
        val reach = ((frame.bombRadius * 2 + 1) * scale / 2).toFloat() * if (reduceMotion) 1f else 0.2f + 0.8f * progress.value
        val center = Offset(bomb[0].toFloat() * scale, bomb[1].toFloat() * scale)
        val alpha = 1f - progress.value
        drawCircle(lerp(color, Color(1f, 0.8f, 0f), 0.5f).copy(alpha = 0.25f * alpha), reach, center)
        drawCircle(color.copy(alpha = alpha), reach - 3.dp.toPx(), center, style = Stroke(6.dp.toPx()))
    }
}

/**
 * The field (iOS: BubbleField): the board, a faint chart drifting down, the crash line, the
 * bubbles, the aiming guide, the bubble in flight or loaded in the launcher, and the next one.
 */
@Composable
private fun BubbleField(frame: BubbleFrame, finish: String, boardLook: String, modifier: Modifier) {
    val measurer = rememberTextMeasurer(cacheSize = 16)
    val crash = rememberVectorPainter(Icons.AutoMirrored.Rounded.TrendingDown)
    val star = rememberVectorPainter(Icons.Rounded.Star)
    val gain = gameColors.gain
    val board = Looks.boardLook(boardLook)
    val signColor = if (finish == "bubblesPearl") Color.Black.copy(alpha = 0.55f) else Color.White.copy(alpha = 0.9f)
    Canvas(modifier.boardBackdrop(board, 16.dp)) {
        val scale = size.width / frame.width.toFloat()
        fun point(x: Double, y: Double) = Offset(x.toFloat() * scale, y.toFloat() * scale)
        // A faint price chart behind the market, drifting down toward the crash line.
        val chart = listOf(0.18f, 0.26f, 0.2f, 0.34f, 0.3f, 0.42f, 0.38f, 0.5f, 0.46f, 0.58f, 0.55f, 0.66f)
        val line = Path().apply {
            chart.forEachIndexed { index, share ->
                val x = size.width * index / (chart.size - 1)
                if (index == 0) moveTo(x, size.height * share) else lineTo(x, size.height * share)
            }
        }
        drawPath(line, systemCyan.copy(alpha = 0.08f), style = Stroke(3.dp.toPx(), join = StrokeJoin.Round))
        // The crash line bubbles must not cross.
        val crashY = frame.crashY.toFloat() * scale
        drawLine(
            systemRed.copy(alpha = 0.55f), Offset(0f, crashY), Offset(size.width, crashY), 2.dp.toPx(),
            pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 6.dp.toPx())),
        )
        val label = measurer.measure(
            "CRASH LINE", TextStyle(fontSize = maxOf(8.dp.toPx(), scale * 0.26f).toSp(), fontWeight = FontWeight.Black, color = systemRed.copy(alpha = 0.8f)),
        )
        drawText(label, topLeft = Offset(size.width - 6.dp.toPx() - label.size.width, crashY + 3.dp.toPx()))

        fun bubble(color: Int, center: Offset, diameter: Float = 0.96f, special: String? = null, isBonus: Boolean = false) {
            val radius = diameter / 2 * scale
            val highlight = Offset(center.x - radius * 0.35f, center.y - radius * 0.35f)
            when (special) {
                "rainbow" -> {
                    // A Stablecoin: silver, with a dollar sign.
                    drawCircle(Brush.radialGradient(listOf(Color.White, Color(0.75f, 0.75f, 0.75f), Color(0.5f, 0.5f, 0.5f)), highlight, radius * 1.5f), radius, center)
                    drawCentered(measurer, "$", TextStyle(fontSize = (radius * 0.95f).toSp(), fontWeight = FontWeight.Black, color = gain), center + Offset(0f, radius * 0.04f))
                }
                "bomb" -> {
                    // A Flash Crash: deep red, with a falling chart.
                    drawCircle(Brush.radialGradient(listOf(Color(0.8f, 0.2f, 0.25f), Color(0.35f, 0.02f, 0.06f)), highlight, radius * 1.5f), radius, center)
                    drawWhiteIcon(crash, Rect(center.x - radius * 0.58f, center.y - radius * 0.55f, center.x + radius * 0.58f, center.y + radius * 0.55f))
                }
                else -> {
                    drawBubbleFinish(finish, bubbleColor(color), center, radius)
                    if (isBonus) {
                        drawCircle(Color.White, radius - 1.2f, center, style = Stroke(maxOf(2f, radius * 0.16f)))
                        drawWhiteIcon(star, Rect(center.x - radius * 0.45f, center.y - radius * 0.5f, center.x + radius * 0.45f, center.y + radius * 0.5f))
                    } else {
                        val sign = tokenSigns[(maxOf(1, color) - 1) % tokenSigns.size]
                        drawCentered(measurer, sign, TextStyle(fontSize = (radius * 0.95f).toSp(), fontWeight = FontWeight.Black, color = signColor), center + Offset(0f, radius * 0.04f))
                    }
                }
            }
        }

        for (cell in frame.bubbles) bubble(cell.color, point(cell.x, cell.y), isBonus = cell.isBonus)
        // The aiming guide: dotted along the path, with a ring where the bubble will stick.
        if (frame.guide.size >= 4) {
            val path = Path().apply {
                moveTo(frame.guide[0].toFloat() * scale, frame.guide[1].toFloat() * scale)
                for (index in 1 until frame.guide.size / 2) lineTo(frame.guide[index * 2].toFloat() * scale, frame.guide[index * 2 + 1].toFloat() * scale)
            }
            drawPath(
                path, Color.White.copy(alpha = 0.75f),
                style = Stroke(3.dp.toPx(), cap = StrokeCap.Round, pathEffect = PathEffect.dashPathEffect(floatArrayOf(2.dp.toPx(), 9.dp.toPx()))),
            )
        }
        frame.landing?.takeIf { it.size == 2 }?.let { spot ->
            val middle = point(spot[0], spot[1])
            val radius = 0.46f * scale
            drawCircle(Color.White.copy(alpha = 0.12f), radius, middle)
            drawCircle(
                Color.White.copy(alpha = 0.8f), radius, middle,
                style = Stroke(2.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 4.dp.toPx()))),
            )
        }
        val shot = frame.shot
        if (shot != null) {
            bubble(shot.color, point(shot.x, shot.y), special = shot.special)
        } else if (!frame.isOver && frame.launcher.size == 2) {
            bubble(frame.current, point(frame.launcher[0], frame.launcher[1]), special = frame.currentSpecial)
        }
        // The next bubble waits to the left of the launcher.
        if (frame.nextSpot.size == 2) {
            val spot = point(frame.nextSpot[0], frame.nextSpot[1])
            bubble(frame.next, spot, diameter = 0.7f, special = frame.nextSpecial)
            drawCentered(
                measurer, "NEXT", TextStyle(fontSize = maxOf(8.dp.toPx(), scale * 0.28f).toSp(), fontWeight = FontWeight.Bold, color = Color.White.copy(alpha = 0.7f)),
                Offset(spot.x, spot.y - 0.62f * scale),
            )
        }
    }
}
