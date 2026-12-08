package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.automirrored.rounded.ArrowForward
import androidx.compose.material.icons.rounded.AllInclusive
import androidx.compose.material.icons.rounded.ArrowCircleUp
import androidx.compose.material.icons.rounded.ArrowDownward
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.LocalFireDepartment
import androidx.compose.material.icons.rounded.LocalGasStation
import androidx.compose.material.icons.rounded.MoveToInbox
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.RotateRight
import androidx.compose.material.icons.rounded.SportsScore
import androidx.compose.material.icons.rounded.Timer
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material.icons.rounded.VerticalAlignBottom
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
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextMeasurer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.core.TetrisFrame
import com.hilalsafi.cryptoclicker.core.TetrisGauge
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
import kotlin.math.hypot

// Block Chain (iOS: TetrisView.swift): its start screen of ways to play, and the game itself.

/** Each piece's colour, as iOS's system colours (iOS: Tetromino.color). */
internal fun tetrominoColor(kind: Int): Color = when (kind) {
    1 -> Color(0.20f, 0.68f, 0.90f) // I: cyan
    2 -> Color(1.0f, 0.80f, 0.0f) // O: yellow
    3 -> Color(0.69f, 0.32f, 0.87f) // T: purple
    4 -> Color(0.20f, 0.78f, 0.35f) // S: green
    5 -> Color(1.0f, 0.23f, 0.19f) // Z: red
    6 -> Color(0.0f, 0.48f, 1.0f) // J: blue
    else -> Color(1.0f, 0.58f, 0.0f) // L: orange
}

/** The sign on each piece's coin chip: Tether's, Dogecoin's, Ethereum's, Solana's, XRP's, Cardano's and Bitcoin's. */
private fun coinGlyph(kind: Int): String = when (kind) {
    1 -> "₮"
    2 -> "Ð"
    3 -> "Ξ"
    4 -> "◎"
    5 -> "✕"
    6 -> "₳"
    else -> "₿"
}

/**
 * One block in a skin (iOS: Cosmetic.drawPiece and drawBlock): a coin chip with the piece's
 * token sign in Coin Chips, flat pixel squares with a bevel, see-through glass with a shine, or a
 * rounded tile.
 */
internal fun DrawScope.drawTetrisBlock(kind: Int, frame: Rect, cell: Float, skin: String, measurer: TextMeasurer?) {
    val color = tetrominoColor(kind)
    when (skin) {
        "tetrisClassic" -> {
            drawRoundRect(color.copy(alpha = 0.28f), frame.topLeft + Offset(0.5f, 0.5f), Size(frame.width - 1f, frame.height - 1f),
                CornerRadius(cell * 0.14f))
            val inset = cell * 0.06f
            val coin = Rect(frame.left + inset, frame.top + inset, frame.right - inset, frame.bottom - inset)
            drawOval(color, coin.topLeft, coin.size)
            val ring = cell * 0.13f
            drawOval(Color.White.copy(alpha = 0.5f), Offset(coin.left + ring, coin.top + ring), Size(coin.width - ring * 2, coin.height - ring * 2),
                style = Stroke(maxOf(0.8f, cell * 0.05f)))
            drawOval(Color.Black.copy(alpha = 0.35f), coin.topLeft, coin.size, style = Stroke(maxOf(0.8f, cell * 0.05f)))
            drawOval(Color.White.copy(alpha = 0.35f), Offset(coin.left + coin.width * 0.2f, coin.top + coin.height * 0.12f),
                Size(coin.width * 0.36f, coin.height * 0.18f))
            if (measurer != null && cell >= 14.dp.toPx()) {
                val glyph = measurer.measure(coinGlyph(kind), TextStyle(fontSize = (cell * 0.42f).toSp(), fontWeight = FontWeight.ExtraBold,
                    color = Color.White.copy(alpha = 0.92f)))
                drawText(glyph, topLeft = Offset(coin.center.x - glyph.size.width / 2f, coin.center.y + cell * 0.02f - glyph.size.height / 2f))
            }
        }
        "tetrisPixel" -> {
            val square = Rect(frame.left + 0.5f, frame.top + 0.5f, frame.right - 0.5f, frame.bottom - 0.5f)
            drawRect(color, square.topLeft, square.size)
            val bevel = cell * 0.16f
            drawRect(Color.White.copy(alpha = 0.45f), Offset(square.left + bevel, square.top + bevel), Size(square.width - bevel * 2, square.height - bevel * 2),
                style = Stroke(maxOf(1f, cell * 0.08f)))
            drawRect(Color.Black.copy(alpha = 0.35f), square.topLeft, square.size, style = Stroke(1f))
        }
        "tetrisGlass" -> {
            val tile = Rect(frame.left + 1f, frame.top + 1f, frame.right - 1f, frame.bottom - 1f)
            drawRoundRect(color.copy(alpha = 0.45f), tile.topLeft, tile.size, CornerRadius(cell * 0.18f))
            drawRoundRect(color, tile.topLeft, tile.size, CornerRadius(cell * 0.18f), style = Stroke(maxOf(1.2f, cell * 0.08f)))
            drawLine(Color.White.copy(alpha = 0.7f), Offset(frame.left + cell * 0.22f, frame.top + cell * 0.25f),
                Offset(frame.right - cell * 0.3f, frame.top + cell * 0.25f), maxOf(1f, cell * 0.09f), StrokeCap.Round)
        }
        else -> drawRoundRect(color, frame.topLeft + Offset(1f, 1f), Size(frame.width - 2f, frame.height - 2f), CornerRadius(cell * 0.2f))
    }
}

/**
 * Block Chain's start screen (iOS: TetrisView): Endless, Block Rush, today's pieces and the speed,
 * each on a card.
 */
@Composable
fun TetrisStartScreen(onBack: () -> Unit, bottomPadding: Dp, play: (String) -> Unit) {
    WantViews("starts")
    val prefs = LocalPrefs.current
    val speedPref = remember { prefs.gameSetting("speed.tetris", "normal") }
    val speed by speedPref.state()
    val view by LocalGame.current.game.collectAsState()
    val start = view?.starts?.tetris
    val tint = arcadeTint("tetris")
    ArcadeStartPage("tetris", "Block Chain", onBack, bottomPadding) {
        if (start == null) return@ArcadeStartPage
        ModeCard(tint, Icons.Rounded.AllInclusive, "Endless", start.endless, start.endlessDetail) {
            PlayButton("Play Endless", { play("endless") })
        }
        ModeCard(tint, Icons.Rounded.Timer, "Block Rush", start.rush, start.rushDetail) {
            PlayButton("Play Block Rush", { play("sprint") })
        }
        ModeCard(tint, Icons.Rounded.CalendarMonth, "Today's Pieces", start.todays, start.todaysDetail) {
            PlayButton("Play Today's Pieces", { play("todays") })
        }
        ModeCard(
            tint, Icons.Rounded.Tune, "Settings", "${start.speeds.firstOrNull { it.id == speed }?.name ?: "Normal"} speed",
            "How fast pieces fall. Points are worth the same at every speed: Fast scores sooner but is harder to keep up with, and Slow is relaxed.",
        ) {
            SegmentedPicker(start.speeds.map { it.id }, speed, label = { id -> start.speeds.first { it.id == id }.name }, onSelect = { speedPref.set(it) })
        }
    }
}

/**
 * Block Chain itself (iOS: TetrisPlayView): the score at the top, the well at the bottom, and the
 * mempool between them (the next three pieces, the held one and the gauges). The controls sit
 * beside the well: force drop, pause and move left on the left; hold, drop, rotate and move right
 * on the right. The well also takes taps (rotate), drags (move), swipes down (drop) and swipes up
 * (hold). Points pay coins when the game ends, including when the player leaves.
 */
@Composable
fun TetrisPlayScreen(mode: String, onBack: () -> Unit) {
    val game = LocalGame.current
    val prefs = LocalPrefs.current
    val speed by remember { prefs.gameSetting("speed.tetris", "normal") }.state()
    GameSession("tetris", mapOf("mode" to mode, "speed" to speed))
    val frame = game.frame.collectAsState().value?.tetris
    val looks = rememberLooks()
    val feedback = rememberFeedback()
    val reduceMotion = rememberReduceMotion()
    val scope = rememberCoroutineScope()
    var isPaused by remember { mutableStateOf(false) }
    val isPlaying = frame?.state?.phase == "playing"
    val isRunning = isPlaying && !isPaused

    // The clock: the Block Rush timer, and gravity at the level's pace.
    LaunchedEffect(isRunning, frame?.state?.run) {
        if (!isRunning) return@LaunchedEffect
        var last = System.nanoTime()
        while (true) {
            delay(30)
            val now = System.nanoTime()
            val next = game.step("clock", mapOf("seconds" to (now - last) / 1e9)) ?: break
            last = now
            if (next.tetris?.state?.phase != "playing") break
        }
    }
    // A heavy thump for each row mined, a medium one for a force drop, a warning for a gas spike,
    // and success or an error when the game ends.
    var seen by remember { mutableStateOf<TetrisFrame?>(null) }
    LaunchedEffect(frame) {
        val current = frame ?: return@LaunchedEffect
        val before = seen
        seen = current
        if (before == null || before.state.run != current.state.run) return@LaunchedEffect
        when {
            current.state.phase == "over" && before.state.phase == "playing" -> if (current.isComplete) feedback.success() else feedback.error()
            current.gasSpikes > before.gasSpikes -> feedback.warning()
            current.lines > before.lines -> feedback.heavy()
            current.hardDrops > before.hardDrops -> feedback.medium()
        }
    }
    fun control(action: String) {
        if (isRunning) scope.launch { game.step(action) }
    }
    fun start() {
        isPaused = false
        game.play("start", mapOf("options" to mapOf("speed" to speed)))
    }

    ArcadePlayPage(
        game = "tetris", title = frame?.title ?: "Block Chain", state = frame?.state, isPaused = isPaused, setPaused = { isPaused = it },
        onBack = onBack, start = ::start, showsControlHint = false,
        intro = { GameIntro(best = frame?.state?.best ?: 0, note = frame?.introNote, detail = frame?.introDetail) },
    ) {
        if (frame == null) return@ArcadePlayPage
        ScoreBar {
            GameStat("Score", grouped(frame.score))
            if (frame.isSprint) {
                GameStat("Left", "${frame.linesLeft}")
                GameStat("Time", frame.elapsed)
            } else {
                GameStat("Rows", grouped(frame.lines))
                GameStat("Level", "${frame.level}")
            }
            Spacer(Modifier.weight(1f))
            frame.best?.let { GameStat("Best", it) }
        }
        // The well takes all the height its width allows before the mempool gets any.
        BoxWithConstraints(Modifier.weight(1f).fillMaxWidth()) {
            val column = 60.dp
            val gaps = 16.dp
            val widest = maxWidth - column * 2 - gaps
            val aspect = frame.width.toFloat() / frame.height
            val wellHeight = minOf(widest / aspect + 8.dp, maxHeight - 84.dp).coerceAtLeast(120.dp)
            val wellWidth = (wellHeight - 8.dp) * aspect + 8.dp
            Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Mempool(frame, looks.look("tetris") == "tetrisClassic", isRunning && frame.canHold, { control("hold") }, Modifier.weight(1f).fillMaxWidth())
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally), verticalAlignment = Alignment.Bottom) {
                    Column(Modifier.width(column), verticalArrangement = Arrangement.spacedBy(12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        RoundGameButton("Force drop", Icons.Rounded.VerticalAlignBottom, enabled = isRunning) { control("hard") }
                        RoundGameButton(if (isPaused) "Resume" else "Pause", if (isPaused) Icons.Rounded.PlayArrow else Icons.Rounded.Pause, enabled = isPlaying) {
                            if (isPlaying) isPaused = !isPaused
                        }
                        RoundGameButton("Move left", Icons.AutoMirrored.Rounded.ArrowBack, enabled = isRunning, repeats = true) { control("left") }
                    }
                    Box(Modifier.size(wellWidth, wellHeight)) {
                        TetrisWell(
                            frame, looks.look("tetris"), looks.look("tetrisBoard"), reduceMotion,
                            Modifier.fillMaxSize().semantics {
                                contentDescription = "Block Chain well. Score ${frame.score}, ${frame.lines} lines"
                                customActions = listOf(
                                    "Move left" to "left", "Move right" to "right", "Rotate" to "rotate", "Drop" to "soft",
                                    "Force drop" to "hard", "Hold" to "hold",
                                ).map { (name, action) -> CustomAccessibilityAction(name) { control(action); true } }
                            }.wellGestures(enabled = isRunning, frame.width, ::control),
                        )
                    }
                    Column(Modifier.width(column), verticalArrangement = Arrangement.spacedBy(12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        RoundGameButton("Hold", Icons.Rounded.MoveToInbox, enabled = isRunning && frame.canHold) { control("hold") }
                        RoundGameButton("Drop", Icons.Rounded.ArrowDownward, enabled = isRunning, repeats = true) { control("soft") }
                        RoundGameButton("Rotate", Icons.Rounded.RotateRight, enabled = isRunning) { control("rotate") }
                        RoundGameButton("Move right", Icons.AutoMirrored.Rounded.ArrowForward, enabled = isRunning, repeats = true) { control("right") }
                    }
                }
            }
        }
    }
}

/**
 * Tap to rotate, drag sideways to move a column at a time, swipe down to drop and swipe up to
 * hold (iOS: the board's gesture).
 */
private fun Modifier.wellGestures(enabled: Boolean, columns: Int, control: (String) -> Unit): Modifier = pointerInput(enabled, columns) {
    if (!enabled) return@pointerInput
    awaitEachGesture {
        val down = awaitFirstDown(requireUnconsumed = false)
        val origin = down.position
        val column = maxOf(1f, size.width / columns.toFloat())
        var moved = 0
        var last = origin
        while (true) {
            val event = awaitPointerEvent()
            val change = event.changes.firstOrNull { it.id == down.id } ?: break
            last = change.position
            val target = ((change.position.x - origin.x) / column).toInt()
            while (moved < target) {
                moved += 1
                control("right")
            }
            while (moved > target) {
                moved -= 1
                control("left")
            }
            if (!change.pressed) break
        }
        val dx = last.x - origin.x
        val dy = last.y - origin.y
        val distance = hypot(dx, dy)
        val swipe = 80.dp.toPx()
        when {
            distance < 10.dp.toPx() -> control("rotate")
            dy > swipe && moved == 0 && abs(dx) < abs(dy) -> control("hard")
            dy < -swipe && moved == 0 && abs(dx) < abs(dy) -> control("hold")
        }
    }
}

/**
 * The well (iOS: TetrisBoard): settled blocks and gas rows, a ring of dots where the piece will
 * land, the falling piece, and a flash over rows just cleared, with a banner for combos, four
 * rows, gas spikes and new levels.
 */
@Composable
private fun TetrisWell(frame: TetrisFrame, skin: String, boardLook: String, reduceMotion: Boolean, modifier: Modifier) {
    val measurer = rememberTextMeasurer()
    val flame = rememberVectorPainter(Icons.Rounded.LocalFireDepartment)
    val flash = remember { Animatable(0f) }
    var banner by remember { mutableStateOf<String?>(null) }
    val bannerScale = remember { Animatable(1f) }
    LaunchedEffect(frame.lockID) {
        if (frame.lockID == 0) return@LaunchedEffect
        frame.banner?.let { text ->
            banner = text
            if (!reduceMotion) {
                bannerScale.snapTo(0.6f)
                launch { bannerScale.animateTo(1f, tween(300)) }
            }
        }
        if (frame.flashRows.isNotEmpty()) {
            flash.snapTo(0.75f)
            delay(180)
            flash.animateTo(0f, tween(200))
        }
        delay(700)
        if (frame.banner != null) banner = null
    }
    val board = Looks.boardLook(boardLook)
    Box(modifier.boardBackdrop(board, 14.dp).padding(4.dp)) {
        Canvas(Modifier.fillMaxSize()) {
            val cell = size.width / frame.width
            fun frameAt(x: Int, y: Int) = Rect(Offset(x * cell, y * cell), Size(cell, cell))
            for (y in 0 until frame.height) {
                for (x in 0 until frame.width) {
                    val value = frame.board.getOrElse(y * frame.width + x) { 0 }
                    val spot = frameAt(x, y)
                    when (value) {
                        0 -> drawRoundRect(Color.White.copy(alpha = 0.05f), spot.topLeft + Offset(1f, 1f), Size(cell - 2f, cell - 2f), CornerRadius(cell * 0.2f))
                        8 -> {
                            // A gas block, with its flame.
                            drawRoundRect(Color(0.24f, 0.2f, 0.32f), spot.topLeft + Offset(0.5f, 0.5f), Size(cell - 1f, cell - 1f), CornerRadius(cell * 0.12f))
                            drawRoundRect(Color.Black.copy(alpha = 0.4f), spot.topLeft + Offset(0.5f, 0.5f), Size(cell - 1f, cell - 1f), CornerRadius(cell * 0.12f), style = Stroke(1f))
                            translate(spot.left + cell * 0.28f, spot.top + cell * 0.26f) {
                                with(flame) { draw(Size(cell * 0.44f, cell * 0.48f), colorFilter = androidx.compose.ui.graphics.ColorFilter.tint(Color(1f, 0.58f, 0f).copy(alpha = 0.75f))) }
                            }
                        }
                        else -> drawTetrisBlock(value, spot, cell, skin, measurer)
                    }
                }
            }
            // A pending transaction: a ring of dots where the piece will land.
            val kind = frame.piece?.kind
            if (kind != null) {
                val color = tetrominoColor(kind)
                for (index in frame.ghost.indices step 2) {
                    val spot = frameAt(frame.ghost[index], frame.ghost[index + 1])
                    val dot = cell * 0.2f
                    drawCircle(color.copy(alpha = 0.9f), dot / 2, spot.center)
                    drawCircle(
                        color.copy(alpha = 0.55f), cell / 2 - cell * 0.14f, spot.center,
                        style = Stroke(maxOf(1f, cell * 0.06f), pathEffect = PathEffect.dashPathEffect(floatArrayOf(maxOf(1.5f, cell * 0.08f), maxOf(2f, cell * 0.1f)))),
                    )
                }
            }
            frame.piece?.let { piece ->
                for (index in piece.cells.indices step 2) drawTetrisBlock(piece.kind, frameAt(piece.cells[index], piece.cells[index + 1]), cell, skin, measurer)
            }
            if (flash.value > 0f) {
                for (row in frame.flashRows) {
                    drawRoundRect(Color.White.copy(alpha = flash.value), Offset(0f, row * cell), Size(size.width, cell), CornerRadius(cell * 0.2f))
                }
            }
        }
        banner?.let { text ->
            Text(
                text, style = Type.title2.heavy, color = Palette.gold,
                modifier = Modifier.align(Alignment.TopCenter).padding(top = 40.dp).scale(bannerScale.value),
            )
        }
    }
}

/**
 * The room between the score and the well (iOS: Mempool): the next three pieces, the held one
 * (tap it to hold), and the gauges. With room to spare the gauges get a line each; with less they
 * share one, then go, then the pieces shrink.
 */
@Composable
private fun Mempool(frame: TetrisFrame, chips: Boolean, canHold: Boolean, hold: () -> Unit, modifier: Modifier) {
    BoxWithConstraints(modifier, contentAlignment = Alignment.Center) {
        val (pieceHeight, gauges) = when {
            maxHeight >= 150.dp -> 48.dp to "lines"
            maxHeight >= 112.dp -> 40.dp to "shared"
            maxHeight >= 104.dp -> 34.dp to "shared"
            maxHeight >= 76.dp -> 34.dp to "none"
            else -> 24.dp to "none"
        }
        val colors = gameColors
        Column(
            Modifier.fillMaxWidth().glass(colors, RoundedCornerShape(18.dp)).padding(horizontal = 12.dp, vertical = 10.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text("MEMPOOL", style = Type.footnote.heavy, color = colors.accent)
                    Row(
                        Modifier.semantics(mergeDescendants = true) {
                            contentDescription = "Next pieces: " + frame.queue.joinToString(", ") { pieceName(it) }
                        },
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        frame.queue.forEachIndexed { index, kind -> PieceSlot(kind, pieceHeight, chips, isNext = index == 0) }
                    }
                }
                Spacer(Modifier.weight(1f))
                Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text("HOLD", style = Type.footnote.heavy, color = colors.accent)
                    Box(
                        Modifier
                            .alpha(if (frame.canHold) 1f else 0.45f)
                            .clickable(enabled = canHold, onClick = hold)
                            .semantics { contentDescription = frame.held?.let { "Hold, holding ${pieceName(it)}" } ?: "Hold, empty" },
                    ) {
                        PieceSlot(frame.held, pieceHeight, chips, isNext = false)
                    }
                }
            }
            when (gauges) {
                "lines" -> frame.gauges.forEach { GaugeRow(it, short = false) }
                "shared" -> Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                    frame.gauges.forEach { Box(Modifier.weight(1f)) { GaugeRow(it, short = true) } }
                }
            }
        }
    }
}

private fun pieceName(kind: Int): String = listOf("I", "O", "T", "S", "Z", "J", "L").getOrElse(kind - 1) { "?" }

/** A piece waiting in the mempool or the hold slot, in a box; the next one is outlined (iOS: PieceSlot). */
@Composable
private fun PieceSlot(kind: Int?, height: Dp, chips: Boolean, isNext: Boolean) {
    val shape = RoundedCornerShape(height * 0.22f)
    Box(
        Modifier
            .size(height * 1.5f, height)
            .clip(shape)
            .background(Color(0.02f, 0.05f, 0.1f).copy(alpha = 0.6f))
            .border(if (isNext) 1.5.dp else 1.dp, if (isNext) gameColors.accent.copy(alpha = 0.8f) else Color.White.copy(alpha = 0.15f), shape)
            .padding(height * 0.16f),
    ) {
        PiecePreview(kind, chips, Modifier.fillMaxSize())
    }
}

/** One piece, centred in whatever room it's given: coins in Coin Chips, or blocks (iOS: PiecePreview). */
@Composable
internal fun PiecePreview(kind: Int?, chips: Boolean, modifier: Modifier) {
    Canvas(modifier) {
        if (kind == null) return@Canvas
        val cells = pieceCells(kind)
        val minX = cells.minOf { it.first }
        val maxX = cells.maxOf { it.first }
        val minY = cells.minOf { it.second }
        val maxY = cells.maxOf { it.second }
        val unit = minOf(size.width / 4, size.height / 2)
        val offsetX = (size.width - (maxX - minX + 1) * unit) / 2
        val offsetY = (size.height - (maxY - minY + 1) * unit) / 2
        val color = tetrominoColor(kind)
        for ((x, y) in cells) {
            val frame = Rect(Offset(offsetX + (x - minX) * unit, offsetY + (y - minY) * unit), Size(unit, unit))
            if (chips) {
                drawOval(color, frame.topLeft + Offset(0.5f, 0.5f), Size(unit - 1f, unit - 1f))
                val ring = unit * 0.18f
                drawOval(Color.White.copy(alpha = 0.45f), frame.topLeft + Offset(ring, ring), Size(unit - ring * 2, unit - ring * 2), style = Stroke(maxOf(0.8f, unit * 0.06f)))
            } else {
                drawRoundRect(color, frame.topLeft + Offset(1f, 1f), Size(unit - 2f, unit - 2f), CornerRadius(unit * 0.2f))
            }
        }
    }
}

/** A piece's cells in its spawn turn (iOS: Tetromino.cells(rotation: 0)). */
internal fun pieceCells(kind: Int): List<Pair<Int, Int>> = when (kind) {
    1 -> listOf(0 to 1, 1 to 1, 2 to 1, 3 to 1)
    2 -> listOf(0 to 0, 1 to 0, 0 to 1, 1 to 1)
    3 -> listOf(1 to 0, 0 to 1, 1 to 1, 2 to 1)
    4 -> listOf(1 to 0, 2 to 0, 0 to 1, 1 to 1)
    5 -> listOf(0 to 0, 1 to 0, 1 to 1, 2 to 1)
    6 -> listOf(0 to 0, 0 to 1, 1 to 1, 2 to 1)
    else -> listOf(2 to 0, 0 to 1, 1 to 1, 2 to 1)
}

/** One of the mempool's gauges: a symbol, what it counts, and a bar filling up (iOS: GaugeRow). */
@Composable
private fun GaugeRow(gauge: TetrisGauge, short: Boolean) {
    val colors = gameColors
    val tint = when (gauge.tint) {
        "danger" -> colors.loss
        "gas" -> Color(0.7f, 0.45f, 1f)
        "gold" -> Palette.gold
        else -> Palette.cyan
    }
    val icon: ImageVector = when (gauge.id) {
        "gas" -> Icons.Rounded.LocalGasStation
        "level" -> Icons.Rounded.ArrowCircleUp
        "rows" -> Icons.Rounded.SportsScore
        else -> Icons.Rounded.Timer
    }
    Row(
        Modifier.fillMaxWidth().semantics(mergeDescendants = true) { contentDescription = gauge.text },
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Icon(icon, null, tint = tint, modifier = Modifier.size(20.dp))
        val bar: @Composable (Modifier) -> Unit = { barModifier ->
            LinearProgressIndicator(
                progress = { gauge.progress.toFloat().coerceIn(0f, 1f) }, modifier = barModifier.height(4.dp).clip(CircleShape),
                color = tint, trackColor = Color.White.copy(alpha = 0.18f), drawStopIndicator = {},
            )
        }
        if (short) {
            bar(Modifier.weight(1f))
            Text(gauge.short, style = Type.subheadline.copy(fontWeight = FontWeight.Bold).digits, maxLines = 1)
        } else {
            Text(gauge.text, style = Type.subheadline.semibold.digits, maxLines = 1, modifier = Modifier.weight(1f))
            bar(Modifier.width(84.dp))
        }
    }
}
