package com.hilalsafi.cryptoclicker.ui.settings

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.ChevronRight
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hilalsafi.cryptoclicker.core.HowToTopic
import com.hilalsafi.cryptoclicker.core.JourneyEntry
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.GameHelpSheet
import com.hilalsafi.cryptoclicker.ui.design.Emoji
import com.hilalsafi.cryptoclicker.ui.design.ListHeader
import com.hilalsafi.cryptoclicker.ui.design.SettingsNote
import com.hilalsafi.cryptoclicker.ui.design.Symbol
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.dateText
import com.hilalsafi.cryptoclicker.ui.design.digits
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.theme.gameColors

/**
 * How to Play (iOS: HowToPlayView): a guide to every part of the game in chapters, then the full
 * rules of each mini-game. Opening it closes the Mine tab's tip that points here.
 */
@Composable
internal fun HowToPlayPage(contentPadding: PaddingValues, onBack: () -> Unit) {
    WantViews("howToPlay")
    val prefs = LocalPrefs.current
    val view by LocalGame.current.game.collectAsState()
    val guide = view?.howToPlay
    var rulesFor by rememberSaveable { mutableStateOf<String?>(null) }
    LaunchedEffect(Unit) { prefs.howToPlaySeen.set(true) }
    SettingsPage("How to Play", contentPadding, onBack) {
        if (guide == null) {
            Loading()
            return@SettingsPage
        }
        SettingsCard(Modifier.padding(top = 8.dp)) {
            Text(guide.intro, style = Type.headline)
        }
        guide.chapters.forEach { chapter ->
            ListHeader(chapter.title)
            SettingsCard(spacing = 0) {
                chapter.topics.forEachIndexed { index, topic ->
                    if (index > 0) HorizontalDivider(Modifier.padding(vertical = 10.dp), color = gameColors.cardBorder)
                    TopicRow(topic)
                }
            }
        }
        ListHeader("Game Rules")
        SettingsCard(spacing = 0) {
            guide.games.forEachIndexed { index, game ->
                if (index > 0) HorizontalDivider(Modifier.padding(start = 42.dp), color = gameColors.cardBorder)
                Row(
                    Modifier.fillMaxWidth().clickable { rulesFor = game.id }.padding(vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Box(Modifier.width(30.dp), contentAlignment = Alignment.Center) { Emoji(game.icon, 22.sp) }
                    Text(game.name, style = Type.body, modifier = Modifier.weight(1f))
                    Icon(Icons.Rounded.ChevronRight, null, tint = gameColors.subtext.copy(alpha = 0.6f))
                }
            }
        }
        SettingsNote(guide.gamesFooter)
    }
    rulesFor?.let { game -> GameHelpSheet(game) { rulesFor = null } }
}

/** A topic: its symbol, name and what it is, then its points (iOS: HowToTopicRow). */
@Composable
private fun TopicRow(topic: HowToTopic) {
    val colors = gameColors
    Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
        Box(Modifier.width(28.dp).padding(top = 1.dp), contentAlignment = Alignment.TopCenter) {
            Symbol(topic.icon, tint = colors.accent, size = 24.dp)
        }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(topic.title, style = Type.headline)
                Text(topic.summary, style = Type.subheadline)
            }
            if (topic.points.isNotEmpty()) {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    topic.points.forEach { point ->
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            Text("•", style = Type.subheadline.semibold, color = colors.accent)
                            Text(point, style = Type.subheadline, color = colors.subtext)
                        }
                    }
                }
            }
        }
    }
}

/**
 * Your Journey (iOS: JourneyView): every first in this game, oldest first, with how long after
 * the start each came.
 */
@Composable
internal fun JourneyPage(contentPadding: PaddingValues, onBack: () -> Unit) {
    WantViews("journey")
    val view by LocalGame.current.game.collectAsState()
    val journey = view?.journey
    SettingsPage("Your Journey", contentPadding, onBack) {
        if (journey == null) {
            Loading()
            return@SettingsPage
        }
        SettingsCard(Modifier.padding(top = 8.dp), spacing = 0) {
            journey.entries.forEachIndexed { index, entry ->
                if (index > 0) HorizontalDivider(Modifier.padding(start = 46.dp), color = gameColors.cardBorder)
                JourneyRow(entry)
            }
        }
        SettingsNote(journey.footer)
    }
}

@Composable
private fun JourneyRow(entry: JourneyEntry) {
    val context = LocalContext.current
    val colors = gameColors
    Row(
        Modifier.fillMaxWidth().padding(vertical = 9.dp).semantics(mergeDescendants = true) {},
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Box(Modifier.width(34.dp), contentAlignment = Alignment.Center) { Emoji(entry.icon, 22.sp) }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(entry.title, style = Type.subheadline.semibold)
            Text(dateText(context, entry.date, time = true), style = Type.subheadline, color = colors.subtext)
        }
        entry.after?.let { Text(it, style = Type.subheadline.digits, color = colors.subtext) }
    }
}

/** While the game builds the page. */
@Composable
internal fun Loading() {
    Box(Modifier.fillMaxWidth().heightIn(min = 240.dp), contentAlignment = Alignment.Center) { CircularProgressIndicator() }
}
