package com.hilalsafi.cryptoclicker.ui.settings

import android.text.format.DateFormat
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hilalsafi.cryptoclicker.core.IncomeChart
import com.hilalsafi.cryptoclicker.core.IncomeRange
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.design.SegmentedPicker
import com.hilalsafi.cryptoclicker.ui.design.Symbol
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.bold
import com.hilalsafi.cryptoclicker.ui.design.digits
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import java.time.Instant
import java.time.ZoneId
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import java.util.Locale
import kotlin.math.log10
import kotlin.math.max

/**
 * Income over time with a Day, Week, Month or All range (iOS: IncomeChartCard). The game works
 * out each range's points and coin axis; the time axis writes what suits the span it shows
 * (minutes in the first hours of a game, then hours, weekdays, dates and months).
 */
@Composable
internal fun IncomeChartCard(chart: IncomeChart) {
    val prefs = LocalPrefs.current
    val colors = gameColors
    val rangeID by prefs.incomeChartRange.state()
    val range = chart.ranges.firstOrNull { it.id == rangeID } ?: chart.ranges.firstOrNull() ?: return
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        SegmentedPicker(chart.ranges.map { it.id }, range.id, { id -> chart.ranges.firstOrNull { it.id == id }?.title ?: id }, prefs.incomeChartRange::set)
        Row(verticalAlignment = Alignment.Bottom) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text("Right now", style = Type.subheadline.semibold, color = colors.subtext, maxLines = 1)
                Text(chart.current, style = Type.title2.bold.digits, color = colors.accent, maxLines = 1)
            }
            Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(range.peakTitle, style = Type.subheadline.semibold, color = colors.subtext, maxLines = 1)
                Text(range.peak, style = Type.title3.bold.digits, maxLines = 1)
            }
        }
        if (range.isDrawable) {
            IncomePlot(range, Modifier.fillMaxWidth().height(210.dp).semantics {
                contentDescription = "Income chart, ${range.title}. ${range.accessibility}"
            })
            range.logNote?.let { note ->
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.Top) {
                    Symbol("chart.line.uptrend.xyaxis", tint = colors.subtext, size = 18.dp)
                    Text(note, style = Type.subheadline, color = colors.subtext)
                }
            }
        } else {
            Column(
                Modifier.fillMaxWidth().heightIn(min = 170.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterVertically),
            ) {
                Symbol("chart.xyaxis.line", tint = colors.accent, size = 36.dp)
                Text(if (chart.hasIncome) "Your income line starts here" else "Buy a miner to start your income line",
                    style = Type.headline, textAlign = TextAlign.Center)
                Text("The chart adds a point every minute while you play.", style = Type.subheadline, color = colors.subtext, textAlign = TextAlign.Center)
            }
        }
    }
}

/** The line, the area under it, the grid and both axes' labels (iOS: IncomePlot). */
@Composable
private fun IncomePlot(range: IncomeRange, modifier: Modifier) {
    val colors = gameColors
    val accent = colors.accent
    val measurer = rememberTextMeasurer()
    val labelStyle = Type.footnote.copy(fontWeight = FontWeight.SemiBold, color = colors.subtext, fontSize = 12.sp)
    val points = remember(range) {
        (0 until range.points.size / 2).map { range.points[it * 2] to range.points[it * 2 + 1] }
    }
    val timeTicks = remember(range.start, range.end) { timeAxis(range.start, range.end) }
    Canvas(modifier) {
        val labelGap = 6.dp.toPx()
        val yLabels = range.ticks.map { measurer.measure(it.label, labelStyle) }
        val yLabelWidth = (yLabels.maxOfOrNull { it.size.width } ?: 0).toFloat()
        val xLabelHeight = measurer.measure("9", labelStyle).size.height.toFloat()
        val plotRight = size.width - yLabelWidth - labelGap
        val plotBottom = size.height - xLabelHeight - labelGap
        val plotTop = xLabelHeight / 2
        val span = (range.end - range.start).coerceAtLeast(1.0)
        fun x(time: Double): Float = ((time - range.start) / span).toFloat() * plotRight
        fun y(value: Double): Float {
            val share = if (range.isLog) {
                val low = log10(max(range.bottom, 1e-300))
                val high = log10(max(range.top, range.bottom * 10))
                ((log10(max(value, range.bottom)) - low) / (high - low))
            } else {
                (value - range.bottom) / (range.top - range.bottom).coerceAtLeast(1e-300)
            }
            return plotBottom - share.toFloat().coerceIn(0f, 1f) * (plotBottom - plotTop)
        }
        val grid = colors.subtext.copy(alpha = 0.22f)
        // The coin axis: a line at each tick, its label on the right.
        range.ticks.forEachIndexed { index, tick ->
            val lineY = y(tick.value)
            drawLine(grid, Offset(0f, lineY), Offset(plotRight, lineY), strokeWidth = 1.dp.toPx())
            val label = yLabels[index]
            drawText(label, topLeft = Offset(plotRight + labelGap, (lineY - label.size.height / 2f).coerceIn(0f, size.height - label.size.height)))
        }
        // The time axis: a line at each mark, its label under the plot (left out where it would run off).
        timeTicks.forEach { (time, text) ->
            val lineX = x(time)
            if (lineX < 0f || lineX > plotRight) return@forEach
            drawLine(grid, Offset(lineX, plotTop), Offset(lineX, plotBottom), strokeWidth = 1.dp.toPx())
            val label = measurer.measure(text, labelStyle)
            val left = lineX - label.size.width / 2f
            if (left >= 0f && left + label.size.width <= plotRight + labelGap) {
                drawText(label, topLeft = Offset(left, plotBottom + labelGap))
            }
        }
        if (points.size < 2) return@Canvas
        val offsets = points.map { (time, income) -> Offset(x(time), y(income)) }
        val line = monotonePath(offsets)
        val area = Path().apply {
            addPath(line)
            lineTo(offsets.last().x, plotBottom)
            lineTo(offsets.first().x, plotBottom)
            close()
        }
        drawPath(area, Brush.verticalGradient(listOf(accent.copy(alpha = 0.38f), accent.copy(alpha = 0.04f)), startY = plotTop, endY = plotBottom))
        drawPath(line, accent, style = Stroke(width = 3.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round))
        drawCircle(accent, radius = 5.5.dp.toPx(), center = offsets.last())
    }
}

/**
 * A smooth line through the points that never overshoots them (iOS Charts' monotone
 * interpolation): Fritsch–Carlson tangents, as cubic curves.
 */
private fun monotonePath(points: List<Offset>): Path {
    val path = Path()
    if (points.isEmpty()) return path
    path.moveTo(points[0].x, points[0].y)
    if (points.size == 2) {
        path.lineTo(points[1].x, points[1].y)
        return path
    }
    val count = points.size
    val slopes = FloatArray(count - 1) { i ->
        val dx = points[i + 1].x - points[i].x
        if (dx == 0f) 0f else (points[i + 1].y - points[i].y) / dx
    }
    val tangents = FloatArray(count)
    tangents[0] = slopes[0]
    tangents[count - 1] = slopes[count - 2]
    for (i in 1 until count - 1) {
        tangents[i] = if (slopes[i - 1] * slopes[i] <= 0f) 0f else (slopes[i - 1] + slopes[i]) / 2f
    }
    for (i in 0 until count - 1) {
        if (slopes[i] == 0f) {
            tangents[i] = 0f
            tangents[i + 1] = 0f
            continue
        }
        val a = tangents[i] / slopes[i]
        val b = tangents[i + 1] / slopes[i]
        val sum = a * a + b * b
        if (sum > 9f) {
            val t = 3f / kotlin.math.sqrt(sum)
            tangents[i] = t * a * slopes[i]
            tangents[i + 1] = t * b * slopes[i]
        }
    }
    for (i in 0 until count - 1) {
        val p0 = points[i]
        val p1 = points[i + 1]
        val third = (p1.x - p0.x) / 3f
        path.cubicTo(p0.x + third, p0.y + tangents[i] * third, p1.x - third, p1.y - tangents[i + 1] * third, p1.x, p1.y)
    }
    return path
}

/**
 * Where the time axis puts its marks across [start] to [end] (seconds since 1970), and how it
 * writes them (iOS: TimeAxisStyle): hours and minutes for the first hours, then hours, weekdays,
 * dates and finally months, about four marks across.
 */
private fun timeAxis(start: Double, end: Double): List<Pair<Double, String>> {
    val span = end - start
    val locale = Locale.getDefault()
    val zone = ZoneId.systemDefault()
    fun pattern(skeleton: String) = DateTimeFormatter.ofPattern(DateFormat.getBestDateTimePattern(locale, skeleton), locale)
    fun step(unit: Double, choices: List<Int>): Int = choices.firstOrNull { it * unit * 4 >= span } ?: choices.last()
    val first = ZonedDateTime.ofInstant(Instant.ofEpochMilli((start * 1000).toLong()), zone)
    val marks = mutableListOf<ZonedDateTime>()
    val format: DateTimeFormatter
    when {
        span < 3 * 3_600 -> {
            val every = step(60.0, listOf(1, 2, 5, 10, 15, 30, 60))
            format = pattern("jmm")
            var mark = first.truncatedTo(ChronoUnit.HOURS)
            while (mark.toEpochSecond() < end) {
                marks += mark
                mark = mark.plusMinutes(every.toLong())
            }
        }
        span < 36 * 3_600 -> {
            val every = step(3_600.0, listOf(1, 2, 3, 4, 6, 8, 12))
            format = pattern("j")
            var mark = first.truncatedTo(ChronoUnit.DAYS)
            while (mark.toEpochSecond() < end) {
                marks += mark
                mark = mark.plusHours(every.toLong())
            }
        }
        span < 120 * 86_400 -> {
            val week = span < 10 * 86_400
            val every = if (week) step(86_400.0, listOf(1, 2, 3)) else step(86_400.0, listOf(3, 5, 7, 10, 14, 30))
            format = pattern(if (week) "EEE" else "MMMd")
            // Days counted from the first of the month, as a calendar strides them.
            var mark = first.truncatedTo(ChronoUnit.DAYS).withDayOfMonth(1)
            while (mark.toEpochSecond() < end) {
                marks += mark
                val next = mark.plusDays(every.toLong())
                mark = if (next.monthValue != mark.monthValue) next.withDayOfMonth(1) else next
            }
        }
        else -> {
            val every = step(30.0 * 86_400, listOf(1, 2, 3, 6, 12, 24))
            format = pattern("MMMyy")
            var mark = first.truncatedTo(ChronoUnit.DAYS).withDayOfMonth(1).withMonth(1)
            while (mark.toEpochSecond() < end) {
                marks += mark
                mark = mark.plusMonths(every.toLong())
            }
        }
    }
    return marks
        .map { it.toEpochSecond().toDouble() to it.format(format) }
        .filter { (time, _) -> time >= start && time <= end }
        .let { list -> if (list.size > 8) list.filterIndexed { index, _ -> index % (list.size / 4 + 1) == 0 } else list }
}
