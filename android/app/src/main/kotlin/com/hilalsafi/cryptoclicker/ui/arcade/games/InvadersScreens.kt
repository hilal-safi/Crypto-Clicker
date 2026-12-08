package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Apps
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.Casino
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.FavoriteBorder
import androidx.compose.material.icons.rounded.LocalFireDepartment
import androidx.compose.material.icons.rounded.Navigation
import androidx.compose.material.icons.rounded.OpenInFull
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.Pets
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Shield
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Paint
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.positionChanged
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hilalsafi.cryptoclicker.core.InvadersBanner
import com.hilalsafi.cryptoclicker.core.InvadersFrame
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadePlayPage
import com.hilalsafi.cryptoclicker.ui.arcade.ArcadeStartPage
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
import com.hilalsafi.cryptoclicker.ui.design.LineDiagonalIcon
import com.hilalsafi.cryptoclicker.ui.design.SegmentedPicker
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.digits
import com.hilalsafi.cryptoclicker.ui.design.heavy
import com.hilalsafi.cryptoclicker.ui.design.rememberFeedback
import com.hilalsafi.cryptoclicker.ui.design.rememberReduceMotion
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import kotlinx.coroutines.delay
import kotlin.math.sin
import kotlin.random.Random

// Scam Invaders (iOS: InvadersView.swift): its start screen of waves, random formations and the
// difficulty, and the game itself.

/** A power-up's colour (iOS: PowerUp.color). */
private fun invadersPowerUpColor(kind: String): Color = when (kind) {
    "rapidFire" -> systemOrange
    "spreadShot" -> systemGreen
    "laser" -> systemPink
    else -> systemCyan
}

/** A power-up's icon (iOS: PowerUp.symbol). */
private fun invadersPowerUpIcon(kind: String): ImageVector = when (kind) {
    "rapidFire" -> Icons.Rounded.Bolt
    "spreadShot" -> Icons.Rounded.OpenInFull
    "laser" -> LineDiagonalIcon
    else -> Icons.Rounded.Shield
}

private fun invadersPowerUpName(kind: String): String = when (kind) {
    "rapidFire" -> "Rapid Fire"
    "spreadShot" -> "Spread Shot"
    "laser" -> "Laser"
    else -> "Shield"
}

/**
 * Scam Invaders' start screen (iOS: InvadersView): the classic waves from any wave reached on the
 * track, random formations, and the difficulty, each on a card.
 */
@Composable
fun InvadersStartScreen(onBack: () -> Unit, bottomPadding: Dp, play: (String) -> Unit) {
    WantViews("starts")
    val prefs = LocalPrefs.current
    val difficultyPref = remember { prefs.gameSetting("difficulty.invaders", "regular") }
    val difficulty by difficultyPref.state()
    val pickedPref = remember { prefs.gameSetting("start.invaders", "1") }
    val picked by pickedPref.state()
    val view by LocalGame.current.game.collectAsState()
    val start = view?.starts?.invaders
    val tint = arcadeTint("invaders")
    ArcadeStartPage("invaders", "Scam Invaders", onBack, bottomPadding) {
        if (start == null) return@ArcadeStartPage
        // The picked wave, kept within those reached.
        val startWave = (picked.toIntOrNull() ?: 1).coerceIn(1, maxOf(1, start.startWaves))
        ModeCard(tint, Icons.Rounded.Apps, "Waves", start.waves, start.wavesDetail) {
            LevelTrack(start.bestWave, start.bossEvery, tint, Icons.Rounded.Pets, "wave", selection = startWave, select = { pickedPref.set("$it") })
            StartPayNote(startPayNote(startWave, start.startPaySlope, "wave"))
            PlayButton("Play Wave $startWave", { play(if (startWave > 1) "classic.$startWave" else "classic") })
        }
        ModeCard(tint, Icons.Rounded.Casino, "Random Waves", start.random, start.randomDetail) {
            PlayButton("Play Random Waves", { play("generated") })
        }
        val index = start.difficulties.indexOfFirst { it.id == difficulty }.coerceAtLeast(0)
        val chosen = start.difficulties.getOrNull(index)
        val hits = start.hits.getOrElse(index) { 1 }
        ModeCard(
            tint, Icons.Rounded.Tune, "Difficulty", "${chosen?.name ?: "Regular"} · $hits hit${if (hits == 1) "" else "s"} a ship",
            "Hits your ship takes, how fast the invaders march and fire, and what a point pays.",
        ) {
            SegmentedPicker(
                start.difficulties.map { it.id }, chosen?.id ?: "regular",
                label = { id -> start.difficulties.first { it.id == id }.name }, onSelect = { difficultyPref.set(it) },
            )
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                Icon(difficultyIcon(chosen?.id ?: "regular"), null, tint = gameColors.subtext, modifier = Modifier.size(16.dp))
                Text(start.summaries.getOrElse(index) { "" }, style = Type.footnote, color = gameColors.subtext)
            }
        }
    }
}

/** Points floating up from something shot: what, where (field units), when, and in what colour. */
private class Popup(val text: String, val x: Double, val y: Double, val start: Long, val color: Color)

/** How long points float, in nanoseconds. */
private const val POPUP_LIFE = 800_000_000L

/**
 * Scam Invaders itself (iOS: InvadersPlayView): drag anywhere on the field to move the ship, which
 * fires while the finger is down. Scam tokens march down; shoot them all to bring the next, faster
 * wave, and every fifth wave the Bear. The whale and golden invaders drop power-ups to catch. The
 * ship's health and the ships left run down the field's left, and the power-ups down its right.
 */
@Composable
fun InvadersPlayScreen(mode: String, onBack: () -> Unit) {
    val game = LocalGame.current
    val prefs = LocalPrefs.current
    val difficulty by remember { prefs.gameSetting("difficulty.invaders", "regular") }.state()
    val waves = if (mode == "generated") "generated" else "classic"
    val startWave = mode.substringAfter('.', "1").toIntOrNull() ?: 1
    GameSession("invaders", mapOf("waves" to waves, "start" to "$startWave", "difficulty" to difficulty))
    val frame = game.frame.collectAsState().value?.invaders
    val looks = rememberLooks()
    val feedback = rememberFeedback()
    val reduceMotion = rememberReduceMotion()
    val effects = remember { Effects() }
    var isPaused by remember { mutableStateOf(false) }
    val isPlaying = frame?.state?.phase == "playing"
    val isRunning = isPlaying && !isPaused
    // Where the finger last put the ship (0 to 1 across the field), and whether it's down: both go
    // with the next frame.
    val target = remember { DoubleArray(1) { Double.NaN } }
    val firing = remember { BooleanArray(1) }
    fun steering(): Map<String, Any?> {
        val x = target[0]
        target[0] = Double.NaN
        return (if (x.isNaN()) emptyMap() else mapOf("amount" to x)) + ("flag" to firing[0])
    }
    val popups = remember { mutableStateListOf<Popup>() }
    var bossHitAt by remember { mutableLongStateOf(0L) }
    var shipHitAt by remember { mutableLongStateOf(0L) }
    var caught by remember { mutableStateOf<String?>(null) }
    var catches by remember { mutableIntStateOf(0) }

    // The game, on the display's frame clock while it runs.
    LaunchedEffect(isRunning, frame?.state?.run) {
        if (!isRunning) {
            firing[0] = false
            return@LaunchedEffect
        }
        var last = withFrameNanos { it }
        while (true) {
            val now = withFrameNanos { it }
            val next = game.step("frame", steering() + ("seconds" to (now - last) / 1e9)) ?: break
            last = now
            if (next.invaders?.state?.phase != "playing") break
        }
    }
    // Keeps the field drawing while points float away after the game stops.
    var clock by remember { mutableLongStateOf(0L) }
    val fading = !isRunning && popups.isNotEmpty()
    LaunchedEffect(fading) {
        while (fading && popups.isNotEmpty()) {
            withFrameNanos { clock = it }
            val now = System.nanoTime()
            popups.removeAll { now - it.start > POPUP_LIFE }
        }
    }
    // Bursts, floating points and banners for what just happened; taps for hits, a thump for the
    // Bear, success for a catch, a warning for a hit taken and an error for a lost ship; confetti
    // for cleared waves and beaten bosses.
    var seen by remember { mutableStateOf<InvadersFrame?>(null) }
    LaunchedEffect(frame) {
        val current = frame ?: return@LaunchedEffect
        val before = seen
        seen = current
        if (before == null || before.state.run != current.state.run) return@LaunchedEffect
        val now = System.nanoTime()
        if (popups.any { now - it.start > POPUP_LIFE }) popups.removeAll { now - it.start > POPUP_LIFE }
        if (current.tick != before.tick) {
            for (event in current.events) {
                val x = (event.x / current.width).toFloat()
                val y = (event.y / current.height).toFloat()
                when (event.kind) {
                    "invader" -> {
                        effects.pop(invaderBurst(event.detail ?: "memeCoin", event.isGolden), x, y)
                        popups += Popup("+${event.points}", event.x, event.y, now, if (event.isGolden) Palette.gold else Color.White)
                    }
                    "whale" -> {
                        feedback.medium()
                        effects.coinFountain(14, x, y)
                        popups += Popup("+${event.points}", event.x, event.y, now, Palette.gold)
                    }
                    "bossHit" -> {
                        feedback.heavy()
                        bossHitAt = now
                        effects.pop(systemRed, x, y)
                    }
                    "bossDefeated" -> {
                        feedback.heavy()
                        popups += Popup("+${grouped(event.points)}", event.x, event.y, now, Palette.gold)
                    }
                    "firewall" -> if (!reduceMotion) effects.pop(systemOrange, x, y)
                    "shield" -> {
                        effects.pop(systemCyan, x, y)
                        shipHitAt = now
                    }
                    "damaged" -> {
                        effects.pop(systemOrange, x, y)
                        effects.pop(systemRed, x, y)
                        shipHitAt = now
                    }
                    "shipHit" -> {
                        effects.pop(systemRed, x, y)
                        effects.pop(Palette.gold, x, y)
                    }
                    "caught" -> {
                        caught = event.detail
                        catches += 1
                    }
                }
            }
            repeat(popups.size - 24) { popups.removeAt(0) }
        }
        when {
            current.shipsLost > before.shipsLost -> feedback.error()
            current.hitsTaken > before.hitsTaken -> feedback.warning()
            current.powerUpsCaught > before.powerUpsCaught -> feedback.success()
            current.invadersDestroyed > before.invadersDestroyed -> feedback.light()
        }
        if (current.phase == "waveCleared" && before.phase != "waveCleared") effects.confetti(80, 0.5f, 0.35f)
        if (current.bossesDefeated > before.bossesDefeated) effects.confetti(150, 0.5f, 0.2f)
    }
    // The power-up just caught, named for a moment.
    LaunchedEffect(catches) {
        if (catches == 0) return@LaunchedEffect
        delay(1400)
        caught = null
    }
    fun start() {
        isPaused = false
        target[0] = Double.NaN
        firing[0] = false
        popups.clear()
        caught = null
        bossHitAt = 0L
        shipHitAt = 0L
        game.play("start", mapOf("options" to mapOf("difficulty" to difficulty)))
    }
    val running by rememberUpdatedState(isRunning)

    ArcadePlayPage(
        game = "invaders", title = frame?.title ?: "Scam Invaders", state = frame?.state, isPaused = isPaused, setPaused = { isPaused = it },
        onBack = onBack, start = ::start, readyTitle = frame?.readyTitle ?: "Scam Invaders",
        intro = { GameIntro(best = frame?.state?.best ?: 0, detail = frame?.introDetail) },
    ) {
        if (frame == null) return@ArcadePlayPage
        ScoreBar {
            GameStat("Score", grouped(frame.score))
            GameStat("Wave", if (frame.isBossWave) "${frame.wave} · Boss" else "${frame.wave}")
            Box(Modifier.clearAndSetSemantics { contentDescription = "${frame.enemiesLeft} enemies left" }) {
                GameStat("Enemies", grouped(frame.enemiesLeft))
            }
            ComboStat(frame)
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
                Column(Modifier.width(column), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    HealthColumn(frame.health, frame.maxHealth)
                    LivesColumn(frame.lives, frame.totalLives, Icons.Rounded.Navigation, Icons.Rounded.Navigation, Palette.gold, "${frame.lives} ships left")
                }
                Box(
                    Modifier
                        .size(fieldWidth, fieldHeight)
                        .semantics {
                            contentDescription = "Scam Invaders field: ${frame.accessibility}"
                            val middle = frame.ship.getOrElse(0) { 0.5 } + frame.ship.getOrElse(2) { 0.0 } / 2
                            customActions = listOf(
                                CustomAccessibilityAction("Move left") {
                                    if (running) target[0] = (middle - 0.12).coerceIn(0.0, 1.0)
                                    true
                                },
                                CustomAccessibilityAction("Move right") {
                                    if (running) target[0] = (middle + 0.12).coerceIn(0.0, 1.0)
                                    true
                                },
                                CustomAccessibilityAction(if (frame.isFiring) "Hold fire" else "Fire") {
                                    if (running) firing[0] = !firing[0]
                                    true
                                },
                            )
                        }
                        .pointerInput(Unit) {
                            // The ship follows the finger, and fires while it's down.
                            awaitEachGesture {
                                val down = awaitFirstDown(requireUnconsumed = false)
                                if (running) {
                                    target[0] = (down.position.x / size.width).toDouble()
                                    firing[0] = true
                                }
                                while (true) {
                                    val event = awaitPointerEvent()
                                    val change = event.changes.firstOrNull { it.id == down.id } ?: break
                                    if (running && change.positionChanged()) {
                                        target[0] = (change.position.x / size.width).toDouble()
                                        firing[0] = true
                                    }
                                    change.consume()
                                    if (!change.pressed) break
                                }
                                firing[0] = false
                            }
                        },
                ) {
                    InvadersField(frame, looks.look("ship"), looks.look("shots"), popups, bossHitAt, shipHitAt, reduceMotion, clock, Modifier.fillMaxSize())
                    FieldBanner(if (isPlaying) frame.banner else null, reduceMotion, Modifier.align(Alignment.Center))
                    CatchBanner(if (isPlaying) caught else null, catches, reduceMotion, Modifier.align(Alignment.TopCenter))
                    EffectsLayer(effects, Modifier.matchParentSize())
                }
                Box(Modifier.width(column).fillMaxHeight()) {
                    EffectsColumn(
                        frame.effects.map { effect ->
                            TimedEffect(effect.id, invadersPowerUpIcon(effect.id), invadersPowerUpColor(effect.id), effect.name, effect.share.toFloat(), null)
                        },
                    )
                }
            }
        }
    }
}

/** The banner in the middle of the field: the next wave, a cleared wave or a lost ship (iOS: InvadersBanner). */
@Composable
private fun FieldBanner(banner: InvadersBanner?, reduceMotion: Boolean, modifier: Modifier = Modifier) {
    val invadersTint = arcadeTint("invaders")
    val colors = gameColors
    AnimatedContent(
        targetState = banner, modifier = modifier, label = "banner",
        transitionSpec = {
            if (reduceMotion) fadeIn() togetherWith fadeOut()
            else (fadeIn() + scaleIn(initialScale = 0.85f)) togetherWith (fadeOut() + scaleOut(targetScale = 0.85f))
        },
    ) { shown ->
        if (shown == null) {
            Box(Modifier)
        } else {
            val tint = when (shown.tint) {
                "boss" -> systemRed
                "gain" -> colors.gain
                "loss" -> colors.loss
                else -> invadersTint
            }
            Column(
                Modifier
                    .clip(RoundedCornerShape(18.dp))
                    .background(lerp(Color(0.1f, 0.1f, 0.14f), tint, 0.55f).copy(alpha = 0.92f))
                    .padding(horizontal = 22.dp, vertical = 12.dp)
                    .semantics(mergeDescendants = true) {},
                horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                Text(shown.title, style = Type.title2.heavy, color = Color.White)
                shown.detail?.let { Text(it, style = Type.headline, color = Color.White.copy(alpha = 0.9f)) }
            }
        }
    }
}

/** The power-up just caught, dropping in from the top of the field for a moment. */
@Composable
private fun CatchBanner(kind: String?, catches: Int, reduceMotion: Boolean, modifier: Modifier = Modifier) {
    AnimatedContent(
        targetState = kind?.let { it to catches }, modifier = modifier, label = "catch",
        transitionSpec = {
            if (reduceMotion) fadeIn() togetherWith fadeOut()
            else (fadeIn() + slideInVertically { -it }) togetherWith (fadeOut() + slideOutVertically { -it })
        },
    ) { shown ->
        if (shown == null) {
            Box(Modifier)
        } else {
            val tint = invadersPowerUpColor(shown.first)
            Row(
                Modifier
                    .padding(top = 10.dp)
                    .clip(CircleShape)
                    .background(lerp(Color(0.12f, 0.12f, 0.16f), tint, 0.4f).copy(alpha = 0.92f))
                    .padding(horizontal = 14.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                Icon(invadersPowerUpIcon(shown.first), null, tint = Color.White, modifier = Modifier.size(18.dp))
                Text(invadersPowerUpName(shown.first), style = Type.headline, color = Color.White)
            }
        }
    }
}

/**
 * The hits the ship can still take (iOS: InvadersHealthColumn): a heart for each, emptying from
 * the top as it's hit, and the shield's extra hit on top in cyan.
 */
@Composable
private fun HealthColumn(health: Int, maxHealth: Int) {
    val colors = gameColors
    val whole = minOf(health, maxHealth)
    Column(
        Modifier
            .width(28.dp)
            .clip(CircleShape)
            .background(colors.base.copy(alpha = 0.55f))
            .padding(vertical = 10.dp)
            .clearAndSetSemantics {
                contentDescription = "Ship health: $whole of $maxHealth hits left" + if (health > maxHealth) ", and a shield" else ""
            },
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(7.dp),
    ) {
        if (health > maxHealth) Icon(Icons.Rounded.Shield, null, tint = systemCyan, modifier = Modifier.size(16.dp))
        repeat(maxHealth) { slot ->
            val isFull = maxHealth - slot <= whole
            Icon(
                if (isFull) Icons.Rounded.Favorite else Icons.Rounded.FavoriteBorder, null,
                tint = if (isFull) Color(1f, 0.32f, 0.36f) else colors.subtext, modifier = Modifier.size(16.dp),
            )
        }
    }
}

/**
 * The hit streak's points multiplier in the score bar (iOS: InvadersComboStat): ×1 until two hits
 * run together, gold from double. Always there, so the bar doesn't shift as streaks come and go.
 */
@Composable
private fun ComboStat(frame: InvadersFrame) {
    val colors = gameColors
    val active = frame.streak >= 2
    val color = when {
        frame.multiplier >= 2 -> Palette.gold
        active -> systemOrange
        else -> colors.text
    }
    Column(
        Modifier.clearAndSetSemantics {
            contentDescription = if (active) "Streak ${frame.streak}, points times ${frame.multiplierText.drop(1)}" else "No streak"
        },
        verticalArrangement = Arrangement.spacedBy(1.dp),
    ) {
        Text("COMBO", style = Type.footnote.heavy, color = colors.accent, maxLines = 1)
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(3.dp)) {
            Icon(Icons.Rounded.LocalFireDepartment, null, tint = color.copy(alpha = if (active) 1f else 0.35f), modifier = Modifier.size(13.dp))
            Text(frame.multiplierText, style = Type.headline.digits, color = color, maxLines = 1)
        }
    }
}

/** Stars at fixed spots (iOS: drawStars): across and down the field as shares, a radius in dp, and how fast each twinkles. */
private val stars: List<FloatArray> = Random(77).let { random ->
    List(70) { floatArrayOf(random.nextFloat(), random.nextFloat(), 0.4f + random.nextFloat(), 1f + random.nextFloat() * 2) }
}

/** Draws [block] at [alpha], as one layer over [bounds]. */
private inline fun DrawScope.faded(alpha: Float, bounds: Rect, block: DrawScope.() -> Unit) {
    if (alpha >= 1f) {
        block()
        return
    }
    drawContext.canvas.saveLayer(bounds, Paint().apply { this.alpha = alpha })
    block()
    drawContext.canvas.restore()
}

/**
 * The night sky (iOS: InvadersField): the line the invaders must not reach, the firewalls, the
 * invaders, the whale, the Bear, every shot, falling power-ups, the ship (blinking just after it
 * arrives, battered as it's hit, in a bubble with a shield) and the floating points.
 */
@Composable
private fun InvadersField(
    frame: InvadersFrame, shipLook: String, shotsLook: String, popups: List<Popup>, bossHitAt: Long, shipHitAt: Long,
    reduceMotion: Boolean, clock: Long, modifier: Modifier,
) {
    val measurer = rememberTextMeasurer()
    val capsuleIcons = listOf("rapidFire", "spreadShot", "laser", "shield").associateWith { rememberVectorPainter(invadersPowerUpIcon(it)) }
    val shape = RoundedCornerShape(16.dp)
    Canvas(modifier.clip(shape).background(Color(0.03f, 0.02f, 0.09f)).border(1.dp, Color.White.copy(alpha = 0.15f), shape)) {
        // Read so the field redraws while points float away after a game.
        if (clock < 0L) return@Canvas
        val nanos = System.nanoTime()
        val time = if (reduceMotion) 0.0 else nanos / 1e9
        val scale = size.width / frame.width.toFloat()
        fun rect(x: Double, y: Double, width: Double, height: Double) =
            Rect(Offset(x.toFloat() * scale, y.toFloat() * scale), Size(width.toFloat() * scale, height.toFloat() * scale))
        fun point(x: Double, y: Double) = Offset(x.toFloat() * scale, y.toFloat() * scale)

        stars.forEachIndexed { index, star ->
            val twinkle = if (time == 0.0) 0.7f else (0.35 + 0.65 * (sin(time * star[3] + index) + 1) / 2).toFloat()
            drawCircle(Color.White.copy(alpha = 0.75f * twinkle), star[2].dp.toPx(), Offset(star[0] * size.width, star[1] * size.height))
        }
        // The line the invaders must not reach.
        val groundY = frame.groundY.toFloat() * scale
        drawLine(
            Color(1f, 0.3f, 0.3f).copy(alpha = 0.5f), Offset(8.dp.toPx(), groundY), Offset(size.width - 8.dp.toPx(), groundY), 1.5.dp.toPx(),
            pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 5.dp.toPx())),
        )
        for (wall in frame.firewalls) {
            val blockWidth = wall.width / wall.columns
            val blockHeight = wall.height / wall.rows
            for (row in 0 until wall.rows) {
                for (column in 0 until wall.columns) {
                    if (!wall.blocks.getOrElse(row * wall.columns + column) { false }) continue
                    drawServerBlock(rect(wall.x + column * blockWidth, wall.y + row * blockHeight, blockWidth, blockHeight), row, column, wall.columns, time)
                }
            }
        }
        val invaderWidth = frame.invaderSize.getOrElse(0) { 0.068 }
        val invaderHeight = frame.invaderSize.getOrElse(1) { 0.05 }
        for (invader in frame.invaders) {
            drawInvader(invader.kind, invader.isGolden, frame.marchPose, rect(invader.x, invader.y, invaderWidth, invaderHeight), time)
        }
        frame.whale?.let { drawInvadersWhale(rect(it.x, it.y, it.width, it.height), it.facingRight, time) }
        frame.boss?.let { boss ->
            val flash = if (reduceMotion || bossHitAt == 0L) 0f else (1f - (nanos - bossHitAt) / 0.15e9f).coerceAtLeast(0f)
            val bear = rect(boss.x, boss.y, boss.width, boss.height)
            drawBear(bear, flash)
            // Its health, above it.
            val bar = Rect(Offset(bear.left, bear.top - 16.dp.toPx()), Size(bear.width, 5.dp.toPx()))
            val corner = CornerRadius(2.5.dp.toPx())
            drawRoundRect(Color.White.copy(alpha = 0.25f), bar.topLeft, bar.size, corner)
            val share = boss.hitsLeft.toFloat() / maxOf(1, boss.maxHits)
            drawRoundRect(if (share > 0.3f) systemGreen else systemRed, bar.topLeft, Size(bar.width * share, bar.height), corner)
        }
        drawShots(frame, shotsLook, scale)
        val capsuleWidth = frame.capsuleSize.getOrElse(0) { 0.085 }
        val capsuleHeight = frame.capsuleSize.getOrElse(1) { 0.034 }
        for (capsule in frame.capsules) {
            val spot = rect(capsule.x - capsuleWidth / 2, capsule.y - capsuleHeight / 2, capsuleWidth, capsuleHeight)
            val corner = CornerRadius(spot.height / 2)
            drawRoundRect(invadersPowerUpColor(capsule.kind), spot.topLeft, spot.size, corner)
            drawRoundRect(Color.White.copy(alpha = 0.9f), spot.topLeft, spot.size, corner, style = Stroke(1.5.dp.toPx()))
            capsuleIcons[capsule.kind]?.let { icon ->
                val side = spot.height * 0.76f
                translate(spot.center.x - side / 2, spot.center.y - side / 2) {
                    with(icon) { draw(Size(side, side), colorFilter = ColorFilter.tint(Color.White)) }
                }
            }
        }
        if (frame.phase != "over" && frame.phase != "shipLost" && frame.ship.size == 4) {
            val ship = rect(frame.ship[0], frame.ship[1], frame.ship[2], frame.ship[3])
            // Blinking while new (or faded, with reduced motion).
            val hidden = frame.invulnerable > 0 && (frame.invulnerable * 10).toInt() % 2 == 0 && !reduceMotion
            if (!hidden) {
                faded(if (frame.invulnerable > 0 && reduceMotion) 0.5f else 1f, Rect(Offset.Zero, size)) {
                    drawShip(shipLook, ship, time)
                    val lost = frame.maxHealth - minOf(frame.health, frame.maxHealth)
                    if (lost > 0) drawDamage(lost.toFloat() / frame.maxHealth, lost, ship, time)
                }
                // A red flash as a hit lands.
                if (shipHitAt != 0L && !reduceMotion) {
                    val flash = 1f - (nanos - shipHitAt) / 0.3e9f
                    if (flash > 0f) {
                        drawOval(
                            systemRed.copy(alpha = 0.45f * flash), Offset(ship.left - ship.width * 0.1f, ship.top - ship.height * 0.3f),
                            Size(ship.width * 1.2f, ship.height * 1.6f),
                        )
                    }
                }
                if (frame.hasShield) {
                    val bubble = Rect(ship.left - ship.width * 0.18f, ship.top - ship.height * 0.5f, ship.right + ship.width * 0.18f, ship.bottom + ship.height * 0.5f)
                    halo(systemCyan.copy(alpha = 0.7f), bubble.center, bubble.width * 0.7f)
                    drawOval(systemCyan.copy(alpha = 0.12f), bubble.topLeft, bubble.size)
                    drawOval(systemCyan.copy(alpha = 0.85f), bubble.topLeft, bubble.size, style = Stroke(2.dp.toPx()))
                }
            }
        }
        for (popup in popups) {
            val age = (nanos - popup.start).toFloat() / POPUP_LIFE
            if (age < 0f || age >= 1f) continue
            val text = measurer.measure(popup.text, TextStyle(fontSize = 12.sp, fontWeight = FontWeight.Black, color = popup.color))
            val at = point(popup.x, popup.y)
            drawText(
                text, topLeft = Offset(at.x - text.size.width / 2f, at.y - age * 0.8f * 40.dp.toPx() - text.size.height / 2f),
                alpha = 1f - age,
            )
        }
    }
}

/**
 * Every shot (iOS: drawShots): the ship's in its look, glowing, and its laser beams; then the
 * invaders' drawn a little bigger than what they hit with, outlined and glowing so they stand out:
 * meme coins' orbs, pump bots' and rug pullers' crackling bolts, and the Bear's fireballs.
 */
private fun DrawScope.drawShots(frame: InvadersFrame, look: String, scale: Float) {
    val shotWidth = frame.shotSize.getOrElse(0) { 0.011 }.toFloat() * scale
    val shotHeight = frame.shotSize.getOrElse(1) { 0.036 }.toFloat() * scale
    for (index in 0 until frame.shots.size / 2) {
        drawShot(look, Offset(frame.shots[index * 2].toFloat() * scale, frame.shots[index * 2 + 1].toFloat() * scale), shotWidth, shotHeight)
    }
    val beam = Color(1f, 0.55f, 0.85f)
    for (index in 0 until frame.lasers.size / 2) {
        val center = Offset(frame.lasers[index * 2].toFloat() * scale, frame.lasers[index * 2 + 1].toFloat() * scale)
        val top = Offset(center.x, center.y - 12.dp.toPx())
        val bottom = Offset(center.x, center.y + 12.dp.toPx())
        drawLine(systemPink.copy(alpha = 0.35f), top, bottom, 9.dp.toPx(), StrokeCap.Round)
        drawLine(beam, top, bottom, 3.5.dp.toPx(), StrokeCap.Round)
    }
    val height = frame.enemyShotSize.getOrElse(1) { 0.03 }.toFloat() * scale * 1.3f
    for (shot in frame.enemyShots) {
        val center = Offset(shot.x.toFloat() * scale, shot.y.toFloat() * scale)
        when (shot.shooter) {
            "memeCoin" -> {
                val radius = height * 0.34f
                halo(systemOrange, center, radius * 2.4f)
                drawCircle(Brush.radialGradient(listOf(systemYellow, systemOrange), center, radius), radius, center)
                drawCircle(Color.Black.copy(alpha = 0.6f), radius, center, style = Stroke(1.dp.toPx()))
            }
            "pumpBot", "rugPuller" -> {
                // A crackling zigzag bolt over a dark core.
                val bolt = Path().apply {
                    for (step in 0..4) {
                        val y = center.y - height / 2 + height * step / 4
                        val x = center.x + (if (step % 2 == 0) -1 else 1) * height * 0.2f
                        if (step == 0) moveTo(x, y) else lineTo(x, y)
                    }
                }
                val color = if (shot.shooter == "pumpBot") Color(0.5f, 1f, 0.5f) else Color(1f, 0.5f, 0.95f)
                drawPath(bolt, Color.Black.copy(alpha = 0.55f), style = Stroke(5.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
                drawPath(bolt, color.copy(alpha = 0.3f), style = Stroke(8.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
                drawPath(bolt, color, style = Stroke(3.2.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
            }
            else -> {
                val radius = height * 0.42f
                halo(systemRed, center, radius * 2.6f)
                drawCircle(Brush.radialGradient(listOf(Color(1f, 0.85f, 0.6f), Color(1f, 0.3f, 0.25f)), center, radius), radius, center)
                drawCircle(Color.Black.copy(alpha = 0.5f), radius, center, style = Stroke(1.dp.toPx()))
            }
        }
    }
}
