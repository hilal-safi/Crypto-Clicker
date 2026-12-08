package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.VectorConverter
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AcUnit
import androidx.compose.material.icons.rounded.AutoAwesome
import androidx.compose.material.icons.rounded.Link
import androidx.compose.material.icons.rounded.LocalFireDepartment
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.rememberVectorPainter
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.imageResource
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
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.core.SwapBlast
import com.hilalsafi.cryptoclicker.core.SwapCell
import com.hilalsafi.cryptoclicker.core.SwapTile
import com.hilalsafi.cryptoclicker.core.SwapWave
import com.hilalsafi.cryptoclicker.core.TokenSwapFrame
import com.hilalsafi.cryptoclicker.ui.design.tokenDrawable
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sin

// The Token Swap board (iOS: TokenSwapBoard.swift): tiles that slide and fall (each keeps its
// identity, so it moves from cell to cell), the obstacles on their cells, and short effects for
// what each wave did. Drag a token onto a neighbor to swap, or tap one and then the other.

/** The board's size, in cells. */
internal const val SWAP_SIZE = 8

/** The tokens, in kind order (iOS: TokenSwapGame.tokens). */
internal val swapTokens = listOf("bitcoin", "ethereum", "solana", "dogecoin", "xrp", "cardano")

/** The token colours, in kind order (iOS: TokenSwapPalette.tints). */
private val swapTints = listOf(
    Color(0.97f, 0.58f, 0.10f), Color(0.45f, 0.48f, 0.90f), Color(0.62f, 0.30f, 0.95f),
    Color(0.86f, 0.70f, 0.22f), Color(0.60f, 0.66f, 0.72f), Color(0.15f, 0.45f, 0.95f),
)

internal fun swapTint(kind: Int?): Color = kind?.let { swapTints[it.mod(swapTints.size)] } ?: Color.White

/** Every colour at once, for a Color Clear (iOS: TokenSwapPalette.rainbow). */
private val rainbow = listOf(
    systemRed, systemOrange, systemYellow, systemGreen, systemCyan, Color(0f, 0.478f, 1f), Color(0.686f, 0.322f, 0.871f), systemRed,
)

/** The board's fill, lighter squares and rim in a look (iOS: Cosmetic.swapBoardColors). */
internal fun swapBoardColors(look: String, tint: Color): Triple<Color, Color, Color> = when (look) {
    "swapBoardMidnight" -> Triple(
        Color(0.04f, 0.05f, 0.17f).copy(alpha = 0.9f), Color(0.55f, 0.65f, 1f).copy(alpha = 0.08f), Color(0.5f, 0.55f, 1f).copy(alpha = 0.6f),
    )
    "swapBoardWalnut" -> Triple(Color(0.21f, 0.12f, 0.06f).copy(alpha = 0.92f), Color(1f, 0.85f, 0.6f).copy(alpha = 0.08f), Palette.gold.copy(alpha = 0.55f))
    else -> Triple(Color(0.03f, 0.12f, 0.11f).copy(alpha = 0.85f), Color.White.copy(alpha = 0.05f), tint.copy(alpha = 0.6f))
}

/** What the tiles draw with: the tokens' pictures, and the icons on specials and obstacles. */
internal class SwapArt(
    val tokens: List<ImageBitmap>,
    val flame: Painter,
    val sparkles: Painter,
    val snowflake: Painter,
    val link: Painter,
    val measurer: TextMeasurer,
)

@Composable
internal fun rememberSwapArt(): SwapArt {
    val tokens = swapTokens.map { ImageBitmap.imageResource(tokenDrawable(it)) }
    val flame = rememberVectorPainter(Icons.Rounded.LocalFireDepartment)
    val sparkles = rememberVectorPainter(Icons.Rounded.AutoAwesome)
    val snowflake = rememberVectorPainter(Icons.Rounded.AcUnit)
    val link = rememberVectorPainter(Icons.Rounded.Link)
    val measurer = rememberTextMeasurer(cacheSize = 24)
    return remember(tokens, flame, sparkles, snowflake, link, measurer) { SwapArt(tokens, flame, sparkles, snowflake, link, measurer) }
}

private fun DrawScope.drawPicture(image: ImageBitmap, center: Offset, side: Float) {
    val whole = side.roundToInt().coerceAtLeast(1)
    drawImage(
        image, IntOffset.Zero, IntSize(image.width, image.height),
        IntOffset((center.x - whole / 2f).roundToInt(), (center.y - whole / 2f).roundToInt()), IntSize(whole, whole),
    )
}

private fun DrawScope.drawTinted(icon: Painter, center: Offset, side: Float, color: Color) {
    translate(center.x - side / 2, center.y - side / 2) {
        with(icon) { draw(Size(side, side), colorFilter = ColorFilter.tint(color)) }
    }
}

/** A double-headed arrow across (or down) the tile, white with a dark edge (iOS: rocketArrows). */
private fun DrawScope.drawRocketArrow(center: Offset, length: Float, across: Boolean) {
    val half = length / 2
    val head = length * 0.28f
    val path = Path().apply {
        if (across) {
            moveTo(center.x - half, center.y)
            lineTo(center.x + half, center.y)
            moveTo(center.x - half + head, center.y - head)
            lineTo(center.x - half, center.y)
            lineTo(center.x - half + head, center.y + head)
            moveTo(center.x + half - head, center.y - head)
            lineTo(center.x + half, center.y)
            lineTo(center.x + half - head, center.y + head)
        } else {
            moveTo(center.x, center.y - half)
            lineTo(center.x, center.y + half)
            moveTo(center.x - head, center.y - half + head)
            lineTo(center.x, center.y - half)
            lineTo(center.x + head, center.y - half + head)
            moveTo(center.x - head, center.y + half - head)
            lineTo(center.x, center.y + half)
            lineTo(center.x + head, center.y + half - head)
        }
    }
    val width = length * 0.16f
    drawPath(path, Color.Black.copy(alpha = 0.6f), style = Stroke(width * 1.8f, cap = StrokeCap.Round, join = StrokeJoin.Round))
    drawPath(path, Color.White, style = Stroke(width, cap = StrokeCap.Round, join = StrokeJoin.Round))
}

/**
 * One tile filling [cell] (iOS: TokenSwapTileView): a token on its backing in the look picked in
 * Style (maybe carrying a special), a Color Clear, or a gold bar. [spin] turns a propeller's
 * blades, in turns.
 */
internal fun DrawScope.drawSwapTile(tile: SwapTile, cell: Rect, look: String, art: SwapArt, spin: Float = 0f) {
    val s = cell.width
    val piece = Rect(cell.left + s * 0.05f, cell.top + s * 0.05f, cell.right - s * 0.05f, cell.bottom - s * 0.05f)
    val corner = CornerRadius(s * 0.24f)
    when {
        tile.isGold -> drawGoldBar(cell.center, s, art)
        tile.power == "colorClear" -> {
            halo(Color.White.copy(alpha = 0.7f), cell.center, s * 0.62f)
            drawRoundRect(Color.White.copy(alpha = 0.18f), piece.topLeft, piece.size, corner)
            val radius = s * 0.33f
            drawCircle(Brush.sweepGradient(rainbow, cell.center), radius, cell.center)
            drawCircle(Brush.radialGradient(listOf(Color.White.copy(alpha = 0.9f), Color.Transparent), cell.center, s * 0.22f), radius, cell.center)
            drawTinted(art.sparkles, cell.center, s * 0.34f, Color.White)
        }
        else -> {
            val tint = swapTint(tile.kind)
            val token = art.tokens[(tile.kind ?: 0).mod(art.tokens.size)]
            val strength = if (tile.power == null) 0.26f else 0.5f
            if (tile.power != null) halo(tint.copy(alpha = 0.8f), cell.center, s * 0.62f)
            // What the token sits on: a rounded square, a glossy bubble, or a cut gem.
            when (look) {
                "swapBubbles" -> {
                    val radius = piece.width / 2 - s * 0.02f
                    drawCircle(
                        Brush.radialGradient(
                            listOf(lerp(tint, Color.White, 0.35f).copy(alpha = strength + 0.25f), tint.copy(alpha = strength)),
                            Offset(piece.left + piece.width * 0.35f, piece.top + piece.height * 0.3f), s * 0.55f,
                        ),
                        radius, cell.center,
                    )
                    drawCircle(Color.White.copy(alpha = 0.25f), radius - 0.5.dp.toPx(), cell.center, style = Stroke(1.dp.toPx()))
                }
                "swapGems" -> {
                    val inset = piece.width * 0.22f
                    val gem = Path().apply {
                        moveTo(piece.left + inset, piece.top)
                        lineTo(piece.right - inset, piece.top)
                        lineTo(piece.right, piece.top + inset)
                        lineTo(piece.right, piece.bottom - inset)
                        lineTo(piece.right - inset, piece.bottom)
                        lineTo(piece.left + inset, piece.bottom)
                        lineTo(piece.left, piece.bottom - inset)
                        lineTo(piece.left, piece.top + inset)
                        close()
                    }
                    drawPath(
                        gem,
                        Brush.verticalGradient(
                            listOf(
                                lerp(tint, Color.White, 0.3f).copy(alpha = strength + 0.3f), tint.copy(alpha = strength + 0.1f),
                                lerp(tint, Color.Black, 0.3f).copy(alpha = strength + 0.2f),
                            ),
                            piece.top, piece.bottom,
                        ),
                    )
                    drawPath(gem, Color.White.copy(alpha = 0.35f), style = Stroke(1.dp.toPx()))
                }
                else -> drawRoundRect(tint.copy(alpha = strength), piece.topLeft, piece.size, corner)
            }
            when (tile.power) {
                "bomb" -> {
                    // A round bomb in the token's colour, with a lit fuse.
                    val center = Offset(cell.center.x, cell.center.y + s * 0.05f)
                    val radius = s * 0.31f
                    drawCircle(
                        Brush.radialGradient(listOf(Color(0.35f, 0.35f, 0.35f), Color(0.06f, 0.06f, 0.06f)), Offset(center.x - radius, center.y - radius), s * 0.45f),
                        radius, center,
                    )
                    drawCircle(tint, radius - s * 0.035f, center, style = Stroke(s * 0.07f))
                    drawTinted(art.flame, Offset(cell.center.x + s * 0.2f, cell.center.y - s * 0.27f), s * 0.24f, Color(1f, 0.55f, 0.1f))
                }
                "rocketAcross", "rocketDown" -> {
                    val across = tile.power == "rocketAcross"
                    // Stripes along the rocket's line, so its direction reads at a glance.
                    for (index in 0 until 3) {
                        val offset = (index - 1) * piece.width * 0.22f
                        val stripe = if (across) {
                            Rect(Offset(piece.left + piece.width * 0.08f, piece.center.y + offset - 1.5.dp.toPx()), Size(piece.width * 0.84f, 3.dp.toPx()))
                        } else {
                            Rect(Offset(piece.center.x + offset - 1.5.dp.toPx(), piece.top + piece.height * 0.08f), Size(3.dp.toPx(), piece.height * 0.84f))
                        }
                        drawRoundRect(Color.White.copy(alpha = 0.45f), stripe.topLeft, stripe.size, CornerRadius(1.5.dp.toPx()))
                    }
                    drawPicture(token, cell.center, s * 0.5f)
                    val arrowAt = if (across) Offset(piece.center.x, piece.bottom - s * 0.13f) else Offset(piece.right - s * 0.13f, piece.center.y)
                    drawRocketArrow(arrowAt, s * 0.32f, across)
                }
                "propeller" -> {
                    drawPicture(token, Offset(cell.center.x, cell.center.y + s * 0.06f), s * 0.5f)
                    // Three blades over the token, spinning.
                    val hub = Offset(cell.center.x, cell.center.y - s * 0.24f)
                    for (index in 0 until 3) {
                        rotate(index * 120f + spin * 360f, hub) {
                            val blade = Rect(Offset(hub.x - s * 0.06f, hub.y - s * 0.13f - s * 0.15f), Size(s * 0.12f, s * 0.3f))
                            drawRoundRect(Color.Black.copy(alpha = 0.3f), blade.topLeft + Offset(0f, 1f), blade.size, CornerRadius(s * 0.06f))
                            drawRoundRect(Color.White, blade.topLeft, blade.size, CornerRadius(s * 0.06f))
                        }
                    }
                    drawCircle(tint, s * 0.05f, hub)
                }
                else -> drawPicture(token, cell.center, s * 0.64f)
            }
            if (tile.power != null) {
                drawRoundRect(
                    Brush.sweepGradient(listOf(Color.White, tint, Palette.gold, Color.White), cell.center),
                    Offset(piece.left + 1.dp.toPx(), piece.top + 1.dp.toPx()), Size(piece.width - 2.dp.toPx(), piece.height - 2.dp.toPx()),
                    corner, style = Stroke(2.dp.toPx()),
                )
            }
        }
    }
}

/** A gold bar to bring down to the bottom row (iOS: GoldBarView). */
internal fun DrawScope.drawGoldBar(center: Offset, s: Float, art: SwapArt) {
    halo(systemYellow.copy(alpha = 0.6f), center, s * 0.55f)
    val width = s * 0.78f
    val height = s * 0.46f
    val top = center.y - height / 2
    val left = center.x - width / 2
    val inset = width * 0.14f
    val bar = Path().apply {
        moveTo(left + inset, top)
        lineTo(left + width - inset, top)
        lineTo(left + width, top + height)
        lineTo(left, top + height)
        close()
    }
    drawPath(bar, Brush.verticalGradient(listOf(Color(1f, 0.93f, 0.55f), Color(0.92f, 0.66f, 0.08f), Color(0.62f, 0.40f, 0.02f)), top, top + height))
    drawPath(bar, Color(0.5f, 0.32f, 0f), style = Stroke(1.5.dp.toPx()))
    val label = art.measurer.measure("GOLD", TextStyle(fontSize = (s * 0.14f).toSp(), fontWeight = FontWeight.Black, color = Color(0.45f, 0.28f, 0f)))
    drawText(label, topLeft = Offset(center.x - label.size.width / 2f, center.y - label.size.height / 2f))
}

/** A crate filling a cell (iOS: CrateView): wood, then banded with steel, then all steel, by layers left. */
internal fun DrawScope.drawCrate(cell: Rect, layers: Int, art: SwapArt) {
    val s = cell.width
    val box = Rect(cell.left + s * 0.05f, cell.top + s * 0.05f, cell.right - s * 0.05f, cell.bottom - s * 0.05f)
    val corner = CornerRadius(s * 0.12f)
    val wood = if (layers >= 3) Color(0.42f, 0.45f, 0.5f) else Color(0.62f, 0.41f, 0.2f)
    drawRoundRect(Brush.verticalGradient(listOf(lerp(wood, Color.White, 0.12f), lerp(wood, Color.Black, 0.08f)), box.top, box.bottom), box.topLeft, box.size, corner)
    // Planks, and a cross brace.
    for (index in 1 until 3) {
        val y = box.top + box.height * index / 3
        drawLine(Color.Black.copy(alpha = 0.25f), Offset(box.left, y), Offset(box.right, y), 1.5.dp.toPx())
    }
    drawLine(
        Color.Black.copy(alpha = 0.3f), Offset(box.left + box.width * 0.12f, box.top + box.height * 0.12f),
        Offset(box.left + box.width * 0.88f, box.top + box.height * 0.88f), 3.dp.toPx(),
    )
    if (layers >= 2) {
        val band = s * 0.08f
        drawRoundRect(
            Color(0.78f, 0.78f, 0.78f), Offset(box.left + band / 2, box.top + band / 2), Size(box.width - band, box.height - band), corner,
            style = Stroke(band),
        )
    }
    if (layers > 1) {
        val label = art.measurer.measure("$layers", TextStyle(fontSize = (s * 0.2f).toSp(), fontWeight = FontWeight.Black, color = Color.White))
        val padding = s * 0.05f
        val badge = Rect(
            Offset(box.right - s * 0.08f - label.size.width - padding * 2, box.bottom - s * 0.08f - label.size.height),
            Size(label.size.width + padding * 2, label.size.height.toFloat()),
        )
        drawRoundRect(Color.Black.copy(alpha = 0.55f), badge.topLeft, badge.size, CornerRadius(badge.height / 2))
        drawText(label, topLeft = Offset(badge.left + padding, badge.top))
    }
}

/** Ice over a frozen tile (thicker with two layers) and a chain across a chained one (iOS: ObstacleOverlay). */
internal fun DrawScope.drawObstacle(cell: Rect, ice: Int, chained: Boolean, art: SwapArt) {
    val s = cell.width
    val frame = Rect(cell.left + s * 0.04f, cell.top + s * 0.04f, cell.right - s * 0.04f, cell.bottom - s * 0.04f)
    if (ice > 0) {
        val corner = CornerRadius(s * 0.2f)
        drawRoundRect(
            Brush.linearGradient(
                listOf(Color(0.8f, 0.95f, 1f).copy(alpha = if (ice > 1) 0.72f else 0.5f), Color(0.55f, 0.8f, 1f).copy(alpha = if (ice > 1) 0.6f else 0.35f)),
                frame.topLeft, frame.bottomRight,
            ),
            frame.topLeft, frame.size, corner,
        )
        val rim = if (ice > 1) 3.dp.toPx() else 1.5.dp.toPx()
        drawRoundRect(
            Color.White.copy(alpha = 0.85f), Offset(frame.left + rim / 2, frame.top + rim / 2), Size(frame.width - rim, frame.height - rim), corner,
            style = Stroke(rim),
        )
        drawTinted(art.snowflake, Offset(frame.left + s * 0.06f + s * 0.11f, frame.top + s * 0.06f + s * 0.11f), s * 0.22f, Color.White)
    }
    if (chained) {
        rotate(-35f, cell.center) {
            drawTinted(art.link, cell.center + Offset(1.dp.toPx(), 1.5.dp.toPx()), s * 0.56f, Color.Black.copy(alpha = 0.6f))
            drawTinted(art.link, cell.center, s * 0.56f, Color(0.85f, 0.85f, 0.85f))
        }
    }
}

/** A refused swap's wiggle: each tile leans toward the other. */
internal data class SwapNudge(val first: Int, val second: Int, val dRow: Int, val dColumn: Int)

/** Something a wave did, drawn over the board for a moment (iOS: BoardEffect). */
internal class BoardEffect(val kind: String, val blast: SwapBlast?, val row: Int, val column: Int, val born: Long) {
    val duration: Long = when (kind) {
        "flight" -> 500_000_000L
        "made", "gold" -> 600_000_000L
        else -> 400_000_000L
    }

    companion object {
        /** Effects for one wave. */
        fun of(wave: SwapWave, now: Long): List<BoardEffect> {
            val effects = mutableListOf<BoardEffect>()
            for (blast in wave.blasts) effects += BoardEffect(blast.power, blast, blast.row, blast.column, now)
            for (index in 0 until wave.made.size / 2) effects += BoardEffect("made", null, wave.made[index * 2], wave.made[index * 2 + 1], now)
            for (index in 0 until wave.obstacles.size / 2) {
                effects += BoardEffect("crack", null, wave.obstacles[index * 2], wave.obstacles[index * 2 + 1], now)
            }
            for (column in wave.gold) effects += BoardEffect("gold", null, SWAP_SIZE - 1, column, now)
            return effects
        }
    }
}

/** "+120" or "Chain ×3" floating up from where a wave cleared, in cells across and down. */
internal class BoardPopup(val text: String, val x: Float, val y: Float, val isBig: Boolean, val born: Long)

/** A tile that was just cleared, shrinking away where it was. */
private class LeavingTile(val tile: SwapTile, val born: Long)

/**
 * The board (iOS: TokenSwapBoardView): its checkerboard in the look picked in Style, crates,
 * tiles, ice and chains, then the effects and floating points. A tile slides to its new cell and
 * new ones fall in from above; cleared ones shrink away.
 */
@Composable
internal fun TokenSwapBoard(
    frame: TokenSwapFrame,
    tileLook: String,
    boardLook: String,
    tint: Color,
    selected: Pair<Int, Int>?,
    refused: Set<Int>,
    nudge: SwapNudge?,
    effects: List<BoardEffect>,
    popups: List<BoardPopup>,
    reduceMotion: Boolean,
    isInteractive: Boolean,
    onSwap: (Pair<Int, Int>, Pair<Int, Int>) -> Unit,
    onTap: (Pair<Int, Int>) -> Unit,
    modifier: Modifier = Modifier,
) {
    val art = rememberSwapArt()
    val (fill, checker, rim) = swapBoardColors(boardLook, tint)
    val interactive by rememberUpdatedState(isInteractive)
    val swap by rememberUpdatedState(onSwap)
    val tap by rememberUpdatedState(onTap)
    // New tiles fall in only when a wave brought them, not when a game is dealt.
    val waveNumber = frame.wave?.number ?: 0
    val lastWave = remember { intArrayOf(-1) }
    val freshWave = lastWave[0] in 0 until waveNumber
    lastWave[0] = waveNumber
    val leaving = remember { mutableStateListOf<LeavingTile>() }
    val previous = remember { mutableMapOf<Int, SwapTile>() }
    LaunchedEffect(frame.tiles) {
        val now = System.nanoTime()
        val current = frame.tiles.associateBy { it.id }
        if (freshWave && !reduceMotion) previous.values.filter { it.id !in current }.forEach { leaving += LeavingTile(it, now) }
        previous.clear()
        previous.putAll(current)
    }
    // A clock for the effects, floating points and cleared tiles while there are any.
    var clock by remember { mutableLongStateOf(0L) }
    val newest = maxOf(effects.maxOfOrNull { it.born } ?: 0L, popups.maxOfOrNull { it.born } ?: 0L, leaving.maxOfOrNull { it.born } ?: 0L)
    LaunchedEffect(newest) {
        while (newest > 0L) {
            withFrameNanos { clock = it }
            val now = System.nanoTime()
            leaving.removeAll { now - it.born > 260_000_000L }
            if (leaving.isEmpty() && effects.none { now - it.born < it.duration } && popups.none { now - it.born < 900_000_000L }) break
        }
    }
    BoxWithConstraints(modifier, contentAlignment = androidx.compose.ui.Alignment.Center) {
        val side = minOf(maxWidth, maxHeight)
        val cellDp = side / SWAP_SIZE
        val cell = with(LocalDensity.current) { cellDp.toPx() }
        val shape = RoundedCornerShape(18.dp)
        Box(
            Modifier
                .size(side)
                .clip(shape)
                .background(fill)
                .border(1.dp, rim, shape)
                .pointerInput(Unit) {
                    // Drag a token toward a neighbor to swap them; a touch that barely moves is a tap.
                    awaitEachGesture {
                        val down = awaitFirstDown(requireUnconsumed = false)
                        if (!interactive) return@awaitEachGesture
                        val from = (down.position.y / cell).toInt() to (down.position.x / cell).toInt()
                        if (from.first !in 0 until SWAP_SIZE || from.second !in 0 until SWAP_SIZE) return@awaitEachGesture
                        var swapped = false
                        while (true) {
                            val event = awaitPointerEvent()
                            val change = event.changes.firstOrNull { it.id == down.id } ?: break
                            if (!swapped) {
                                val dx = change.position.x - down.position.x
                                val dy = change.position.y - down.position.y
                                if (max(abs(dx), abs(dy)) > cell * 0.35f) {
                                    swapped = true
                                    val to = if (abs(dx) > abs(dy)) from.first to from.second + if (dx > 0) 1 else -1
                                    else from.first + (if (dy > 0) 1 else -1) to from.second
                                    if (interactive) swap(from, to)
                                }
                            }
                            change.consume()
                            if (!change.pressed) break
                        }
                        if (!swapped && interactive) tap(from)
                    }
                },
        ) {
            // The lighter squares, and the crates under everything.
            Canvas(Modifier.matchParentSize()) {
                for (row in 0 until SWAP_SIZE) {
                    for (column in 0 until SWAP_SIZE) {
                        if ((row + column) % 2 == 0) drawRect(checker, Offset(column * cell, row * cell), Size(cell, cell))
                    }
                }
                for (spot in frame.cells) {
                    if (spot.crate > 0) drawCrate(Rect(Offset(spot.column * cell, spot.row * cell), Size(cell, cell)), spot.crate, art)
                }
            }
            for (tile in frame.tiles) {
                key(tile.id) {
                    SwapTileSprite(
                        tile, cell, cellDp, tileLook, art, fallIn = freshWave, reduceMotion = reduceMotion,
                        isSelected = selected == tile.row to tile.column, isRefused = tile.id in refused,
                        isHinted = hinted(frame, tile), nudge = nudge, frame = frame,
                        onSwap = { to -> swap(tile.row to tile.column, to) },
                    )
                }
            }
            // Ice and chains over their tiles, what's leaving, the effects and the floating points.
            Canvas(Modifier.matchParentSize()) {
                if (clock < 0L) return@Canvas
                val now = System.nanoTime()
                for (spot in frame.cells) {
                    if (spot.ice > 0 || spot.chained) drawObstacle(Rect(Offset(spot.column * cell, spot.row * cell), Size(cell, cell)), spot.ice, spot.chained, art)
                }
                for (gone in leaving) {
                    val progress = ((now - gone.born) / 260_000_000f).coerceIn(0f, 1f)
                    if (progress >= 1f) continue
                    val scale = 1f - 0.8f * progress
                    val center = Offset((gone.tile.column + 0.5f) * cell, (gone.tile.row + 0.5f) * cell)
                    val side2 = cell * scale
                    drawContext.canvas.saveLayer(Rect(Offset.Zero, size), androidx.compose.ui.graphics.Paint().apply { alpha = 1f - progress })
                    drawSwapTile(gone.tile, Rect(Offset(center.x - side2 / 2, center.y - side2 / 2), Size(side2, side2)), tileLook, art)
                    drawContext.canvas.restore()
                }
                for (effect in effects) {
                    val progress = ((now - effect.born).toFloat() / effect.duration).coerceIn(0f, 1f)
                    if (progress < 1f) drawBoardEffect(effect, progress, cell, art, reduceMotion)
                }
                for (popup in popups) {
                    val age = (now - popup.born) / 1e9f
                    if (age < 0f || age >= 0.9f) continue
                    val text = art.measurer.measure(
                        popup.text,
                        TextStyle(
                            fontSize = (cell * if (popup.isBig) 0.5f else 0.38f).toSp(), fontWeight = FontWeight.Black,
                            color = if (popup.isBig) Palette.gold else Color.White, shadow = Shadow(Color.Black.copy(alpha = 0.6f), blurRadius = 6f),
                        ),
                    )
                    val y = popup.y * cell - if (reduceMotion) 0f else age * cell * 0.9f
                    drawText(text, topLeft = Offset(popup.x * cell - text.size.width / 2f, y - text.size.height / 2f), alpha = 1f - age / 0.9f)
                }
            }
        }
    }
}

private fun hinted(frame: TokenSwapFrame, tile: SwapTile): Boolean {
    for (index in 0 until frame.hint.size / 2) {
        if (frame.hint[index * 2] == tile.row && frame.hint[index * 2 + 1] == tile.column) return true
    }
    return false
}

/** One tile on the board, sliding to its cell: outlined while picked, refused or hinted. */
@Composable
private fun SwapTileSprite(
    tile: SwapTile, cell: Float, cellDp: Dp, look: String, art: SwapArt, fallIn: Boolean, reduceMotion: Boolean,
    isSelected: Boolean, isRefused: Boolean, isHinted: Boolean, nudge: SwapNudge?, frame: TokenSwapFrame,
    onSwap: (Pair<Int, Int>) -> Unit,
) {
    val target = Offset(tile.column * cell, tile.row * cell)
    val position = remember { Animatable(if (fallIn && !reduceMotion) Offset(target.x, target.y - cell * 1.5f) else target, Offset.VectorConverter) }
    val alpha = remember { Animatable(if (fallIn) 0f else 1f) }
    LaunchedEffect(target) {
        position.animateTo(target, tween(if (reduceMotion) 100 else 240, easing = FastOutSlowInEasing))
    }
    LaunchedEffect(Unit) {
        if (alpha.value < 1f) alpha.animateTo(1f, tween(if (reduceMotion) 100 else 240))
    }
    // The lean of a refused swap, toward the other tile.
    val lean = when {
        nudge == null || reduceMotion -> Offset.Zero
        tile.id == nudge.first -> Offset(nudge.dColumn * cell * 0.28f, nudge.dRow * cell * 0.28f)
        tile.id == nudge.second -> Offset(-nudge.dColumn * cell * 0.28f, -nudge.dRow * cell * 0.28f)
        else -> Offset.Zero
    }
    val leanAnimated = remember { Animatable(Offset.Zero, Offset.VectorConverter) }
    LaunchedEffect(lean) { leanAnimated.animateTo(lean, tween(120)) }
    // Only a hinted tile pulses, and only a propeller spins, so the rest of the board stays still.
    val pulse = if (isHinted) rememberPulse() else 1f
    val turns = if (tile.power == "propeller" && !reduceMotion) rememberSpin() else 0f
    val scale = if (isSelected) 1.08f else 1f
    val name = tileName(tile, frame)
    Box(
        Modifier
            .offset { IntOffset((position.value.x + leanAnimated.value.x).roundToInt(), (position.value.y + leanAnimated.value.y).roundToInt()) }
            .size(cellDp)
            .graphicsLayer {
                this.alpha = alpha.value
                scaleX = scale
                scaleY = scale
            }
            .semantics {
                contentDescription = name
                customActions = listOf("up" to (-1 to 0), "down" to (1 to 0), "left" to (0 to -1), "right" to (0 to 1)).map { (direction, step) ->
                    CustomAccessibilityAction("Swap $direction") {
                        onSwap(tile.row + step.first to tile.column + step.second)
                        true
                    }
                }
            },
    ) {
        Canvas(Modifier.matchParentSize()) {
            drawSwapTile(tile, Rect(Offset.Zero, size), look, art, turns)
            val s = size.width
            val outline = when {
                isSelected || isRefused -> (if (isRefused) systemRed else Color.White) to 3.dp.toPx()
                isHinted -> Palette.gold.copy(alpha = pulse) to 2.5.dp.toPx()
                else -> null
            }
            if (outline != null) {
                val (color, width) = outline
                val inset = s * 0.03f + width / 2
                drawRoundRect(color, Offset(inset, inset), Size(s - inset * 2, s - inset * 2), CornerRadius(s * 0.24f), style = Stroke(width))
            }
        }
    }
}

@Composable
private fun rememberPulse(): Float {
    val transition = rememberInfiniteTransition(label = "hint")
    return transition.animateFloat(0.25f, 1f, infiniteRepeatable(tween(600), RepeatMode.Reverse), label = "hint").value
}

@Composable
private fun rememberSpin(): Float {
    val transition = rememberInfiniteTransition(label = "spin")
    return transition.animateFloat(0f, 1f, infiniteRepeatable(tween(1000, easing = LinearEasing)), label = "spin").value
}

/** A tile's name for TalkBack, with its row and column (iOS: TokenSwapBoardView.label). */
private fun tileName(tile: SwapTile, frame: TokenSwapFrame): String {
    var name = when {
        tile.isGold -> "Gold bar"
        tile.power == "colorClear" -> "Color Clear"
        else -> {
            val token = tile.kind?.let { frame.tokens.getOrNull(it.mod(maxOf(1, frame.tokens.size))) }?.replaceFirstChar { it.uppercase() } ?: "Token"
            token + when (tile.power) {
                "rocketAcross" -> " Rocket, across"
                "rocketDown" -> " Rocket, down"
                "bomb" -> " Bomb"
                "propeller" -> " Propeller"
                else -> ""
            }
        }
    }
    val spot: SwapCell? = frame.cells.firstOrNull { it.row == tile.row && it.column == tile.column }
    if (spot != null && spot.ice > 0) name += ", frozen" + if (spot.ice > 1) " twice" else ""
    if (spot != null && spot.chained) name += ", chained"
    return "$name, row ${tile.row + 1}, column ${tile.column + 1}"
}

/** One effect at [progress] (0 to 1) of its life (iOS: EffectsCanvas.draw). */
private fun DrawScope.drawBoardEffect(effect: BoardEffect, progress: Float, cell: Float, art: SwapArt, reduceMotion: Boolean) {
    val fade = 1f - progress
    val side = size.width
    fun point(row: Int, column: Int) = Offset((column + 0.5f) * cell, (row + 0.5f) * cell)
    val blast = effect.blast
    when (effect.kind) {
        "rocketAcross" -> {
            val band = blast?.band ?: 0
            val rect = Rect(Offset(0f, (effect.row - band) * cell), Size(side, (band * 2 + 1) * cell))
            val thin = rect.height * 0.5f * (1 - fade)
            drawRoundRect(Color.White.copy(alpha = 0.75f * fade), Offset(rect.left, rect.top + thin), Size(rect.width, rect.height - thin * 2), CornerRadius(cell * 0.3f))
            drawRoundRect(Palette.gold.copy(alpha = 0.3f * fade), rect.topLeft, rect.size, CornerRadius(cell * 0.3f))
        }
        "rocketDown" -> {
            val band = blast?.band ?: 0
            val rect = Rect(Offset((effect.column - band) * cell, 0f), Size((band * 2 + 1) * cell, side))
            val thin = rect.width * 0.5f * (1 - fade)
            drawRoundRect(Color.White.copy(alpha = 0.75f * fade), Offset(rect.left + thin, rect.top), Size(rect.width - thin * 2, rect.height), CornerRadius(cell * 0.3f))
            drawRoundRect(Palette.gold.copy(alpha = 0.3f * fade), rect.topLeft, rect.size, CornerRadius(cell * 0.3f))
        }
        "bomb" -> {
            val middle = point(effect.row, effect.column)
            val reach = ((blast?.radius ?: 2) + 0.5f) * cell
            val grown = reach * if (reduceMotion) 1f else 0.4f + 0.6f * progress
            drawRoundRect(systemOrange.copy(alpha = 0.28f * fade), Offset(middle.x - reach, middle.y - reach), Size(reach * 2, reach * 2), CornerRadius(cell * 0.4f))
            drawCircle(systemYellow.copy(alpha = fade), grown, middle, style = Stroke(cell * 0.18f))
        }
        "propeller" -> {
            val target = blast?.target ?: return
            val start = point(effect.row, effect.column)
            val end = point(target[0], target[1])
            val control = Offset((start.x + end.x) / 2, minOf(start.y, end.y) - cell * 1.5f)
            val path = Path().apply {
                moveTo(start.x, start.y)
                quadTo(start, control, end)
            }
            drawPath(
                path, Color.White.copy(alpha = 0.6f * fade),
                style = Stroke(2.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 4.dp.toPx()))),
            )
            val t = if (reduceMotion) 1f else minOf(1f, progress * 1.4f)
            val x = (1 - t) * (1 - t) * start.x + 2 * (1 - t) * t * control.x + t * t * end.x
            val y = (1 - t) * (1 - t) * start.y + 2 * (1 - t) * t * control.y + t * t * end.y
            drawCircle(Color.White.copy(alpha = fade), cell * 0.18f, Offset(x, y))
        }
        "colorClear" -> {
            val start = point(effect.row, effect.column)
            val reach = blast?.reach ?: return
            val brush = Brush.linearGradient(rainbow.map { it.copy(alpha = 0.8f * fade) }, Offset.Zero, Offset(side, side))
            for (index in 0 until reach.size / 2) drawLine(brush, start, point(reach[index * 2], reach[index * 2 + 1]), 2.5.dp.toPx())
        }
        "made" -> {
            val middle = point(effect.row, effect.column)
            drawCircle(Palette.gold.copy(alpha = fade), cell * (0.4f + 0.5f * progress), middle, style = Stroke(3.dp.toPx()))
        }
        "crack" -> {
            val middle = point(effect.row, effect.column)
            for (index in 0 until 6) {
                val angle = index * Math.PI.toFloat() / 3
                val inner = cell * 0.15f
                val outer = cell * (0.3f + 0.3f * progress)
                drawLine(
                    Color.White.copy(alpha = fade), Offset(middle.x + cos(angle) * inner, middle.y + sin(angle) * inner),
                    Offset(middle.x + cos(angle) * outer, middle.y + sin(angle) * outer), 2.dp.toPx(),
                )
            }
        }
        "gold" -> {
            val x = (effect.column + 0.5f) * cell
            val y = side - cell * 0.5f + if (reduceMotion) 0f else progress * cell * 0.6f
            drawRoundRect(systemYellow.copy(alpha = 0.8f * fade), Offset(x - cell * 0.45f, y - cell * 0.3f), Size(cell * 0.9f, cell * 0.6f), CornerRadius(4.dp.toPx()))
            val label = art.measurer.measure("+1", TextStyle(fontSize = (cell * 0.35f).toSp(), fontWeight = FontWeight.Black, color = Color.White))
            drawText(label, topLeft = Offset(x - label.size.width / 2f, side - cell * (1f + progress) - label.size.height / 2f), alpha = fade)
        }
    }
}
