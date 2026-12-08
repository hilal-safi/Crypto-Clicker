package com.hilalsafi.cryptoclicker.ui.settings

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.hilalsafi.cryptoclicker.core.AirdropLog
import com.hilalsafi.cryptoclicker.core.AirdropSummary
import com.hilalsafi.cryptoclicker.core.ArcadeRankStat
import com.hilalsafi.cryptoclicker.core.Line
import com.hilalsafi.cryptoclicker.core.MinerStat
import com.hilalsafi.cryptoclicker.core.StatTile
import com.hilalsafi.cryptoclicker.core.TokenMove
import com.hilalsafi.cryptoclicker.core.TokenStat
import com.hilalsafi.cryptoclicker.core.UnplayedGame
import com.hilalsafi.cryptoclicker.core.WalletStat
import com.hilalsafi.cryptoclicker.ui.LocalGame
import com.hilalsafi.cryptoclicker.ui.LocalPrefs
import com.hilalsafi.cryptoclicker.ui.WantViews
import com.hilalsafi.cryptoclicker.ui.arcade.GameStatsCard
import com.hilalsafi.cryptoclicker.ui.design.AutoSizeText
import com.hilalsafi.cryptoclicker.ui.design.Emoji
import com.hilalsafi.cryptoclicker.ui.design.LineRow
import com.hilalsafi.cryptoclicker.ui.design.ListHeader
import com.hilalsafi.cryptoclicker.ui.design.ProgressBar
import com.hilalsafi.cryptoclicker.ui.design.SettingsNote
import com.hilalsafi.cryptoclicker.ui.design.StatGrid
import com.hilalsafi.cryptoclicker.ui.design.StatItem
import com.hilalsafi.cryptoclicker.ui.design.StatsIcon
import com.hilalsafi.cryptoclicker.ui.design.Symbol
import com.hilalsafi.cryptoclicker.ui.design.TokenImage
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.bold
import com.hilalsafi.cryptoclicker.ui.design.digits
import com.hilalsafi.cryptoclicker.ui.design.heavy
import com.hilalsafi.cryptoclicker.ui.design.relativeDate
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.theme.Palette
import com.hilalsafi.cryptoclicker.ui.theme.gameColors

/**
 * Settings › Statistics (iOS: StatsPage): income over time, then every record, from this run's to
 * the arcade's. Full and Short switch how amounts are written, as the Numbers setting does.
 */
@Composable
internal fun StatsPage(contentPadding: PaddingValues, onBack: () -> Unit, open: (String) -> Unit) {
    WantViews("stats")
    val prefs = LocalPrefs.current
    val exact by prefs.exactNumbers.state()
    val view by LocalGame.current.game.collectAsState()
    val stats = view?.stats
    SettingsPage("Statistics", contentPadding, onBack, actions = {
        TextButton(onClick = { prefs.exactNumbers.set(!exact) }) { Text(if (exact) "Short" else "Full", style = Type.headline) }
    }) {
        if (stats == null) {
            Loading()
            return@SettingsPage
        }
        ListHeader("Income")
        SettingsCard { IncomeChartCard(stats.income) }
        SettingsNote("Coins per second from your miners, saved every minute while the game is open. Older points keep the best of each stretch of time, and dips are prestiges.")

        LinesSection("Right now", stats.rightNow)
        LinesSection("This run", stats.thisRun)

        if (stats.miners.isNotEmpty()) {
            ListHeader("Miners")
            SettingsCard(spacing = 0) {
                stats.miners.forEachIndexed { index, miner ->
                    if (index > 0) HorizontalDivider(Modifier.padding(vertical = 12.dp), color = gameColors.cardBorder)
                    MinerStatRow(miner)
                }
            }
            SettingsNote("What each tier mines a second, and its share of what all your miners mine.")
        }

        ListHeader("Prestige")
        SettingsCard {
            SettingsLink("Run History", "Every run compared, and your records", "clock.arrow.circlepath", Palette.purple) { open("runHistory") }
            stats.prestige.forEach { LineRow(it) }
        }

        ListHeader("All time")
        SettingsCard {
            SettingsLink("Your Journey", "When each first happened", "point.topleft.down.to.point.bottomright.curvepath.fill", Palette.teal) { open("journey") }
            stats.allTime.forEach { LineRow(it) }
        }

        LinesSection("Where coins came from", stats.sources)
        LinesSection("Tapping", stats.tapping)

        ListHeader("Airdrops")
        SettingsCard(spacing = 0) {
            AirdropSummaryCard(stats.airdrops)
            stats.airdropLog.forEach { log ->
                HorizontalDivider(Modifier.padding(vertical = 10.dp), color = gameColors.cardBorder)
                AirdropLogRow(log)
            }
        }
        if (stats.airdropLog.isNotEmpty()) SettingsNote("The latest airdrops, newest first.")

        LinesSection("Daily", stats.daily)
        LinesSection("Steps", stats.steps)

        ListHeader("Market")
        SettingsCard(spacing = 0) {
            WalletCard(stats.wallet)
            if (stats.movers.size == 2) {
                HorizontalDivider(Modifier.padding(vertical = 12.dp), color = gameColors.cardBorder)
                MoversRow(stats.movers)
            }
            stats.tokens.forEach { token ->
                HorizontalDivider(Modifier.padding(vertical = 12.dp), color = gameColors.cardBorder)
                TokenStatRow(token)
            }
        }
        stats.marketFooter?.let { SettingsNote(it) }

        ListHeader("Casino")
        GamesCards(stats.casino, stats.casinoUnplayed)
        if (stats.casino.isNotEmpty()) SettingsNote("Bets and payouts count tokens at their list price.")

        ListHeader("Arcade")
        SettingsCard(spacing = 0) { ArcadeRankCard(stats.arcadeRank) }
        if (stats.arcade.isNotEmpty() || stats.arcadeUnplayed.isNotEmpty()) {
            Box(Modifier.padding(top = 12.dp)) { Column { GamesCards(stats.arcade, stats.arcadeUnplayed) } }
        }
    }
}

@Composable
private fun LinesSection(title: String, lines: List<Line>) {
    ListHeader(title)
    SettingsCard { lines.forEach { LineRow(it) } }
}

/** Each game played on a card of its own, then the ones not played yet (iOS: GameStatsCard and UnplayedGamesRow). */
@Composable
private fun GamesCards(cards: List<com.hilalsafi.cryptoclicker.core.GameCard>, unplayed: List<UnplayedGame>) {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        cards.forEach { card -> SettingsCard { GameStatsCard(card) } }
        if (unplayed.isNotEmpty()) SettingsCard { UnplayedGamesRow(unplayed) }
    }
}

/** A miner tier: its icon, name and Mk badge, how many are owned, what they mine and their share (iOS: MinerStatRow). */
@Composable
private fun MinerStatRow(miner: MinerStat) {
    val colors = gameColors
    Column(Modifier.semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            StatsIcon(miner.emoji, Palette.bitcoin)
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(miner.name, style = Type.headline, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, fill = false))
                    miner.mk?.let { mk ->
                        Text(
                            mk, style = Type.footnote.heavy, color = colors.accent,
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(colors.accent.copy(alpha = if (colors.isDark) 0.24f else 0.13f))
                                .padding(horizontal = 7.dp, vertical = 2.dp),
                        )
                    }
                }
                Text(miner.owned, style = Type.subheadline, color = colors.subtext)
            }
            Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(3.dp)) {
                AutoSizeText(miner.rate, Type.headline.digits, minScale = 0.6f)
                Text(miner.shareText, style = Type.subheadline.semibold, color = colors.accent)
            }
        }
        ProgressBar(miner.share.toFloat(), colors.accent, height = 6.dp)
    }
}

/** Airdrops at a glance: caught and missed, what they've paid, and the best of them (iOS: AirdropSummary). */
@Composable
private fun AirdropSummaryCard(summary: AirdropSummary) {
    val colors = gameColors
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            StatsIcon("🪂", Palette.shop)
            Column(Modifier.weight(1f).semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text("Airdrops", style = Type.headline)
                Text(summary.counts, style = Type.subheadline, color = colors.subtext)
            }
            Column(Modifier.semantics(mergeDescendants = true) {}, horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(1.dp)) {
                Text("EARNED", style = Type.footnote.heavy, color = colors.accent)
                AutoSizeText(summary.earned, Type.title3.bold.digits, minScale = 0.6f)
            }
        }
        StatGrid(summary.items.toItems(), Palette.shop)
    }
}

/** One airdrop: what fell, when, and what it paid (iOS: AirdropLogRow). */
@Composable
private fun AirdropLogRow(log: AirdropLog) {
    val colors = gameColors
    Row(
        Modifier.fillMaxWidth().semantics(mergeDescendants = true) {},
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Box(Modifier.width(30.dp).alpha(if (log.caught) 1f else 0.45f), contentAlignment = Alignment.Center) { Emoji(log.emoji, 20.sp) }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(1.dp)) {
            Text(log.title, style = Type.subheadline.semibold)
            Text(relativeDate(log.date), style = Type.footnote, color = colors.subtext)
        }
        Text(log.result, style = Type.subheadline.bold.digits, color = if (log.caught) colors.gain else colors.subtext, maxLines = 1)
    }
}

/** What the tokens held are worth, and the trades so far (iOS: WalletCard). */
@Composable
private fun WalletCard(wallet: WalletStat) {
    val colors = gameColors
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(
                Modifier.size(46.dp).clip(RoundedCornerShape(13.dp)).background(Palette.bitcoin.copy(alpha = if (colors.isDark) 0.24f else 0.14f)),
                contentAlignment = Alignment.Center,
            ) {
                Symbol("bitcoinsign.circle.fill", tint = Palette.bitcoin, size = 28.dp)
            }
            Column(Modifier.weight(1f).semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(1.dp)) {
                Text("WALLET VALUE", style = Type.footnote.heavy, color = colors.accent)
                AutoSizeText(wallet.value, Type.title2.bold.digits, minScale = 0.5f)
                Text(wallet.detail, style = Type.subheadline, color = colors.subtext)
            }
        }
        StatGrid(wallet.items.toItems(), Palette.bitcoin)
    }
}

/** The tokens held that have done best and worst against what they cost (iOS: PortfolioMoversRow). */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun MoversRow(movers: List<TokenMove>) {
    val colors = gameColors
    Column(Modifier.semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text("AGAINST WHAT YOU PAID", style = Type.footnote.heavy, color = colors.accent)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalArrangement = Arrangement.spacedBy(8.dp), maxItemsInEachRow = 2) {
            movers.forEach { move ->
                Row(Modifier.weight(1f), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    TokenImage(move.token, 28.dp)
                    Column(verticalArrangement = Arrangement.spacedBy(1.dp)) {
                        Text("${move.title}: ${move.ticker}", style = Type.subheadline.semibold)
                        Text(move.change, style = Type.subheadline.bold.digits, color = if (move.isUp) colors.gain else colors.loss)
                    }
                }
            }
        }
    }
}

/** One token: held and bought, what those held cost and how today's price compares, and what they're worth (iOS: TokenStatRow). */
@Composable
private fun TokenStatRow(token: TokenStat) {
    val colors = gameColors
    Row(
        Modifier.fillMaxWidth().semantics(mergeDescendants = true) {},
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        TokenImage(token.id, 38.dp)
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(token.name, style = Type.headline, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, fill = false))
                Text(token.ticker, style = Type.subheadline.bold, color = colors.accent)
            }
            Text(token.counts, style = Type.subheadline, color = colors.subtext)
            val cost = token.cost
            val change = token.change
            if (cost != null && change != null) {
                Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(cost, style = Type.subheadline, color = colors.subtext, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, fill = false))
                    Text(change, style = Type.subheadline.semibold, color = if (token.isUp) colors.gain else colors.loss, maxLines = 1)
                }
            }
        }
        Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(2.dp)) {
            AutoSizeText(token.worth, Type.headline.digits, minScale = 0.6f)
            Text(token.price, style = Type.subheadline, color = colors.subtext, maxLines = 1)
        }
    }
}

/** The games not played yet, as a line of their icons (iOS: UnplayedGamesRow). */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun UnplayedGamesRow(games: List<UnplayedGame>) {
    val names = games.joinToString(", ") { it.name }
    Column(
        Modifier.fillMaxWidth().semantics(mergeDescendants = true) { contentDescription = "Not played yet: $names" },
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Text("Not played yet", style = Type.subheadline.semibold, color = gameColors.subtext)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            games.forEach { Emoji(it.icon, 22.sp) }
        }
    }
}

/** Arcade Rank, with the XP to the next, over the arcade's totals (iOS: ArcadeRankStats). */
@Composable
private fun ArcadeRankCard(rank: ArcadeRankStat) {
    val colors = gameColors
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            Box(
                Modifier
                    .size(56.dp)
                    .clip(CircleShape)
                    .background(Brush.verticalGradient(listOf(lerp(Palette.arcadeButton, Color.White, 0.15f), Palette.arcadeButton))),
                contentAlignment = Alignment.Center,
            ) {
                AutoSizeText("${rank.rank}", Type.title2.bold.digits, color = Color.White, minScale = 0.5f)
            }
            Column(Modifier.weight(1f).semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text("Arcade Rank ${rank.rank}", style = Type.headline)
                Text(rank.title, style = Type.subheadline.semibold, color = if (colors.isDark) lerp(Palette.arcade, Color.White, 0.35f) else Palette.arcadeButton)
                ProgressBar(rank.fraction.toFloat(), Palette.arcade, height = 5.dp)
                Text(rank.toNext, style = Type.subheadline, color = colors.subtext)
            }
        }
        StatGrid(rank.items.toItems(), Palette.arcade)
    }
}

private fun List<StatTile>.toItems(): List<StatItem> = map { StatItem(it.title, it.value) }
