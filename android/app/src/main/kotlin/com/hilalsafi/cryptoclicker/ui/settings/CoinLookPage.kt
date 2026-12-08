package com.hilalsafi.cryptoclicker.ui.settings

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.core.CoinLook
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.design.AutoSizeText
import com.hilalsafi.cryptoclicker.ui.design.CoinArt
import com.hilalsafi.cryptoclicker.ui.design.CoinWithLooks
import com.hilalsafi.cryptoclicker.ui.design.Symbol
import com.hilalsafi.cryptoclicker.ui.design.TapBurst
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.bold
import com.hilalsafi.cryptoclicker.ui.design.finishGlow
import com.hilalsafi.cryptoclicker.ui.design.rememberFeedback
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.theme.cardSurface
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.random.Random

/** Which of the coin's looks a page picks. */
internal enum class CoinLookKind(val title: String) {
    Finish("Coin Finish"),
    Rim("Coin Rim"),
    TapEffect("Tap Effect"),
}

/**
 * A coin look's picker (iOS: CoinFinishPicker, CoinRimPicker and CoinTapEffectPicker over
 * CoinStyleGrid): what it's for, a big preview of the one picked, then a grid of every look with
 * its name and what unlocks it while it's locked. Tap effects play on the big coin when picked,
 * and when it's tapped.
 */
@Composable
internal fun CoinLookPage(kind: CoinLookKind, contentPadding: PaddingValues, onBack: () -> Unit) {
    WantViews("coinLooks")
    val prefs = LocalPrefs.current
    val feedback = rememberFeedback()
    val view by LocalGame.current.game.collectAsState()
    val looks = view?.coinLooks
    val finishPref by prefs.coinFinish.state()
    val rimPref by prefs.coinRim.state()
    val effectPref by prefs.coinTapEffect.state()
    val scope = rememberCoroutineScope()
    val bursts = remember { mutableStateListOf<TapBurst>() }
    val next = remember { mutableLongStateOf(0L) }
    fun play(effect: String) {
        if (effect == "none") return
        feedback.light()
        val burst = TapBurst(next.longValue++, effect, System.nanoTime(), Random.nextLong())
        bursts.add(burst)
        scope.launch {
            delay((burst.lifetime * 1000).toLong() + 100)
            bursts.removeAll { it.id == burst.id }
        }
    }
    SettingsPage(kind.title, contentPadding, onBack) {
        if (looks == null) {
            Loading()
            return@SettingsPage
        }
        // A look that's locked again (after a reset) shows as the one it falls back to.
        val finish = looks.finishes.firstOrNull { it.id == finishPref && it.isUnlocked }?.id ?: "gold"
        val rim = looks.rims.firstOrNull { it.id == rimPref && it.isUnlocked }?.id ?: "plain"
        val effect = looks.tapEffects.firstOrNull { it.id == effectPref && it.isUnlocked }?.id ?: "none"
        val (intro, items, selected) = when (kind) {
            CoinLookKind.Finish -> Triple(looks.finishIntro, looks.finishes, finish)
            CoinLookKind.Rim -> Triple(looks.rimIntro, looks.rims, rim)
            CoinLookKind.TapEffect -> Triple(looks.tapEffectIntro, looks.tapEffects, effect)
        }
        val picked = items.firstOrNull { it.id == selected } ?: items.firstOrNull() ?: return@SettingsPage
        fun pick(look: CoinLook) {
            if (!look.isUnlocked || look.id == selected) return
            feedback.selection()
            when (kind) {
                CoinLookKind.Finish -> prefs.coinFinish.set(look.id)
                CoinLookKind.Rim -> prefs.coinRim.set(look.id)
                CoinLookKind.TapEffect -> {
                    prefs.coinTapEffect.set(look.id)
                    play(look.id)
                }
            }
        }
        @Composable
        fun preview(look: CoinLook, size: Dp, big: Boolean) = when (kind) {
            CoinLookKind.Finish -> CoinArt(look.id, Modifier.size(size).shadow(size * 0.14f, CircleShape, ambientColor = finishGlow(look.id), spotColor = finishGlow(look.id)), still = !big)
            CoinLookKind.Rim -> CoinWithLooks(finish, look.id, size, still = !big)
            CoinLookKind.TapEffect -> Box(contentAlignment = Alignment.Center) {
                CoinWithLooks(finish, rim, size, bursts = if (big) bursts.toList() else emptyList(), still = !big)
                if (!big && look.id != "none") {
                    // A small coin can't play the effect: a badge says which it is.
                    Box(
                        Modifier.requiredSize(size).offset(size * 0.36f, size * 0.36f),
                        contentAlignment = Alignment.Center,
                    ) {
                        Box(Modifier.size(size * 0.42f).clip(CircleShape).background(gameColors.accent), contentAlignment = Alignment.Center) {
                            Symbol(tapEffectSymbol(look.id), tint = Color.White, size = size * 0.26f)
                        }
                    }
                }
            }
        }

        Text(intro, style = Type.subheadline, color = gameColors.subtext, modifier = Modifier.padding(start = 4.dp, end = 4.dp, top = 8.dp, bottom = 16.dp))
        // The look picked, large.
        Column(
            Modifier.fillMaxWidth().cardSurface(gameColors, cornerRadius = 22.dp).padding(vertical = 8.dp, horizontal = 16.dp),
            horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            val tryIt = kind == CoinLookKind.TapEffect && effect != "none"
            Box(
                Modifier
                    .padding(vertical = 22.dp)
                    .clickable(enabled = tryIt) { play(effect) }
                    .semantics { contentDescription = if (tryIt) "Try ${picked.name}" else "Preview" },
                contentAlignment = Alignment.Center,
            ) {
                preview(picked, 150.dp, big = true)
            }
            Text(picked.name, style = Type.title3.bold)
            picked.detail?.let { Text(it, style = Type.subheadline, color = gameColors.subtext, textAlign = TextAlign.Center) }
        }
        Spacer(Modifier.size(16.dp))
        // Every look, as many to a row as fit at 104 wide.
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            val columns = maxOf(1, ((maxWidth + 14.dp) / (104.dp + 14.dp)).toInt())
            Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
                items.chunked(columns).forEach { row ->
                    Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                        row.forEach { look ->
                            Box(Modifier.weight(1f)) { LookTile(look, look.id == selected, { pick(look) }) { preview(look, 64.dp, big = false) } }
                        }
                        repeat(columns - row.size) { Spacer(Modifier.weight(1f)) }
                    }
                }
            }
        }
    }
}

/** One look on the grid: its preview, dimmed and locked until it's unlocked, its name and whether it's picked or what it needs. */
@Composable
private fun LookTile(look: CoinLook, isSelected: Boolean, onPick: () -> Unit, preview: @Composable () -> Unit) {
    val colors = gameColors
    val shape = RoundedCornerShape(18.dp)
    val status = if (look.isUnlocked) (if (isSelected) "Selected" else "Unlocked") else look.requirement
    Column(
        Modifier
            .fillMaxWidth()
            .cardSurface(colors, cornerRadius = 18.dp)
            .then(if (isSelected) Modifier.border(BorderStroke(2.5.dp, colors.accent), shape) else Modifier)
            .clip(shape)
            .clickable(enabled = look.isUnlocked, onClick = onPick)
            .semantics(mergeDescendants = true) {
                role = Role.RadioButton
                selected = isSelected
                stateDescription = if (look.isUnlocked) status else "Locked, needs ${look.requirement}"
            }
            .padding(vertical = 12.dp, horizontal = 6.dp),
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Box(Modifier.padding(6.dp), contentAlignment = Alignment.Center) {
            Box(Modifier.alpha(if (look.isUnlocked) 1f else 0.35f)) { preview() }
            if (!look.isUnlocked) Icon(Icons.Rounded.Lock, null, tint = colors.text, modifier = Modifier.size(24.dp))
        }
        AutoSizeText(look.name, Type.subheadline.semibold, minScale = 0.8f)
        Text(status, style = Type.subheadline.semibold, color = if (isSelected) colors.accent else colors.subtext, maxLines = 1, textAlign = TextAlign.Center)
    }
}

/** A symbol for a tap effect, on its tile (iOS: CoinTapEffect.symbol). */
private fun tapEffectSymbol(effect: String): String = when (effect) {
    "ripple" -> "circle.dashed"
    "sparks" -> "sparkles"
    "coinBurst" -> "bitcoinsign.circle.fill"
    "rockets" -> "airplane.departure"
    "lightning" -> "bolt.fill"
    "hashStorm" -> "number.square.fill"
    else -> "number"
}
