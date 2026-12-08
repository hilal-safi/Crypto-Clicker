package com.hilalsafi.cryptoclicker.ui.arcade.games

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import kotlin.math.sin

// Scam Invaders' pictures (iOS: InvadersArt), drawn in code so they stay crisp at any size: the
// three invaders (each with two poses for the march), the whale, the Bear, the ship in each of
// its looks, its battle damage, and the firewalls' server blocks. The field, the rules sheet and
// the Style sheet all draw with these.

internal val systemYellow = Color(1f, 0.8f, 0f)
internal val systemOrange = Color(1f, 0.584f, 0f)
internal val systemRed = Color(1f, 0.231f, 0.188f)
internal val systemCyan = Color(0.196f, 0.678f, 0.902f)
internal val systemGreen = Color(0.204f, 0.78f, 0.349f)
internal val systemPink = Color(1f, 0.176f, 0.333f)

/** An invader's light and dark colours (iOS: InvadersArt.colors). */
internal fun invaderColors(kind: String): Pair<Color, Color> = when (kind) {
    "memeCoin" -> Color(1f, 0.86f, 0.3f) to Color(0.93f, 0.5f, 0.08f)
    "pumpBot" -> Color(0.42f, 0.95f, 0.55f) to Color(0.08f, 0.58f, 0.32f)
    else -> Color(0.98f, 0.45f, 0.85f) to Color(0.58f, 0.12f, 0.62f)
}

/** The colour an invader bursts into when shot. */
internal fun invaderBurst(kind: String, golden: Boolean): Color = if (golden) Palette.gold else invaderColors(kind).first

/** A soft glow around [center], fading out by [radius] (iOS draws these with a shadow filter). */
internal fun DrawScope.halo(color: Color, center: Offset, radius: Float) {
    if (radius <= 0f) return
    drawCircle(Brush.radialGradient(listOf(color.copy(alpha = color.alpha * 0.6f), Color.Transparent), center, radius), radius, center)
}

/** A quadratic curve from [from] (the path's current point) to [to], bending toward [control], as a cubic. */
internal fun Path.quadTo(from: Offset, control: Offset, to: Offset) {
    val first = from + (control - from) * (2f / 3f)
    val second = to + (control - to) * (2f / 3f)
    cubicTo(first.x, first.y, second.x, second.y, to.x, to.y)
}

/** One invader filling [rect], in pose 0 or 1. A golden one glows and sparkles. */
internal fun DrawScope.drawInvader(kind: String, golden: Boolean, pose: Int, rect: Rect, time: Double = 0.0) {
    if (golden) halo(Palette.gold.copy(alpha = 0.95f), rect.center, rect.width * 0.8f)
    val tint = if (golden) Color(1f, 0.93f, 0.55f) to Color(0.85f, 0.6f, 0.05f) else invaderColors(kind)
    when (kind) {
        "memeCoin" -> drawMemeCoin(tint, pose, rect)
        "pumpBot" -> drawPumpBot(tint, pose, rect)
        else -> drawRugPuller(tint, pose, rect)
    }
    if (golden) {
        val twinkle = (0.6 + 0.4 * sin(time * 6)).toFloat()
        drawSparkle(Offset(rect.right - rect.width * 0.12f, rect.top + rect.height * 0.12f), rect.width * 0.26f * twinkle)
    }
}

/** A gold coin with an angry face, stomping along on two feet. */
private fun DrawScope.drawMemeCoin(tint: Pair<Color, Color>, pose: Int, rect: Rect) {
    val (light, dark) = tint
    val radius = minOf(rect.width, rect.height) * 0.43f
    val center = Offset(rect.center.x, rect.top + radius + rect.height * 0.02f)
    // Feet, apart in one pose and together in the other.
    val spread = rect.width * if (pose == 0) 0.27f else 0.16f
    for (side in listOf(-1f, 1f)) {
        drawOval(dark, Offset(center.x + side * spread - rect.width * 0.09f, rect.bottom - rect.height * 0.2f), Size(rect.width * 0.18f, rect.height * 0.18f))
    }
    drawCircle(Brush.radialGradient(listOf(light, dark), Offset(center.x - radius * 0.35f, center.y - radius * 0.4f), radius * 1.5f), radius, center)
    drawCircle(lerp(dark, Color.Black, 0.25f), radius, center, style = Stroke(maxOf(1f, radius * 0.12f)))
    drawEyes(center, radius, if (pose == 0) -1f else 1f)
    // Angry brows.
    for (side in listOf(-1f, 1f)) {
        drawLine(
            Color.Black.copy(alpha = 0.8f), Offset(center.x + side * radius * 0.7f, center.y - radius * 0.55f),
            Offset(center.x + side * radius * 0.12f, center.y - radius * 0.32f), maxOf(1f, radius * 0.16f), StrokeCap.Round,
        )
    }
}

/** A boxy green bot with an antenna, pumping its arms, an arrow up its front. */
private fun DrawScope.drawPumpBot(tint: Pair<Color, Color>, pose: Int, rect: Rect) {
    val (light, dark) = tint
    val head = Rect(Offset(rect.center.x - rect.width * 0.32f, rect.top + rect.height * 0.24f), Size(rect.width * 0.64f, rect.height * 0.62f))
    // Arms: up in one pose, down in the other.
    for (side in listOf(-1f, 1f)) {
        val shoulder = Offset(if (side < 0) head.left else head.right, head.center.y)
        drawLine(
            dark, shoulder, Offset(shoulder.x + side * rect.width * 0.16f, shoulder.y + (if (pose == 0) -1f else 1f) * rect.height * 0.28f),
            maxOf(1.2f, rect.width * 0.08f), StrokeCap.Round,
        )
    }
    // An antenna with a light that blinks with the march.
    drawLine(dark, Offset(head.center.x, head.top), Offset(head.center.x, rect.top + rect.height * 0.08f), maxOf(1f, rect.width * 0.05f))
    drawCircle(if (pose == 0) Color(1f, 0.3f, 0.3f) else Color(1f, 0.85f, 0.3f), rect.width * 0.07f, Offset(head.center.x, rect.top + rect.height * 0.08f))
    val corner = CornerRadius(head.width * 0.22f)
    drawRoundRect(Brush.verticalGradient(listOf(light, dark), head.top, head.bottom), head.topLeft, head.size, corner)
    drawRoundRect(lerp(dark, Color.Black, 0.3f), head.topLeft, head.size, corner, style = Stroke(maxOf(1f, rect.width * 0.04f)))
    // Square eyes and an arrow pointing up.
    val eye = head.width * 0.17f
    for (side in listOf(-1f, 1f)) {
        drawRect(Color(0.75f, 1f, 1f), Offset(head.center.x + side * head.width * 0.2f - eye / 2, head.top + head.height * 0.2f), Size(eye, eye))
    }
    val tip = Offset(head.center.x, head.top + head.height * 0.52f)
    val arrow = Path().apply {
        moveTo(tip.x - head.width * 0.18f, tip.y + head.height * 0.24f)
        lineTo(tip.x, tip.y)
        lineTo(tip.x + head.width * 0.18f, tip.y + head.height * 0.24f)
    }
    drawPath(arrow, Color.White, style = Stroke(maxOf(1f, head.width * 0.09f), cap = StrokeCap.Round, join = StrokeJoin.Round))
}

/** A flying rug with sly eyes and fringed ends, rippling as it goes. */
private fun DrawScope.drawRugPuller(tint: Pair<Color, Color>, pose: Int, rect: Rect) {
    val (light, dark) = tint
    val rug = Rect(Offset(rect.left + rect.width * 0.12f, rect.top + rect.height * 0.22f), Size(rect.width * 0.76f, rect.height * 0.56f))
    // The ripple: the top and bottom edges wave, in opposite phase each pose.
    val wave = rect.height * 0.07f * if (pose == 0) 1f else -1f
    val cloth = Path().apply {
        moveTo(rug.left, rug.top)
        quadTo(rug.topLeft, Offset(rug.center.x, rug.top - wave * 2), rug.topRight)
        lineTo(rug.right, rug.bottom)
        quadTo(rug.bottomRight, Offset(rug.center.x, rug.bottom - wave * 2), rug.bottomLeft)
        close()
    }
    drawPath(cloth, Brush.linearGradient(listOf(light, dark), rug.topLeft, rug.bottomRight))
    // A stripe across, and the fringe at each end.
    val stripeY = rug.bottom - rug.height * 0.24f
    val stripeFrom = Offset(rug.left + rug.width * 0.08f, stripeY)
    val stripe = Path().apply {
        moveTo(stripeFrom.x, stripeFrom.y)
        quadTo(stripeFrom, Offset(rug.center.x, stripeY - wave * 2), Offset(rug.right - rug.width * 0.08f, stripeY))
    }
    drawPath(stripe, Palette.gold.copy(alpha = 0.9f), style = Stroke(maxOf(1f, rect.height * 0.06f)))
    val fringe = maxOf(0.8f, rect.width * 0.035f)
    for (index in 0 until 4) {
        val y = rug.top + rug.height * (0.15f + 0.23f * index)
        drawLine(light, Offset(rug.left, y), Offset(rug.left - rect.width * 0.1f, y + wave), fringe, StrokeCap.Round)
        drawLine(light, Offset(rug.right, y), Offset(rug.right + rect.width * 0.1f, y - wave), fringe, StrokeCap.Round)
    }
    // Narrow eyes, glancing the way it's about to pull.
    val eyeY = rug.top + rug.height * 0.38f
    for (side in listOf(-1f, 1f)) {
        val eye = Rect(Offset(rug.center.x + side * rug.width * 0.18f - rug.width * 0.11f, eyeY - rug.height * 0.1f), Size(rug.width * 0.22f, rug.height * 0.2f))
        drawOval(Color.White, eye.topLeft, eye.size)
        drawCircle(Color.Black, rug.height * 0.09f, Offset(eye.center.x + (if (pose == 0) -1f else 1f) * eye.width * 0.22f, eye.center.y))
    }
}

private fun DrawScope.drawEyes(center: Offset, radius: Float, look: Float) {
    for (side in listOf(-1f, 1f)) {
        val eye = Rect(Offset(center.x + side * radius * 0.36f - radius * 0.24f, center.y - radius * 0.32f), Size(radius * 0.48f, radius * 0.48f))
        drawOval(Color.White, eye.topLeft, eye.size)
        val pupil = radius * 0.13f
        drawCircle(Color.Black, pupil, Offset(eye.center.x + look * radius * 0.07f, eye.center.y + pupil * 0.4f))
    }
}

/** A four-pointed sparkle. */
internal fun DrawScope.drawSparkle(point: Offset, size: Float) {
    if (size <= 0f) return
    val top = Offset(point.x, point.y - size)
    val right = Offset(point.x + size, point.y)
    val bottom = Offset(point.x, point.y + size)
    val left = Offset(point.x - size, point.y)
    val star = Path().apply {
        moveTo(top.x, top.y)
        quadTo(top, point, right)
        quadTo(right, point, bottom)
        quadTo(bottom, point, left)
        quadTo(left, point, top)
        close()
    }
    drawPath(star, Color.White)
}

/** A whale filling [rect], facing right or left, with a spout. */
internal fun DrawScope.drawInvadersWhale(rect: Rect, facingRight: Boolean, time: Double = 0.0) {
    scale(if (facingRight) 1f else -1f, 1f, rect.center) {
        val body = Rect(Offset(rect.left + rect.width * 0.22f, rect.top + rect.height * 0.25f), Size(rect.width * 0.72f, rect.height * 0.62f))
        // The tail, behind.
        val root = Offset(body.left + body.width * 0.08f, body.center.y)
        val upper = Offset(rect.left, rect.top + rect.height * 0.22f)
        val notch = Offset(rect.left + rect.width * 0.06f, body.center.y)
        val lower = Offset(rect.left, rect.bottom - rect.height * 0.12f)
        val tail = Path().apply {
            moveTo(root.x, root.y)
            quadTo(root, Offset(rect.left + rect.width * 0.1f, body.center.y), upper)
            quadTo(upper, Offset(rect.left + rect.width * 0.12f, rect.top + rect.height * 0.4f), notch)
            quadTo(notch, Offset(rect.left + rect.width * 0.12f, rect.bottom - rect.height * 0.3f), lower)
            quadTo(lower, Offset(rect.left + rect.width * 0.1f, body.center.y), root)
            close()
        }
        drawPath(tail, Color(0.12f, 0.4f, 0.85f))
        drawOval(Brush.verticalGradient(listOf(Color(0.35f, 0.68f, 1f), Color(0.1f, 0.35f, 0.82f)), body.top, body.bottom), body.topLeft, body.size)
        // A pale belly and an eye.
        drawOval(
            Color(0.8f, 0.92f, 1f).copy(alpha = 0.9f), Offset(body.left + body.width * 0.25f, body.center.y + body.height * 0.05f),
            Size(body.width * 0.62f, body.height * 0.38f),
        )
        val eye = body.height * 0.12f
        drawCircle(Color.White, eye, Offset(body.right - body.width * 0.22f, body.center.y - body.height * 0.18f))
        drawCircle(Color.Black, eye / 2, Offset(body.right - body.width * 0.2f, body.center.y - body.height * 0.17f))
        // The spout, puffing.
        val puff = (0.5 + 0.5 * sin(time * 5)).toFloat()
        listOf(-0.06f, 0f, 0.06f).forEachIndexed { index, dx ->
            val size = rect.height * (0.1f + 0.05f * puff) * if (index == 1) 1.2f else 1f
            drawCircle(
                Color(0.7f, 0.95f, 1f).copy(alpha = 0.85f), size / 2,
                Offset(body.right - body.width * 0.3f + rect.width * dx, rect.top + rect.height * (0.1f - 0.06f * puff)),
            )
        }
    }
}

/**
 * The Bear: a bear-market bot with ears, glaring eyes, gritted teeth and a falling chart on its
 * chest. It flashes white when hit.
 */
internal fun DrawScope.drawBear(rect: Rect, flash: Float) {
    val fur = listOf(Color(0.55f, 0.2f, 0.16f), Color(0.28f, 0.07f, 0.08f))
    val ear = rect.height * 0.32f
    for (x in listOf(rect.left + rect.width * 0.14f, rect.right - rect.width * 0.14f)) {
        val frame = Rect(Offset(x - ear / 2, rect.top - ear * 0.35f), Size(ear, ear))
        drawOval(fur[0], frame.topLeft, frame.size)
        drawOval(Color(0.9f, 0.45f, 0.45f), Offset(frame.left + ear * 0.22f, frame.top + ear * 0.22f), Size(ear * 0.56f, ear * 0.56f))
    }
    val corner = CornerRadius(rect.height * 0.3f)
    drawRoundRect(Brush.verticalGradient(fur, rect.top, rect.bottom), rect.topLeft, rect.size, corner)
    drawRoundRect(Color.Black.copy(alpha = 0.5f), rect.topLeft, rect.size, corner, style = Stroke(2.dp.toPx()))
    // Glowing eyes under a scowl.
    for (side in listOf(-1f, 1f)) {
        val eye = Rect(Offset(rect.center.x + side * rect.width * 0.2f - rect.height * 0.1f, rect.top + rect.height * 0.22f), Size(rect.height * 0.2f, rect.height * 0.16f))
        halo(systemRed, eye.center, eye.width)
        drawOval(Color(1f, 0.25f, 0.2f), eye.topLeft, eye.size)
        drawLine(
            Color.Black, Offset(rect.center.x + side * rect.width * 0.32f, rect.top + rect.height * 0.14f),
            Offset(rect.center.x + side * rect.width * 0.08f, rect.top + rect.height * 0.24f), 3.dp.toPx(), StrokeCap.Round,
        )
    }
    // Teeth.
    val mouthY = rect.top + rect.height * 0.5f
    val left = rect.center.x - rect.width * 0.16f
    val step = rect.width * 0.32f / 6
    val teeth = Path().apply {
        moveTo(left, mouthY)
        for (index in 1..6) lineTo(left + step * index, mouthY + if (index % 2 == 1) rect.height * 0.08f else 0f)
    }
    drawPath(teeth, Color.White, style = Stroke(2.dp.toPx(), join = StrokeJoin.Round))
    // A chart heading down, ending in an arrow.
    val chartTop = rect.top + rect.height * 0.66f
    val points = listOf(0f, 0.25f, 0.1f, 0.55f, 0.45f, 0.85f).mapIndexed { index, depth ->
        Offset(rect.left + rect.width * (0.2f + 0.12f * index), chartTop + rect.height * 0.22f * depth)
    }
    val chartRed = Color(1f, 0.35f, 0.3f)
    val line = Stroke(2.5.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round)
    drawPath(Path().apply { moveTo(points[0].x, points[0].y); points.drop(1).forEach { lineTo(it.x, it.y) } }, chartRed, style = line)
    val last = points.last()
    val head = Path().apply {
        moveTo(last.x - 6.dp.toPx(), last.y - 1.dp.toPx())
        lineTo(last.x + 2.dp.toPx(), last.y + 2.dp.toPx())
        lineTo(last.x - 1.dp.toPx(), last.y - 7.dp.toPx())
    }
    drawPath(head, chartRed, style = line)
    if (flash > 0f) drawRoundRect(Color.White.copy(alpha = 0.7f * flash), rect.topLeft, rect.size, corner)
}

/** The ship's colours in a look: its hull top to bottom, the cockpit, the trim and a glow. */
private class ShipColors(val hull: List<Color>, val cockpit: Color, val trim: Color, val glow: Color?)

private fun shipColors(look: String): ShipColors = when (look) {
    "shipNeon" -> ShipColors(listOf(Color(0.1f, 0.1f, 0.22f), Color(0.04f, 0.04f, 0.12f)), Color(0.95f, 0.35f, 1f), Color(0.2f, 1f, 0.95f), Color(0.2f, 1f, 0.95f))
    "shipGold" -> ShipColors(listOf(Color(1f, 0.95f, 0.7f), Color(0.85f, 0.62f, 0.12f)), Color(0.55f, 0.85f, 1f), Color(0.6f, 0.38f, 0.02f), Palette.gold)
    else -> ShipColors(listOf(Color(0.92f, 0.94f, 1f), Color(0.55f, 0.6f, 0.72f)), Color(0.35f, 0.85f, 1f), Palette.bitcoin, null)
}

/** The ship filling [rect] in a look: a hull with swept wings, a cockpit and an engine flame. */
internal fun DrawScope.drawShip(look: String, rect: Rect, time: Double = 0.0, flame: Boolean = true) {
    val colors = shipColors(look)
    colors.glow?.let { halo(it.copy(alpha = 0.8f), rect.center, rect.width * 0.75f) }
    if (flame) {
        val flicker = (0.75 + 0.25 * sin(time * 30)).toFloat()
        val from = Offset(rect.center.x - rect.width * 0.1f, rect.bottom - rect.height * 0.12f)
        val fire = Path().apply {
            moveTo(from.x, from.y)
            quadTo(from, Offset(rect.center.x, rect.bottom + rect.height * 0.45f * flicker), Offset(rect.center.x + rect.width * 0.1f, from.y))
            close()
        }
        drawPath(fire, Brush.verticalGradient(listOf(systemYellow, systemOrange, systemRed.copy(alpha = 0f)), from.y, rect.bottom + rect.height * 0.45f))
    }
    // Wings.
    val wings = Path().apply {
        moveTo(rect.center.x, rect.top + rect.height * 0.35f)
        lineTo(rect.right, rect.bottom - rect.height * 0.05f)
        lineTo(rect.center.x + rect.width * 0.18f, rect.bottom - rect.height * 0.2f)
        lineTo(rect.center.x - rect.width * 0.18f, rect.bottom - rect.height * 0.2f)
        lineTo(rect.left, rect.bottom - rect.height * 0.05f)
        close()
    }
    drawPath(wings, colors.trim)
    // The hull: a rounded dart.
    val nose = Offset(rect.center.x, rect.top)
    val starboard = Offset(rect.center.x + rect.width * 0.2f, rect.bottom - rect.height * 0.12f)
    val port = Offset(rect.center.x - rect.width * 0.2f, starboard.y)
    val hull = Path().apply {
        moveTo(nose.x, nose.y)
        quadTo(nose, Offset(rect.center.x + rect.width * 0.24f, rect.top + rect.height * 0.3f), starboard)
        lineTo(port.x, port.y)
        quadTo(port, Offset(rect.center.x - rect.width * 0.24f, rect.top + rect.height * 0.3f), nose)
        close()
    }
    drawPath(hull, Brush.verticalGradient(colors.hull, rect.top, rect.bottom))
    drawPath(hull, colors.trim, style = Stroke(maxOf(1f, rect.width * 0.025f)))
    // The cockpit, with its shine.
    val cockpit = Rect(Offset(rect.center.x - rect.width * 0.07f, rect.top + rect.height * 0.3f), Size(rect.width * 0.14f, rect.height * 0.26f))
    drawOval(colors.cockpit, cockpit.topLeft, cockpit.size)
    drawOval(
        Color.White.copy(alpha = 0.8f), Offset(cockpit.left + cockpit.width * 0.3f - cockpit.width * 0.12f, cockpit.top + cockpit.height * 0.3f - cockpit.height * 0.15f),
        Size(cockpit.width * 0.4f, cockpit.height * 0.4f),
    )
}

/**
 * Battle damage over the ship, worse the more of its hits it has taken ([share], 0 to 1):
 * [cracks] jagged cracks across the hull, scorch marks, and from half its hits on a trail of smoke
 * and, near the end, sparks.
 */
internal fun DrawScope.drawDamage(share: Float, cracks: Int, rect: Rect, time: Double) {
    val w = rect.width
    val h = rect.height
    fun at(x: Float, y: Float) = Offset(rect.left + x * w, rect.top + y * h)
    // Scorch marks on a wing, then both.
    val scorches = listOf(
        Rect(Offset(rect.left + w * 0.16f, rect.top + h * 0.55f), Size(w * 0.24f, h * 0.32f)),
        Rect(Offset(rect.left + w * 0.6f, rect.top + h * 0.6f), Size(w * 0.24f, h * 0.3f)),
    )
    for (scorch in scorches.take(maxOf(1, cracks))) drawOval(Color.Black.copy(alpha = 0.35f + 0.25f * share), scorch.topLeft, scorch.size)
    // Cracks, each a jagged line from the hull's edge in.
    val lines = listOf(
        listOf(at(0.36f, 0.3f), at(0.45f, 0.45f), at(0.4f, 0.58f), at(0.5f, 0.74f)),
        listOf(at(0.64f, 0.38f), at(0.55f, 0.52f), at(0.6f, 0.66f), at(0.52f, 0.86f)),
        listOf(at(0.47f, 0.12f), at(0.53f, 0.26f), at(0.48f, 0.36f)),
    )
    for (points in lines.take(cracks)) {
        val crack = Path().apply { moveTo(points[0].x, points[0].y); points.drop(1).forEach { lineTo(it.x, it.y) } }
        drawPath(crack, Color.Black.copy(alpha = 0.85f), style = Stroke(maxOf(1.2f, w * 0.035f), cap = StrokeCap.Round, join = StrokeJoin.Round))
        val glow = Path().apply { addPath(crack, Offset(0.6f, 0f)) }
        drawPath(glow, systemOrange.copy(alpha = 0.55f), style = Stroke(maxOf(0.5f, w * 0.012f), cap = StrokeCap.Round, join = StrokeJoin.Round))
    }
    if (share < 0.5f) return
    // Smoke drifting back from the hull.
    for (puff in 0 until 4) {
        val phase = ((time * 1.4 + puff / 4.0) % 1.0).toFloat()
        val radius = h * (0.12f + 0.3f * phase)
        val center = Offset(rect.center.x + w * 0.14f * sin(puff * 2.1 + time * 2).toFloat(), rect.center.y + h * (0.2f + 1.3f * phase))
        drawCircle(Color(0.55f, 0.55f, 0.55f).copy(alpha = 0.5f * (1 - phase)), radius, center)
    }
    if (share <= 0.6f) return
    // Sparks flickering at the cracks.
    for (spark in 0 until 3) {
        if ((time * 12 + spark * 3).toInt() % 3 != 0) continue
        drawCircle(if (spark % 2 == 0) systemYellow else systemOrange, w * 0.03f, lines[spark % lines.size][1])
    }
}

/**
 * One block of a server rack (the firewalls): a slice of a server, each row one machine. The
 * rack's posts are darker, and two status lights per server blink.
 */
internal fun DrawScope.drawServerBlock(rect: Rect, row: Int, column: Int, columns: Int, time: Double) {
    val isPost = column == 0 || column == columns - 1
    val top = if (isPost) Color(0.3f, 0.3f, 0.3f) else Color(0.36f, 0.4f, 0.48f)
    val bottom = if (isPost) Color(0.16f, 0.16f, 0.16f) else Color(0.2f, 0.23f, 0.3f)
    drawRect(Brush.verticalGradient(listOf(top, bottom), rect.top, rect.bottom), Offset(rect.left, rect.top + 0.25f), Size(rect.width, rect.height - 0.5f))
    if (!isPost) {
        // The seam between machines.
        drawLine(Color.Black.copy(alpha = 0.5f), Offset(rect.left, rect.bottom - 0.4f), Offset(rect.right, rect.bottom - 0.4f), 0.8f)
    }
    if (column == 1 || column == 2) {
        val blink = ((time * 2.5).toInt() + row * 3 + column) % 5 != 0
        val color = if (column == 1) systemGreen else systemCyan
        drawCircle(color.copy(alpha = if (blink) 0.95f else 0.25f), minOf(rect.width, rect.height) * 0.21f, rect.center)
    }
}

/** The colour of the ship's shots in a look, and their glow (iOS: Cosmetic.shotColors). */
internal fun shotColors(look: String): Pair<Color, Color> = when (look) {
    "shotsPlasma" -> Color(0.45f, 1f, 0.95f) to systemCyan
    "shotsRuby" -> Color(1f, 0.32f, 0.45f) to systemRed
    else -> Palette.gold to Palette.gold
}

/** One of the ship's shots, glowing, centred on [center]. */
internal fun DrawScope.drawShot(look: String, center: Offset, width: Float, height: Float) {
    val (fill, glow) = shotColors(look)
    val spread = 3.dp.toPx()
    drawRoundRect(
        glow.copy(alpha = 0.35f), Offset(center.x - width / 2 - spread, center.y - height / 2 - spread), Size(width + spread * 2, height + spread * 2),
        CornerRadius(width / 2 + spread),
    )
    drawRoundRect(fill, Offset(center.x - width / 2, center.y - height / 2), Size(width, height), CornerRadius(width / 2))
}

/** The rules sheet's picture for a Scam Invaders item, or `null` for one without (iOS: InvadersGuideIcon). */
internal fun invadersGuideLook(itemId: String): String? = when (itemId) {
    "invaders.memeCoin", "invaders.pumpBot", "invaders.rugPuller", "invaders.golden", "invaders.whale", "invaders.firewall", "invaders.boss" ->
        itemId.removePrefix("invaders.")
    else -> null
}

/** A rules-sheet picture: the real sprite on a night sky. */
@Composable
internal fun InvadersGuidePicture(look: String, size: Dp) {
    Canvas(Modifier.size(size)) {
        val side = minOf(this.size.width, this.size.height)
        val frame = Rect(Offset((this.size.width - side) / 2, (this.size.height - side) / 2), Size(side, side))
        drawRoundRect(
            Brush.verticalGradient(listOf(Color(0.08f, 0.05f, 0.22f), Color(0.02f, 0.02f, 0.08f)), frame.top, frame.bottom),
            frame.topLeft, frame.size, CornerRadius(side * 0.22f),
        )
        val inner = Rect(frame.left + side * 0.16f, frame.top + side * 0.2f, frame.right - side * 0.16f, frame.bottom - side * 0.2f)
        when (look) {
            "whale" -> drawInvadersWhale(Rect(frame.left + side * 0.1f, frame.top + side * 0.26f, frame.right - side * 0.1f, frame.bottom - side * 0.26f), true, 1.0)
            "firewall" -> {
                val block = inner.width / 5
                for (row in 0 until 4) {
                    for (column in 0 until 5) {
                        drawServerBlock(
                            Rect(Offset(inner.left + column * block, inner.top + inner.height * 0.1f + row * block * 0.8f), Size(block, block * 0.8f)),
                            row, column, 5, 0.0,
                        )
                    }
                }
            }
            "boss" -> drawBear(Rect(frame.left + side * 0.14f, frame.top + side * 0.34f, frame.right - side * 0.14f, frame.bottom - side * 0.22f), 0f)
            "golden" -> drawInvader("memeCoin", true, 0, inner, 1.0)
            else -> drawInvader(look, false, 0, inner, 1.0)
        }
    }
}
