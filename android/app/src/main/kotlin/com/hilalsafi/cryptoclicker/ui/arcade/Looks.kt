package com.hilalsafi.cryptoclicker.ui.arcade

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hilalsafi.cryptoclicker.R
import com.hilalsafi.cryptoclicker.core.SwapTile
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.games.MergeTileFace
import com.hilalsafi.cryptoclicker.ui.arcade.games.SwapTilePicture
import com.hilalsafi.cryptoclicker.ui.arcade.games.bubbleColor
import com.hilalsafi.cryptoclicker.ui.arcade.games.drawBall
import com.hilalsafi.cryptoclicker.ui.arcade.games.drawBubbleFinish
import com.hilalsafi.cryptoclicker.ui.arcade.games.drawPaddle
import com.hilalsafi.cryptoclicker.ui.arcade.games.drawShip
import com.hilalsafi.cryptoclicker.ui.arcade.games.drawShot
import com.hilalsafi.cryptoclicker.ui.arcade.games.drawTetrisBlock
import com.hilalsafi.cryptoclicker.ui.arcade.games.swapBoardColors
import com.hilalsafi.cryptoclicker.ui.design.CoinIcon
import com.hilalsafi.cryptoclicker.ui.design.Emoji
import com.hilalsafi.cryptoclicker.ui.design.tokenDrawable
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import kotlin.math.max
import kotlin.random.Random

/**
 * How each game look picked in Style is drawn (iOS: Cosmetics.swift, CosmeticBoards.swift). Looks
 * are named by `Cosmetic.rawValue`; [rememberLooks] gives the one equipped for each kind.
 */
object Looks {
    private fun rgb(r: Double, g: Double, b: Double) = Color(r.toFloat(), g.toFloat(), b.toFloat())
    private fun white(w: Double) = Color(w.toFloat(), w.toFloat(), w.toFloat())

    /** Each kind's look before anything is picked. */
    val defaults = mapOf(
        "cardBack" to "cardBackClassic", "felt" to "feltGreen", "pokerTable" to "pokerSapphire", "reels" to "reelsClassic",
        "slotsBackdrop" to "slotsVelvet", "moonRide" to "moonRocket", "moonSky" to "moonSkyDeepSpace",
        "tetris" to "tetrisClassic", "tetrisBoard" to "tetrisBoardNight", "mergeTiles" to "mergeClassic", "mergeBoard" to "mergeBoardNavy",
        "snake" to "snakeGreen", "snakeBoard" to "snakeBoardLedger", "paddle" to "paddleGold", "ball" to "ballBitcoin",
        "bubbles" to "bubblesGlossy", "bubbleBoard" to "bubbleBoardDeepSea", "pumpBoard" to "pumpExchange", "pumpCoins" to "pumpCoinsBitcoin",
        "swapTiles" to "swapRounded", "swapBoard" to "swapBoardTeal", "ship" to "shipClassic", "shots" to "shotsGold",
    )

    data class CardBack(val top: Color, val bottom: Color, val stripe: Color)

    fun cardBack(look: String): CardBack = when (look) {
        "cardBackMidnight" -> CardBack(rgb(0.12, 0.18, 0.42), rgb(0.04, 0.06, 0.18), white(0.85))
        "cardBackEmerald" -> CardBack(rgb(0.05, 0.52, 0.34), rgb(0.01, 0.25, 0.16), Palette.gold)
        "cardBackGold" -> CardBack(rgb(1.0, 0.84, 0.38), rgb(0.72, 0.48, 0.08), rgb(0.45, 0.26, 0.0))
        else -> CardBack(rgb(0.75, 0.12, 0.15), rgb(0.45, 0.05, 0.08), Color.White)
    }

    /** A Blackjack felt's middle and edge. */
    fun felt(look: String): Pair<Color, Color> = when (look) {
        "feltCrimson" -> rgb(0.55, 0.08, 0.12) to rgb(0.22, 0.02, 0.05)
        "feltBlue" -> rgb(0.10, 0.28, 0.62) to rgb(0.03, 0.08, 0.25)
        else -> rgb(0.07, 0.47, 0.27) to rgb(0.02, 0.20, 0.11)
    }

    /** The Diamond Hands table's middle and edge. */
    fun poker(look: String): Pair<Color, Color> = when (look) {
        "pokerObsidian" -> rgb(0.17, 0.13, 0.24) to rgb(0.02, 0.02, 0.04)
        "pokerRoseGold" -> rgb(0.50, 0.27, 0.27) to rgb(0.13, 0.05, 0.07)
        else -> rgb(0.10, 0.19, 0.48) to rgb(0.02, 0.04, 0.15)
    }

    /** A slot reel's face, edge to middle to edge. */
    fun reelFace(look: String): List<Color> = when (look) {
        "reelsNeon" -> listOf(rgb(0.05, 0.06, 0.16), rgb(0.12, 0.14, 0.32), rgb(0.05, 0.06, 0.16))
        "reelsGold" -> listOf(rgb(0.95, 0.85, 0.6), rgb(1.0, 0.97, 0.86), rgb(0.95, 0.85, 0.6))
        else -> listOf(white(0.82), Color.White, white(0.82))
    }

    /** The slot machine's frame, top to bottom. */
    fun reelFrame(look: String): List<Color> = when (look) {
        "reelsNeon" -> listOf(rgb(0.2, 1.0, 0.95), rgb(0.85, 0.3, 1.0))
        "reelsGold" -> listOf(rgb(1.0, 0.9, 0.5), rgb(0.75, 0.5, 0.1))
        else -> listOf(Palette.gold, lerp(Palette.gold, Palette.orange, 0.3f))
    }

    /** The Crypto Slots backdrop: its middle (at the top) and its edge. */
    fun slotsBackdrop(look: String): Pair<Color, Color> = when (look) {
        "slotsRuby" -> rgb(0.52, 0.07, 0.14) to rgb(0.13, 0.01, 0.04)
        "slotsEmerald" -> rgb(0.05, 0.40, 0.28) to rgb(0.01, 0.10, 0.07)
        else -> rgb(0.36, 0.12, 0.48) to rgb(0.09, 0.03, 0.16)
    }

    /** What rides the To the Moon chart. */
    fun moonEmoji(look: String): String = when (look) {
        "moonLambo" -> "🏎️"
        "moonSaucer" -> "🛸"
        else -> "🚀"
    }

    /** A Hash Chain board's fill, its ledger lines and its rim. */
    data class SnakeBoard(val fill: Color, val grid: Color, val rim: Color)

    fun snakeBoard(look: String): SnakeBoard = when (look) {
        "snakeBoardMatrix" -> SnakeBoard(rgb(0.0, 0.05, 0.015).copy(alpha = 0.93f), rgb(0.25, 1.0, 0.45).copy(alpha = 0.11f),
            rgb(0.25, 1.0, 0.45).copy(alpha = 0.4f))
        "snakeBoardBlueprint" -> SnakeBoard(rgb(0.05, 0.16, 0.38).copy(alpha = 0.93f), Color.White.copy(alpha = 0.13f), Color.White.copy(alpha = 0.4f))
        else -> SnakeBoard(rgb(0.03, 0.09, 0.13).copy(alpha = 0.9f), Palette.cyan.copy(alpha = 0.07f), Palette.cyan.copy(alpha = 0.3f))
    }

    /** A board's backing: its fill (top to bottom), its pattern and its rim (iOS: BoardLook). */
    data class BoardLook(val fill: List<Color>, val pattern: BoardPattern = BoardPattern.None, val rim: Color, val rimWidth: Float = 1f)

    sealed interface BoardPattern {
        data object None : BoardPattern
        /** Lines [spacing] apart. */
        data class Grid(val color: Color, val spacing: Float) : BoardPattern
        /** Dots [spacing] apart, every other row offset. */
        data class Dots(val color: Color, val spacing: Float) : BoardPattern
        /** Circuit traces: short runs with a pad at the end. */
        data class Circuit(val color: Color) : BoardPattern
    }

    /**
     * Block Chain's well, Merge Mining's board and Bubble Market's field, in the board picked in
     * Style (iOS: Cosmetic.boardLook). The first of each is the board as it always was.
     */
    fun boardLook(look: String): BoardLook = when (look) {
        // Block Chain
        "tetrisBoardCircuit" -> BoardLook(listOf(rgb(0.0, 0.11, 0.08).copy(alpha = 0.88f), rgb(0.0, 0.05, 0.035).copy(alpha = 0.88f)),
            BoardPattern.Circuit(rgb(0.3, 1.0, 0.6).copy(alpha = 0.16f)), rgb(0.3, 1.0, 0.6).copy(alpha = 0.3f))
        "tetrisBoardSynthwave" -> BoardLook(listOf(rgb(0.17, 0.04, 0.26).copy(alpha = 0.88f), rgb(0.05, 0.01, 0.11).copy(alpha = 0.88f)),
            BoardPattern.Grid(rgb(1.0, 0.35, 0.85).copy(alpha = 0.13f), 18f), rgb(1.0, 0.35, 0.85).copy(alpha = 0.35f))
        "tetrisBoardNight" -> BoardLook(listOf(rgb(0.02, 0.05, 0.1).copy(alpha = 0.7f)), rim = Color.Transparent, rimWidth = 0f)
        // Merge Mining
        "mergeBoardSlate" -> BoardLook(listOf(rgb(0.18, 0.19, 0.21).copy(alpha = 0.94f), rgb(0.09, 0.10, 0.12).copy(alpha = 0.94f)),
            BoardPattern.Dots(Color.White.copy(alpha = 0.07f), 12f), Color.White.copy(alpha = 0.3f))
        "mergeBoardRuby" -> BoardLook(listOf(rgb(0.29, 0.05, 0.14).copy(alpha = 0.93f), rgb(0.12, 0.02, 0.06).copy(alpha = 0.93f)),
            rim = rgb(1.0, 0.45, 0.6).copy(alpha = 0.45f))
        "mergeBoardNavy" -> BoardLook(listOf(rgb(0.07, 0.08, 0.16).copy(alpha = 0.88f)), rim = Palette.gold.copy(alpha = 0.35f))
        // Bubble Market
        "bubbleBoardSunset" -> BoardLook(listOf(rgb(0.24, 0.07, 0.30).copy(alpha = 0.93f), rgb(0.38, 0.12, 0.17).copy(alpha = 0.93f)),
            rim = rgb(1.0, 0.6, 0.35).copy(alpha = 0.35f))
        "bubbleBoardArctic" -> BoardLook(listOf(rgb(0.06, 0.20, 0.28).copy(alpha = 0.93f), rgb(0.02, 0.08, 0.14).copy(alpha = 0.93f)),
            BoardPattern.Dots(Color.White.copy(alpha = 0.1f), 16f), Color.White.copy(alpha = 0.3f))
        else -> BoardLook(listOf(rgb(0.05, 0.07, 0.18).copy(alpha = 0.92f)), rim = Color.White.copy(alpha = 0.15f))
    }

    /** A Merge Mining tile's backing, number and rim colours (iOS: Merge2048TileView.style). */
    data class MergeTile(val background: Color, val foreground: Color, val rim: Color)

    /** A tile in a look: Classic climbs from cool to warm to Bitcoin gold, Midnight puts each colour in a rim on a dark tile, Gold Rush runs bronze to gold to platinum. */
    fun mergeTile(value: Int, look: String): MergeTile {
        val classic = mergeClassic(value)
        return when (look) {
            "mergeMidnight" -> {
                // The classic colour as a rim and number on a dark tile (the palest deepened, and
                // gold past the Lunar Base, whose classic tile is dark already).
                val color = when {
                    value <= 4 -> rgb(0.55, 0.7, 1.0)
                    value > 2_048 -> Palette.gold
                    else -> classic.first
                }
                MergeTile(rgb(0.07, 0.08, 0.13), lerp(color, Color.White, 0.35f), color)
            }
            "mergeGold" -> {
                // Bronze, then gold, then platinum past the Lunar Base.
                val step = maxOf(1, (kotlin.math.ln(maxOf(2, value).toDouble()) / kotlin.math.ln(2.0)).toInt()) / 11.0
                val metal = if (value > 2_048) rgb(0.86, 0.88, 0.92) else rgb(0.55 + 0.45 * step, 0.33 + 0.5 * step, 0.14 + 0.16 * step)
                // White numbers on the darker bronze, brown on the brighter gold.
                MergeTile(metal, if (step < 0.5) Color.White else rgb(0.24, 0.13, 0.0), Color.White.copy(alpha = 0.45f))
            }
            else -> MergeTile(classic.first, classic.second, Color.White.copy(alpha = 0.2f))
        }
    }

    /** The Classic look: background and number, the number at least 4:1 against its tile. */
    private fun mergeClassic(value: Int): Pair<Color, Color> = when {
        value <= 2 -> rgb(0.91, 0.93, 0.97) to rgb(0.15, 0.19, 0.32)
        value == 4 -> rgb(0.80, 0.87, 0.98) to rgb(0.10, 0.17, 0.38)
        value == 8 -> rgb(0.00, 0.47, 0.52) to Color.White
        value == 16 -> rgb(0.05, 0.47, 0.27) to Color.White
        value == 32 -> rgb(0.12, 0.38, 0.84) to Color.White
        value == 64 -> rgb(0.33, 0.27, 0.84) to Color.White
        value == 128 -> rgb(0.52, 0.20, 0.78) to Color.White
        value == 256 -> rgb(0.74, 0.13, 0.49) to Color.White
        value == 512 -> rgb(0.80, 0.20, 0.12) to Color.White
        value == 1_024 -> rgb(0.72, 0.35, 0.00) to Color.White
        value == 2_048 -> Palette.gold to rgb(0.33, 0.18, 0.00)
        else -> rgb(0.13, 0.11, 0.20) to Palette.gold
    }

    /** A Pump and Dump listing slot's fill, its rim while a coin is listed, and its LISTED sign (iOS: pumpSlotColors). */
    data class PumpSlot(val fill: Color, val rim: Color, val listed: Color)

    fun pumpSlot(look: String): PumpSlot = when (look) {
        "pumpNeon" -> PumpSlot(rgb(0.04, 0.02, 0.1), rgb(1.0, 0.3, 0.85), Palette.cyan)
        "pumpGold" -> PumpSlot(rgb(0.16, 0.1, 0.03), Palette.gold, Palette.gold)
        else -> PumpSlot(rgb(0.05, 0.09, 0.16), Palette.green, Palette.green)
    }

    /** The picture Pump and Dump's coins show (iOS: pumpCoinImage). */
    fun pumpCoin(look: String): Int = when (look) {
        "pumpCoinsEthereum" -> tokenDrawable("ethereum")
        "pumpCoinsDogecoin" -> tokenDrawable("dogecoin")
        else -> R.drawable.coin_small
    }

    /** A Hash Chain block in a skin: bright at the head ([shade] 0), deeper toward the tail (1). */
    fun snakeColor(look: String, shade: Float, index: Int): Color = when (look) {
        "snakeGold" -> Color(1f - 0.25f * shade, 0.82f - 0.35f * shade, 0.25f - 0.2f * shade)
        "snakeRainbow" -> Color.hsv((index % 14) / 14f * 360f, 0.7f, 1f - 0.3f * shade)
        else -> Color(0.55f - 0.35f * shade, 0.95f - 0.35f * shade, 0.30f - 0.15f * shade)
    }
}

/** The look equipped for each kind (`CosmeticSlot.rawValue` to `Cosmetic.rawValue`). */
@Composable
fun rememberLooks(): Map<String, String> {
    WantViews("looks")
    val game = LocalGame.current
    val view by game.game.collectAsState()
    val looks = view?.looks
    return remember(looks) {
        Looks.defaults + (looks ?: emptyList()).mapNotNull { line ->
            val parts = line.split('=')
            if (parts.size == 2) parts[0] to parts[1] else null
        }
    }
}

fun Map<String, String>.look(slot: String): String = this[slot] ?: Looks.defaults[slot] ?: ""

/**
 * A board's fill and pattern in a rounded rectangle, with its rim (iOS: BoardBackdrop and the
 * board's own rim overlay). [rim] false leaves the rim off, for a board that draws its own.
 */
fun Modifier.boardBackdrop(look: Looks.BoardLook, cornerRadius: Dp, rim: Boolean = true): Modifier = drawBehind {
    val radius = CornerRadius(cornerRadius.toPx())
    val brush = if (look.fill.size == 1) SolidColor(look.fill[0]) else Brush.verticalGradient(look.fill)
    drawRoundRect(brush, cornerRadius = radius)
    val outline = Path().apply { addRoundRect(RoundRect(0f, 0f, size.width, size.height, radius)) }
    clipPath(outline) {
        when (val pattern = look.pattern) {
            Looks.BoardPattern.None -> Unit
            is Looks.BoardPattern.Grid -> {
                val spacing = pattern.spacing.dp.toPx()
                var x = spacing
                while (x < size.width) {
                    drawLine(pattern.color, Offset(x, 0f), Offset(x, size.height), 0.7.dp.toPx())
                    x += spacing
                }
                var y = spacing
                while (y < size.height) {
                    drawLine(pattern.color, Offset(0f, y), Offset(size.width, y), 0.7.dp.toPx())
                    y += spacing
                }
            }
            is Looks.BoardPattern.Dots -> {
                val spacing = pattern.spacing.dp.toPx()
                var row = 0
                var y = spacing / 2
                while (y < size.height) {
                    var x = spacing / 2 + if (row % 2 == 0) 0f else spacing / 2
                    while (x < size.width) {
                        drawCircle(pattern.color, 1.dp.toPx(), Offset(x, y))
                        x += spacing
                    }
                    row += 1
                    y += spacing
                }
            }
            is Looks.BoardPattern.Circuit -> {
                val random = kotlin.random.Random(11)
                val step = 22.dp.toPx()
                var y = step / 2
                while (y < size.height) {
                    var x = step / 2
                    while (x < size.width) {
                        if (random.nextDouble() < 0.4) {
                            val across = random.nextBoolean()
                            val run = step * (1 + random.nextInt(2))
                            val corner = if (across) Offset(x + run, y) else Offset(x, y + run)
                            val end = if (across) Offset(corner.x, corner.y + step / 2) else Offset(corner.x + step / 2, corner.y)
                            val trace = Path().apply {
                                moveTo(x, y)
                                lineTo(corner.x, corner.y)
                                lineTo(end.x, end.y)
                            }
                            drawPath(trace, pattern.color, style = Stroke(1.dp.toPx()))
                            drawCircle(pattern.color, 2.dp.toPx(), end)
                        }
                        x += step
                    }
                    y += step
                }
            }
        }
    }
    if (rim && look.rimWidth > 0f) {
        val width = look.rimWidth.dp.toPx()
        drawRoundRect(look.rim, topLeft = Offset(width / 2, width / 2), size = Size(size.width - width, size.height - width),
            cornerRadius = CornerRadius(cornerRadius.toPx() - width / 2), style = Stroke(width))
    }
}

/** A radial glow, as SwiftUI's RadialGradient from a centre with a start and end radius. */
fun DrawScope.radialGlow(center: Color, edge: Color, at: Offset, startRadius: Float, endRadius: Float) {
    val start = (startRadius / max(1f, endRadius)).coerceIn(0f, 0.99f)
    drawRect(Brush.radialGradient(0f to center, start to center, 1f to edge, center = at, radius = max(1f, endRadius)))
}

/** Baize for the card table, with a faint weave (iOS: FeltBackground). */
@Composable
fun FeltBackground(look: String, modifier: Modifier = Modifier) {
    val (center, edge) = Looks.felt(look)
    Canvas(modifier.fillMaxSize()) {
        radialGlow(center, edge, Offset(size.width / 2, size.height / 2), 30.dp.toPx(), 560.dp.toPx())
        val step = 6.dp.toPx()
        var offset = 0f
        while (offset <= size.width + size.height) {
            drawLine(Color.White.copy(alpha = 0.025f), Offset(offset, 0f), Offset(offset - size.height, size.height), 1.dp.toPx())
            offset += step
        }
    }
}

/** Deep velvet for the slot machine (iOS: VelvetBackground). */
@Composable
fun VelvetBackground(look: String, modifier: Modifier = Modifier) {
    val (center, edge) = Looks.slotsBackdrop(look)
    Canvas(modifier.fillMaxSize()) { radialGlow(center, edge, Offset(size.width / 2, 0f), 40.dp.toPx(), 760.dp.toPx()) }
}

/** Deep blue, like a video poker machine's screen (iOS: PokerBackground). */
@Composable
fun PokerBackground(look: String, modifier: Modifier = Modifier) {
    val (center, edge) = Looks.poker(look)
    Canvas(modifier.fillMaxSize()) { radialGlow(center, edge, Offset(size.width / 2, 0f), 40.dp.toPx(), 760.dp.toPx()) }
}

/** To the Moon's sky: deep space, a sunset glowing at the horizon, or an aurora over the stars (iOS: MoonSkyBackground). */
@Composable
fun MoonSkyBackground(look: String, modifier: Modifier = Modifier) {
    Canvas(modifier.fillMaxSize()) {
        when (look) {
            "moonSkySunset" -> drawRect(Brush.verticalGradient(listOf(Color(0.10f, 0.04f, 0.20f), Color(0.42f, 0.12f, 0.36f), Color(0.86f, 0.38f, 0.30f))))
            "moonSkyAurora" -> drawRect(Brush.verticalGradient(listOf(Color(0.01f, 0.04f, 0.09f), Color(0.02f, 0.10f, 0.13f))))
            else -> radialGlow(Color(0.16f, 0.12f, 0.40f), Color(0.02f, 0.02f, 0.08f), Offset(size.width / 2, 0f), 40.dp.toPx(), 820.dp.toPx())
        }
        if (look == "moonSkyAurora") {
            val bands = listOf(
                Triple(Color(0.3f, 1f, 0.6f), 0.16f to 0.05f, 0f),
                Triple(Color(0.2f, 0.9f, 0.9f), 0.24f to 0.04f, 1.6f),
                Triple(Color(0.7f, 0.4f, 1f), 0.32f to 0.035f, 3.1f),
            )
            for ((color, shape, phase) in bands) {
                val (height, wave) = shape
                val path = androidx.compose.ui.graphics.Path()
                for (step in 0..40) {
                    val x = size.width * step / 40f
                    val y = size.height * (height + wave * kotlin.math.sin(step / 40f * 2 * Math.PI.toFloat() * 1.5f + phase))
                    if (step == 0) path.moveTo(x, y) else path.lineTo(x, y)
                }
                // A wide, soft stroke stands in for the blurred band.
                val width = max(10f, size.height * 0.05f)
                drawPath(path, color.copy(alpha = 0.16f), style = androidx.compose.ui.graphics.drawscope.Stroke(width * 2.2f))
                drawPath(path, color.copy(alpha = 0.22f), style = androidx.compose.ui.graphics.drawscope.Stroke(width))
            }
        }
        val rng = Random(42)
        repeat(90) {
            val x = rng.nextFloat() * size.width
            val y = rng.nextFloat() * size.height
            val radius = (0.5f + rng.nextFloat() * 1.1f) * density
            var opacity = 0.2f + rng.nextFloat() * 0.6f
            if (look == "moonSkySunset") opacity *= max(0f, 1f - 1.6f * y / max(1f, size.height))
            drawCircle(Color.White.copy(alpha = opacity), radius, Offset(x, y))
        }
    }
}

/** A card back in the look picked in Style (iOS: CardBackFace). */
@Composable
fun CardBackFace(look: String, modifier: Modifier = Modifier) {
    val colors = Looks.cardBack(look)
    Canvas(modifier.fillMaxSize()) {
        drawRect(Brush.linearGradient(listOf(colors.top, colors.bottom), start = Offset.Zero, end = Offset(size.width, size.height)))
        val step = 8.dp.toPx()
        var offset = -size.height
        while (offset <= size.width) {
            drawLine(colors.stripe.copy(alpha = 0.14f), Offset(offset, 0f), Offset(offset + size.height, size.height), 2.dp.toPx())
            offset += step
        }
        val inset = 5.dp.toPx()
        drawRoundRect(
            colors.stripe.copy(alpha = 0.8f), topLeft = Offset(inset, inset),
            size = androidx.compose.ui.geometry.Size(size.width - inset * 2, size.height - inset * 2),
            cornerRadius = androidx.compose.ui.geometry.CornerRadius(6.dp.toPx()),
            style = androidx.compose.ui.graphics.drawscope.Stroke(1.5.dp.toPx()),
        )
    }
}

/** A card's back with the coin in the middle (iOS: CardBack). */
@Composable
fun CardBack(look: String, modifier: Modifier = Modifier, coinSize: Float = 30f) {
    Box(modifier, contentAlignment = Alignment.Center) {
        CardBackFace(look)
        CoinIcon(size = coinSize.dp)
    }
}

/**
 * A small picture of a look, for the Style sheet (iOS: CosmeticPreview).
 */
@Composable
fun CosmeticPreview(slot: String, look: String, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(10.dp)
    Box(modifier.size(56.dp, 50.dp), contentAlignment = Alignment.Center) {
        when (slot) {
            "cardBack" -> Box(Modifier.size(34.dp, 48.dp).clip(RoundedCornerShape(5.dp))) { CardBackFace(look) }
            "felt" -> PreviewTile(shape) { FeltBackground(look) }
            "pokerTable" -> PreviewTile(shape) {
                PokerBackground(look)
                Emoji("💎", 20.sp, Modifier.align(Alignment.Center))
            }
            "reels" -> Row(
                Modifier.border(2.5.dp, Brush.verticalGradient(Looks.reelFrame(look)), RoundedCornerShape(7.dp)).padding(4.dp),
                horizontalArrangement = Arrangement.spacedBy(2.dp),
            ) {
                repeat(3) {
                    Box(Modifier.size(12.dp, 36.dp).clip(RoundedCornerShape(3.dp)).background(Brush.verticalGradient(Looks.reelFace(look))))
                }
            }
            "moonRide" -> PreviewTile(shape) {
                Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Color(0.16f, 0.12f, 0.4f), Color(0.02f, 0.02f, 0.08f)))))
                Emoji(Looks.moonEmoji(look), 28.sp, Modifier.align(Alignment.Center))
            }
            "slotsBackdrop" -> PreviewTile(shape) {
                VelvetBackground(look)
                Emoji("🎰", 20.sp, Modifier.align(Alignment.Center))
            }
            "moonSky" -> PreviewTile(shape) { MoonSkyBackground(look) }
            // Five blocks of the chain, tail to head.
            "snake" -> Row(Modifier.size(52.dp, 48.dp), horizontalArrangement = Arrangement.spacedBy(1.dp, Alignment.CenterHorizontally),
                verticalAlignment = Alignment.CenterVertically) {
                repeat(5) { index ->
                    Box(Modifier.size(9.dp, 12.dp).clip(RoundedCornerShape(3.dp)).background(Looks.snakeColor(look, (4 - index) / 4f, 4 - index)))
                }
            }
            "snakeBoard" -> {
                val board = Looks.snakeBoard(look)
                Canvas(Modifier.size(48.dp).clip(shape).background(board.fill).border(1.dp, board.rim, shape)) {
                    val grid = board.grid.copy(alpha = (board.grid.alpha * 3).coerceAtMost(1f))
                    for (step in 1 until 4) {
                        val at = size.width * step / 4
                        drawLine(grid, Offset(at, 0f), Offset(at, size.height), 0.8.dp.toPx())
                        drawLine(grid, Offset(0f, at), Offset(size.width, at), 0.8.dp.toPx())
                    }
                }
            }
            // Four pieces in the skin: I, T, L and O.
            "tetris" -> {
                val measurer = rememberTextMeasurer()
                Canvas(Modifier.size(48.dp)) {
                    val cell = size.width / 3
                    listOf(0 to 1, 1 to 1, 2 to 1, 1 to 0).zip(listOf(1, 3, 7, 2)).forEach { (spot, kind) ->
                        val frame = androidx.compose.ui.geometry.Rect(Offset(spot.first * cell, spot.second * cell + cell / 2), Size(cell, cell))
                        drawTetrisBlock(kind, frame, cell, look, measurer)
                    }
                }
            }
            // The paddle, with a coin over it, and a ball (iOS: PaddlePreview and the ball's preview).
            "paddle", "ball" -> {
                val coin = ImageBitmap.imageResource(R.drawable.coin_small)
                Canvas(Modifier.size(48.dp).clip(shape).background(Color(0.06f, 0.06f, 0.12f))) {
                    if (slot == "ball") {
                        drawBall(look, center, size.width * 0.21f, coin)
                    } else {
                        drawPaddle(look, androidx.compose.ui.geometry.Rect(Offset(size.width * 0.12f, size.height * 0.66f), Size(size.width * 0.76f, size.height * 0.14f)))
                        val side = 14.dp.roundToPx()
                        drawImage(
                            coin, IntOffset.Zero, IntSize(coin.width, coin.height),
                            IntOffset((size.width / 2).toInt() - side / 2, (size.height * 0.28f).toInt()), IntSize(side, side),
                        )
                    }
                }
            }
            // The ship in its look, and three of its shots (iOS: the ship's and the shots' previews).
            "ship" -> Canvas(Modifier.size(48.dp).clip(shape).background(Color(0.05f, 0.03f, 0.14f))) {
                drawShip(look, androidx.compose.ui.geometry.Rect(Offset(size.width * 0.18f, size.height * 0.12f), Size(size.width * 0.64f, size.height * 0.62f)))
            }
            "shots" -> Canvas(Modifier.size(48.dp).clip(shape).background(Color(0.03f, 0.02f, 0.09f))) {
                listOf(0.3f, 0.5f, 0.7f).forEachIndexed { index, x ->
                    drawShot(look, Offset(size.width * x, size.height * (0.2f + 0.18f * (index % 2)) + 7.dp.toPx()), 4.dp.toPx(), 14.dp.toPx())
                }
            }
            // Three bubbles in the finish (iOS: BubblesPreview).
            "bubbles" -> Canvas(Modifier.size(48.dp).clip(shape).background(Color(0.05f, 0.07f, 0.18f))) {
                listOf(0.3f to 0.38f, 0.7f to 0.38f, 0.5f to 0.72f).forEachIndexed { index, (x, y) ->
                    drawBubbleFinish(look, bubbleColor(index * 2 + 1), Offset(size.width * x, size.height * y), size.width * 0.19f)
                }
            }
            // Two tokens on their backing, and the board's squares (iOS: SwapTilesPreview and the board's preview).
            "swapTiles" -> Row(Modifier.size(52.dp, 48.dp), horizontalArrangement = Arrangement.spacedBy(1.dp), verticalAlignment = Alignment.CenterVertically) {
                SwapTilePicture(SwapTile(0, 0, 0, 0, null, false), 24.dp, look)
                SwapTilePicture(SwapTile(2, 0, 0, 2, null, false), 24.dp, look)
            }
            "swapBoard" -> {
                val (fill, checker, rim) = swapBoardColors(look, arcadeTint("tokenSwap"))
                Canvas(Modifier.size(48.dp).clip(shape).background(fill).border(1.dp, rim, shape)) {
                    val cell = size.width / 4
                    for (row in 0 until 4) {
                        for (column in 0 until 4) {
                            if ((row + column) % 2 == 0) drawRect(checker.copy(alpha = minOf(1f, checker.alpha * 2)), Offset(column * cell, row * cell), Size(cell, cell))
                        }
                    }
                }
            }
            // Four miners: 2, 64, 512 and 2,048.
            "mergeTiles" -> Column(Modifier.size(48.dp), verticalArrangement = Arrangement.spacedBy(3.dp, Alignment.CenterVertically),
                horizontalAlignment = Alignment.CenterHorizontally) {
                listOf(listOf(2, 64), listOf(512, 2_048)).forEach { pair ->
                    Row(horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                        pair.forEach { value -> MergeTileFace(value, look, 22.dp, showsValue = false) }
                    }
                }
            }
            // Four slots, two listed, one with a coin.
            "pumpBoard" -> Column(Modifier.size(48.dp), verticalArrangement = Arrangement.spacedBy(3.dp, Alignment.CenterVertically),
                horizontalAlignment = Alignment.CenterHorizontally) {
                val slot = Looks.pumpSlot(look)
                for (row in 0 until 2) {
                    Row(horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                        for (column in 0 until 2) {
                            Box(
                                Modifier.size(21.dp).clip(RoundedCornerShape(4.dp)).background(slot.fill)
                                    .border(1.2.dp, if (row == column) slot.rim else Color.White.copy(alpha = 0.15f), RoundedCornerShape(4.dp)),
                                contentAlignment = Alignment.Center,
                            ) {
                                if (row == 0 && column == 0) {
                                    Image(painterResource(R.drawable.coin_small), null, Modifier.padding(3.dp).fillMaxSize())
                                }
                            }
                        }
                    }
                }
            }
            "pumpCoins" -> Box(Modifier.size(48.dp).clip(shape).background(Color(0.05f, 0.09f, 0.16f)).padding(9.dp)) {
                Image(painterResource(Looks.pumpCoin(look)), null, Modifier.fillMaxSize())
            }
            "tetrisBoard", "mergeBoard", "bubbleBoard" -> {
                val board = Looks.boardLook(look)
                Box(Modifier.size(48.dp).boardBackdrop(board.copy(rim = if (board.rimWidth > 0f) board.rim else Color.White.copy(alpha = 0.15f), rimWidth = 1f), 10.dp))
            }
            else -> PreviewTile(shape) {
                Box(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(Palette.arcade, Palette.indigo))))
            }
        }
    }
}

@Composable
private fun PreviewTile(shape: RoundedCornerShape, content: @Composable BoxScope.() -> Unit) {
    Box(Modifier.size(48.dp).clip(shape), content = content)
}
