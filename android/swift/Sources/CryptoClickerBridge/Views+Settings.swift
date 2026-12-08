import Foundation
import CryptoClickerKit

// The Settings tab and its pages, as the iOS SettingsView, StatsPage, JourneyView, HowToPlayView
// and the coin look pickers work them out: Settings itself ("settings"), Statistics ("stats"),
// Your Journey ("journey"), How to Play ("howToPlay") and the coin's looks ("coinLooks").

/// What Settings shows from the game (view "settings"; iOS: SettingsView): the difficulties and
/// the steps.
struct SettingsPageView: Encodable {
    let difficulties: [DifficultyView]
    /// "This run keeps Easy's prestige points until you prestige.", while that's so.
    let difficultyNote: String?
    let steps: StepSettingsView
}

/// One difficulty (iOS: DifficultyRow): what it does to mining and prestige points.
struct DifficultyView: Encodable {
    let id: String
    let name: String
    /// "×1.5", "×0.5"
    let mining: String
    let prestige: String
    let isSelected: Bool
}

/// Settings › Health Connect (iOS: the Apple Health section).
struct StepSettingsView: Encodable {
    /// "unavailable" (no Health Connect), "locked" (before 2,000 taps), "connected" or "off".
    let state: String
    /// "Unlocks after 2,000 taps" and "1,234 to go", while locked.
    let lockedTitle: String?
    let lockedValue: String?
    /// While connected: what a step pays, today's steps and what they pay tomorrow, steps walked.
    let lines: [LineView]
    /// When steps were last read (seconds since 1970).
    let lastSync: Double?
    let footer: String
}

/// The coin's looks and what unlocks them (view "coinLooks"; iOS: the coin look pickers).
struct CoinLooksView: Encodable {
    let stars: Int
    let prestiges: Int
    let finishIntro: String
    let rimIntro: String
    let tapEffectIntro: String
    let finishes: [CoinLookView]
    let rims: [CoinLookView]
    let tapEffects: [CoinLookView]
}

struct CoinLookView: Encodable {
    let id: String
    let name: String
    /// What it is, for rims and tap effects.
    let detail: String?
    let isUnlocked: Bool
    /// What unlocks it: "15 stars", or "5 prestiges".
    let requirement: String
}

// MARK: Statistics

/// Settings › Statistics (view "stats"; iOS: StatsPage): lifetime statistics under a chart of
/// income over time. Amounts follow the Numbers setting.
struct StatsPageView: Encodable {
    let income: IncomeChartView
    let rightNow: [LineView]
    let thisRun: [LineView]
    let miners: [MinerStatView]
    let prestige: [LineView]
    let allTime: [LineView]
    let sources: [LineView]
    let tapping: [LineView]
    let airdrops: AirdropSummaryView
    /// The latest airdrops, newest first.
    let airdropLog: [AirdropLogView]
    let daily: [LineView]
    let steps: [LineView]
    let wallet: WalletStatView
    /// The tokens held that have done best and worst against what they cost, with two or more.
    let movers: [TokenMoveView]
    let tokens: [TokenStatView]
    let marketFooter: String?
    let casino: [GameCardView]
    let casinoUnplayed: [UnplayedGameView]
    let arcadeRank: ArcadeRankStatView
    let arcade: [GameCardView]
    let arcadeUnplayed: [UnplayedGameView]
}

/// The income chart (iOS: IncomeChartCard), for each of its ranges.
struct IncomeChartView: Encodable {
    /// "12.3K/s", right now.
    let current: String
    let hasIncome: Bool
    /// Day, Week, Month and All.
    let ranges: [IncomeRangeView]
}

/// One range of the income chart (iOS: IncomeChartData).
struct IncomeRangeView: Encodable {
    /// "day", "week", "month" or "all"
    let id: String
    let title: String
    /// "Best in 24 hours" and the best income then.
    let peakTitle: String
    let peak: String
    /// The chart needs a minute of history and some income to draw anything worth seeing.
    let isDrawable: Bool
    /// Seconds since 1970 and coins a second, in pairs, oldest first, ending now.
    let points: [Double]
    let start: Double
    let end: Double
    /// The coin axis, from `bottom` to `top`: logarithmic with `isLog`, with a line at each tick.
    let bottom: Double
    let top: Double
    let isLog: Bool
    let ticks: [ChartTickView]
    /// "The scale grows 10 times per line, so early and late income both show."
    let logNote: String?
    let accessibility: String
}

/// A miner tier (iOS: MinerStatRow).
struct MinerStatView: Encodable {
    let id: String
    let emoji: String
    let name: String
    /// "Mk III", once a Mk upgrade is bought.
    let mk: String?
    /// "12 owned · most 25"
    let owned: String
    /// "1.2K/s" and its share of what the miners mine.
    let rate: String
    let share: Double
    let shareText: String
}

/// Airdrops at a glance (iOS: AirdropSummary).
struct AirdropSummaryView: Encodable {
    /// "12 caught · 3 missed"
    let counts: String
    let earned: String
    let items: [StatTileView]
}

/// One airdrop in the history (iOS: AirdropLogRow).
struct AirdropLogView: Encodable {
    let emoji: String
    let title: String
    let caught: Bool
    /// When it fell (seconds since 1970).
    let date: Double
    /// "+12.3K", "×7 boost" or "Missed"
    let result: String
}

/// What the tokens held are worth (iOS: WalletCard).
struct WalletStatView: Encodable {
    let value: String
    let detail: String
    let items: [StatTileView]
}

/// A token held that's done best or worst against what it cost (iOS: PortfolioMoversRow).
struct TokenMoveView: Encodable {
    /// "Best" or "Worst"
    let title: String
    let token: String
    let ticker: String
    /// "▲ 12%"
    let change: String
    let isUp: Bool
}

/// One token (iOS: TokenStatRow).
struct TokenStatView: Encodable {
    let id: String
    let name: String
    let ticker: String
    /// "12 held · 40 bought"
    let counts: String
    /// "10 bought at 1.2K each ·" or "Cost 1.2K each ·", and how today's price compares.
    let cost: String?
    let change: String?
    let isUp: Bool
    let worth: String
    /// "1.2K each"
    let price: String
}

/// The games not played yet, as a line of their icons (iOS: UnplayedGamesRow).
struct UnplayedGameView: Encodable {
    let icon: String
    let name: String
}

/// Arcade Rank over the arcade's totals (iOS: ArcadeRankStats).
struct ArcadeRankStatView: Encodable {
    let rank: Int
    let title: String
    let fraction: Double
    /// "120 XP to Rank 5"
    let toNext: String
    let items: [StatTileView]
}

// MARK: Your Journey

/// Every first in this game, oldest first (view "journey"; iOS: JourneyView).
struct JourneyPageView: Encodable {
    let entries: [JourneyEntryView]
    let footer: String
}

struct JourneyEntryView: Encodable {
    let id: String
    let icon: String
    let title: String
    /// When it happened (seconds since 1970), and "after 2h 4m" from the start.
    let date: Double
    let after: String?
}

// MARK: How to Play

/// A guide to every system in the game, then the full rules of each mini-game (view "howToPlay";
/// iOS: HowToPlayView).
struct HowToPlayPageView: Encodable {
    let intro: String
    let chapters: [HowToChapterView]
    /// Every game, for its rules.
    let games: [UnplayedGameIDView]
    let gamesFooter: String
}

struct HowToChapterView: Encodable {
    let title: String
    let topics: [HowToTopicView]
}

/// A topic: its icon (an SF Symbol) and name, a line saying what it is, then its points.
struct HowToTopicView: Encodable {
    let icon: String
    let title: String
    let summary: String
    let points: [String]
}

/// A game in a list: its id, icon and name.
struct UnplayedGameIDView: Encodable {
    let id: String
    let icon: String
    let name: String
}

// MARK: - Building

extension GameSession {
    var settingsPageView: SettingsPageView {
        let game = state
        var note: String?
        if game.runPrestigeMultiplier < game.difficulty.prestigeMultiplier {
            let kept = Difficulty.allCases.first { $0.prestigeMultiplier == game.runPrestigeMultiplier } ?? .easy
            note = "This run keeps \(kept.name)'s prestige points until you prestige."
        }
        return SettingsPageView(
            difficulties: Difficulty.allCases.map { difficulty in
                DifficultyView(id: difficulty.rawValue, name: difficulty.name,
                               mining: CoinFormat.multiplier(difficulty.productionMultiplier),
                               prestige: CoinFormat.multiplier(difficulty.prestigeMultiplier),
                               isSelected: game.difficulty == difficulty)
            },
            difficultyNote: note, steps: stepSettingsView)
    }

    var stepSettingsView: StepSettingsView {
        let game = state
        let today = self.today
        let paidTomorrow = game.stepsPaidNextDay(today: today)
        let footer = paidTomorrow ? "Today's steps are paid tomorrow; after that, as you walk." : "Steps are paid as you walk."
        func coins(_ amount: Double) -> String { amount == 1 ? "1 coin" : "\(CoinFormat.short(amount)) coins" }
        if !canTrackSteps {
            return StepSettingsView(state: "unavailable", lockedTitle: nil, lockedValue: nil, lines: [], lastSync: nil, footer: footer)
        }
        if !game.areStepsUnlocked {
            return StepSettingsView(state: "locked", lockedTitle: "Unlocks after \(CoinFormat.grouped(Tuning.stepsUnlockTaps)) taps",
                                    lockedValue: "\(CoinFormat.grouped(game.tapsUntilSteps)) to go", lines: [], lastSync: nil, footer: footer)
        }
        guard game.steps.isConnected else {
            return StepSettingsView(state: "off", lockedTitle: nil, lockedValue: nil, lines: [], lastSync: nil, footer: footer)
        }
        var lines: [LineView] = [.value("Each step pays", coins(game.stepValue(today: today)))]
        if game.steps.todayKey == today {
            lines.append(.value("Today", "\(CoinFormat.grouped(game.steps.todaySteps)) steps"))
            if paidTomorrow { lines.append(.value("Pays tomorrow", "≈ \(coins(game.pendingStepCoins(today: today)))")) }
        }
        lines.append(.value("Steps walked", CoinFormat.grouped(game.stats.lifetimeSteps)))
        return StepSettingsView(state: "connected", lockedTitle: nil, lockedValue: nil, lines: lines,
                                lastSync: game.steps.lastSync?.timeIntervalSince1970, footer: footer)
    }

    var coinLooksView: CoinLooksView {
        let game = state
        let stars = game.earnedAchievementTiers
        let prestiges = game.stats.prestiges
        let starWord = stars == 1 ? "star" : "stars"
        return CoinLooksView(
            stars: stars, prestiges: prestiges,
            finishIntro: "Earn achievement stars to unlock new finishes for the coin, and prestige for the last five. You have \(stars) \(starWord) and \(prestiges) \(prestiges == 1 ? "prestige" : "prestiges").",
            rimIntro: "Earn achievement stars to unlock rims for the coin. You have \(stars) \(starWord).",
            tapEffectIntro: "Earn achievement stars to unlock effects for each tap on the coin. Tap the big coin to try the one picked. You have \(stars) \(starWord).",
            finishes: CoinFinish.allCases.map {
                CoinLookView(id: $0.rawValue, name: $0.name, detail: nil, isUnlocked: game.isUnlocked($0), requirement: $0.requirement)
            },
            rims: CoinRim.allCases.map {
                CoinLookView(id: $0.rawValue, name: $0.name, detail: $0.detail, isUnlocked: $0.isUnlocked(stars: stars),
                             requirement: "\($0.starsNeeded) stars")
            },
            tapEffects: CoinTapEffect.allCases.map {
                CoinLookView(id: $0.rawValue, name: $0.name, detail: $0.detail, isUnlocked: $0.isUnlocked(stars: stars),
                             requirement: "\($0.starsNeeded) stars")
            })
    }

    // MARK: Statistics

    var statsPageView: StatsPageView {
        let game = state
        let stats = game.stats
        let now = self.now
        let today = self.today
        func counted(_ count: Int, _ noun: String) -> String { "\(CoinFormat.grouped(count)) \(noun)\(count == 1 ? "" : "s")" }
        func tile(_ title: String, _ value: String) -> StatTileView { StatTileView(title: title, value: value) }

        var rightNow: [LineView] = [
            .value("Balance", amount(game.coins)),
            .value("Income", "\(rateText(game.idleIncome(at: now))) per second"),
            .value("Per hour", amount(game.idleIncome(at: now) * 3_600)),
            .value("Per tap", amount(game.tapValue(at: now))),
            .value("Production multiplier", CoinFormat.multiplier(game.globalMultiplier)),
            .value("Offline Mining", game.offlineCap > 0
                ? "Level \(game.offlineMiningLevel) · \(CoinFormat.duration(game.offlineCap)) at \(Tuning.offlineEfficiencyPercent(level: game.powerUpLevel(.offlineEfficiency)))%" : "Off"),
            .value("Difficulty", game.difficulty.name),
        ]
        if let boost = game.activeBoost(at: now) {
            rightNow.append(.value("Bull Run", "\(CoinFormat.multiplier(boost.multiplier)) · \(CoinFormat.duration(boost.endsAt.timeIntervalSince(now))) left"))
        }

        var thisRun: [LineView] = [
            .date("Started", game.runStart, time: true),
            .value("Running for", CoinFormat.duration(now.timeIntervalSince(game.runStart))),
            .value("Coins this run", amount(stats.runCoins)),
        ]
        // This run against the best finished one, and against all time.
        if let richest = game.richestRun {
            thisRun.append(.value("Best run's coins", "\(amount(richest.coins)) · run \(richest.number)"))
        }
        if stats.lifetimeCoins > 0 {
            thisRun.append(.value("Share of all coins mined", CoinFormat.percent(stats.runCoins / stats.lifetimeCoins)))
        }
        thisRun += [
            .value("Income vs best ever", stats.peakIncome > 0
                ? "\(CoinFormat.percent(min(1, game.baseIdleIncome / stats.peakIncome))) of \(rateText(stats.peakIncome))/s" : "–"),
            .value("Miners owned", CoinFormat.grouped(game.totalMiners)),
            .value("Upgrades owned", "\(game.upgrades.count) of \(UpgradeID.allCases.count)"),
            .value("Mk upgrades", CoinFormat.grouped(game.minerUpgrades.values.reduce(0, +))),
            .value("Prestige points waiting", CoinFormat.grouped(game.claimablePrestigePoints)),
            .value("Next prestige point at", "\(amount(game.nextPrestigePointAt)) mined in all"),
        ]

        let owned = MinerID.allCases.filter { game.owned($0) > 0 }
        let minersTotal = owned.reduce(0) { $0 + game.rate(of: $1) }
        let miners = owned.map { miner -> MinerStatView in
            let count = game.owned(miner)
            let mostEver = stats.maxOwned[miner, default: 0]
            let mk = game.minerUpgradeLevel(miner)
            let share = minersTotal > 0 ? game.rate(of: miner) / minersTotal : 0
            return MinerStatView(
                id: miner.rawValue, emoji: miner.emoji, name: miner.name,
                mk: mk > 0 ? "Mk \(MinerID.markName(level: mk - 1))" : nil,
                owned: mostEver > count ? "\(CoinFormat.grouped(count)) owned · most \(CoinFormat.grouped(mostEver))" : "\(CoinFormat.grouped(count)) owned",
                rate: "\(rateText(game.rate(of: miner)))/s", share: clamped(share), shareText: wholePercentage(share))
        }

        let prestige: [LineView] = [
            .value("Prestiges", CoinFormat.grouped(stats.prestiges)),
            .value("Points earned", "\(CoinFormat.grouped(game.prestigePoints)) · +\(CoinFormat.percent(game.prestigeGain(game.prestigePoints)))"),
            .value("Points to spend", CoinFormat.grouped(game.availablePrestigePoints)),
            .value("Perks", "\(game.perks.count) of \(PerkID.allCases.count)"),
            .value("Difficulty multiplier this run", CoinFormat.multiplier(game.runPrestigeMultiplier)),
        ]
        let allTime: [LineView] = [
            .date("Playing since", game.created, time: false),
            .value("Coins mined", amount(stats.lifetimeCoins)),
            .value("Coins spent", amount(stats.spent)),
            .value("Best income", "\(rateText(stats.peakIncome)) per second"),
            .value("Achievement stars", "\(game.earnedAchievementTiers) of \(AchievementCatalog.tierCount) · +\(CoinFormat.percent(game.achievementBonus - 1))"),
        ]
        let total = max(stats.lifetimeCoins, 1)
        func source(_ title: String, _ value: Double) -> LineView {
            .value(title, amount(value), detail: CoinFormat.percent(total > 0 ? value / total : 0))
        }
        let sources = [source("Tapping", stats.earnedFromTaps), source("Miners", stats.earnedFromIdle),
                       source("While away", stats.earnedOffline), source("Steps", stats.earnedFromSteps),
                       source("Mini-games", stats.earnedFromGames), source("Airdrops", stats.earnedFromAirdrops),
                       source("Daily rewards", stats.earnedFromDaily)]
        let tapping: [LineView] = [
            .value("Taps", CoinFormat.grouped(stats.taps)),
            .value("Best tap", amount(stats.bestTap)),
            .value("Longest combo", "\(CoinFormat.grouped(stats.bestCombo)) taps"),
            .value("Biggest combo", CoinFormat.multiplier(game.comboMaxMultiplier)),
            .value("Combo speed", "\(CoinFormat.compact(game.comboSpeed))× · +0.1 every \(CoinFormat.compact(game.comboTapsPerStep)) taps"),
            .value("Power-up levels bought", CoinFormat.grouped(stats.powerUpLevelsBought)),
            .value("Automatic taps", "\(CoinFormat.rate(game.autoTapsPerSecond)) a second · \(CoinFormat.percent(game.autoTapStrength)) of a tap"),
        ]

        let airdrops = AirdropSummaryView(
            counts: "\(CoinFormat.grouped(stats.airdrops)) caught · \(CoinFormat.grouped(stats.airdropsMissed)) missed",
            earned: amount(stats.earnedFromAirdrops),
            items: [tile("Whales", CoinFormat.grouped(stats.whaleAirdrops)), tile("Bull Runs", CoinFormat.grouped(stats.bullRuns)),
                    tile("Best catch", stats.bestAirdrop > 0 ? amount(stats.bestAirdrop) : "–")])
        let airdropLog = game.recentAirdrops.reversed().map { log -> AirdropLogView in
            let emoji = switch log.kind {
            case .coins: "🪂"
            case .bullRun: "🐂"
            case .whale: "🐋"
            }
            let title = switch (log.kind, log.caught) {
            case (.coins, true): "Airdrop caught"
            case (.bullRun, true): "Bull Run"
            case (.whale, true): "Whale caught"
            case (.coins, false): "Airdrop missed"
            case (.bullRun, false): "Bull Run missed"
            case (.whale, false): "Whale missed"
            }
            let result = !log.caught ? "Missed"
                : log.kind == .bullRun ? "\(CoinFormat.multiplier(Tuning.bullRunMultiplier)) boost" : "+\(amount(log.coins))"
            return AirdropLogView(emoji: emoji, title: title, caught: log.caught, date: log.date.timeIntervalSince1970, result: result)
        }

        var daily: [LineView] = [
            .value("Streak", "\(game.currentStreak(today: today, yesterday: yesterday)) days"),
            .value("Longest streak", "\(CoinFormat.grouped(stats.longestStreak)) days"),
            .value("Quests today", "\(game.daily.quests.filter(\.isClaimed).count) of \(game.daily.quests.count) claimed"),
            .value("Quests completed", CoinFormat.grouped(stats.questsCompleted)),
        ]
        if let challenge = game.dailyChallenge(today: today) {
            daily.append(.value("Today's challenge", challenge.isComplete ? "Done · \(challenge.goal)" : challenge.goal))
        }
        daily += [
            .value("Challenges this week", "\(game.challengesCompleted(inWeekOf: today)) of \(Tuning.weeklyChallengeGoal)"),
            .value("Challenges completed", CoinFormat.grouped(stats.challengesCompleted)),
        ]

        var steps: [LineView] = [
            .value("Status", game.steps.isConnected ? "Connected"
                : (game.areStepsUnlocked ? "Not connected" : "Unlocks after \(CoinFormat.grouped(Tuning.stepsUnlockTaps)) taps")),
            .value("Each step pays", game.stepsPaidNextDay(today: today) ? "\(amount(game.stepValue(today: today))) tomorrow" : amount(game.stepValue)),
            .value("Steps walked", CoinFormat.grouped(stats.lifetimeSteps)),
            .value("Steps paid for", CoinFormat.grouped(stats.stepsPaid)),
            .value("Best day", "\(CoinFormat.grouped(stats.bestDaySteps)) steps"),
        ]
        if game.steps.isConnected {
            steps.append(.value("This week", "\(CoinFormat.grouped(game.stepsInWeek(of: today))) steps"))
        }
        steps.append(.value("Best week", "\(CoinFormat.grouped(stats.bestWeekSteps)) steps"))

        // The market: the wallet, how the tokens held have done against what they cost, and each token.
        let tokens = TokenID.allCases.filter { game.tokenCount($0) > 0 || stats.tokensBought[$0, default: 0] > 0 }
        let walletValue = TokenID.allCases.reduce(0.0) { $0 + market.quote($1).price * Double(game.tokenCount($1)) }
        let held = TokenID.allCases.reduce(0) { $0 + game.tokenCount($1) }
        let paid = stats.totalCoinsSpentOnTokens
        var walletItems = [tile("Bought", CoinFormat.grouped(stats.totalTokensBought)), tile("Sold", CoinFormat.grouped(stats.tokensSold))]
        if paid > 0 { walletItems.append(tile("Paid in all", amount(paid))) }
        walletItems.append(tile("From sales", amount(stats.coinsFromSales)))
        if stats.tokensSold > 0 {
            walletItems.append(tile("Trading", "\(stats.tradingProfit >= 0 ? "+" : "−")\(amount(abs(stats.tradingProfit)))"))
            walletItems.append(tile("Sales at a profit", CoinFormat.grouped(stats.profitableSales)))
            if stats.bestSaleProfit > 0 { walletItems.append(tile("Best sale", "+\(amount(stats.bestSaleProfit))")) }
        }
        let moves = TokenID.allCases.compactMap { token -> (token: TokenID, change: Double)? in
            game.averageCost(of: token).map { (token: token, change: market.quote(token).price / max($0, 1e-9) - 1) }
        }
        var movers: [TokenMoveView] = []
        if moves.count >= 2, let best = moves.max(by: { $0.change < $1.change }), let worst = moves.min(by: { $0.change < $1.change }) {
            movers = [("Best", best), ("Worst", worst)].map { title, move in
                TokenMoveView(title: title, token: move.token.rawValue, ticker: move.token.ticker, change: changeText(move.change),
                              isUp: move.change >= 0)
            }
        }
        let tokenRows = tokens.map { token -> TokenStatView in
            let price = market.quote(token).price
            let average = game.averageCost(of: token)
            let count = game.tokenCount(token)
            let boughtHeld = game.boughtCount(token)
            let change = average.map { price / max($0, 1e-9) - 1 }
            return TokenStatView(
                id: token.rawValue, name: token.name, ticker: token.ticker,
                counts: "\(CoinFormat.grouped(count)) held · \(CoinFormat.grouped(stats.tokensBought[token, default: 0])) bought",
                cost: average.map { boughtHeld < count ? "\(CoinFormat.grouped(boughtHeld)) bought at \(amount($0)) each ·" : "Cost \(amount($0)) each ·" },
                change: change.map(changeText), isUp: (change ?? 0) >= 0,
                worth: amount(price * Double(count)), price: "\(amount(price)) each")
        }

        let casinoGames = MiniGame.byPrice.filter(\.isCasino)
        let arcadeGames = MiniGame.byPrice.filter { !$0.isCasino }
        let progress = game.arcadeRankProgress
        let needed = max(progress.needed, 1)
        let xp = min(max(progress.xp, 0), needed)
        return StatsPageView(
            income: incomeChartView, rightNow: rightNow, thisRun: thisRun, miners: miners, prestige: prestige,
            allTime: allTime, sources: sources, tapping: tapping, airdrops: airdrops, airdropLog: airdropLog,
            daily: daily, steps: steps,
            wallet: WalletStatView(value: amount(walletValue),
                                   detail: stats.totalTokensBought > 0 ? "\(counted(held, "token")) held, at today's prices"
                                       : "Buy tokens in the Shop's Tokens page",
                                   items: walletItems),
            movers: movers, tokens: tokenRows,
            marketFooter: tokens.isEmpty ? nil : "A token's cost is what the ones you hold that you bought cost. Those are sold first, tokens lost in the casino come out of the ones you won first, and won tokens cost nothing, so they never count as a profit or a loss. A prestige clears it with the tokens. Paid in all and Trading count every purchase and sale since version 2.",
            casino: casinoGames.filter(game.hasPlayed).map(gameCard),
            casinoUnplayed: casinoGames.filter { !game.hasPlayed($0) }.map { UnplayedGameView(icon: $0.info.icon, name: $0.name) },
            arcadeRank: ArcadeRankStatView(
                rank: game.arcadeRank, title: game.arcadeTitle, fraction: Double(xp) / Double(needed),
                toNext: "\(CoinFormat.grouped(needed - xp)) XP to Rank \(game.arcadeRank + 1)",
                items: [tile("Games played", CoinFormat.grouped(game.arcadeGamesPlayed)), tile("XP earned", CoinFormat.grouped(game.arcade.xp)),
                        tile("Weekly goals", CoinFormat.grouped(game.arcade.weeklyGoals))]),
            arcade: arcadeGames.filter(game.hasPlayed).map(gameCard),
            arcadeUnplayed: arcadeGames.filter { !game.hasPlayed($0) }.map { UnplayedGameView(icon: $0.info.icon, name: $0.name) })
    }

    /// "▲ 12%", "▼ 3.5%".
    private func changeText(_ change: Double) -> String {
        "\(change >= 0 ? "▲" : "▼") \(CoinFormat.percent(abs(change)))"
    }

    /// A share as a whole percentage: "48%", or "<1%" for a sliver.
    private func wholePercentage(_ share: Double) -> String {
        guard share.isFinite, share > 0 else { return "0%" }
        if share < 0.01 { return "<1%" }
        return "\(Int((min(share, 1e6) * 100).rounded()))%"
    }

    /// The income chart for every range (iOS: IncomeChartData).
    var incomeChartView: IncomeChartView {
        let game = state
        let current = IncomeSample(date: now, income: game.baseIdleIncome)
        let ranges: [(id: String, title: String, span: TimeInterval?, peakTitle: String)] = [
            ("day", "Day", 86_400, "Best in 24 hours"), ("week", "Week", 7 * 86_400, "Best in 7 days"),
            ("month", "Month", 30 * 86_400, "Best in 30 days"), ("all", "All", nil, "Best ever"),
        ]
        return IncomeChartView(
            current: "\(CoinFormat.rate(current.income))/s", hasIncome: current.income > 0,
            ranges: ranges.map { range in
                incomeRange(id: range.id, title: range.title, span: range.span, peakTitle: range.peakTitle,
                            samples: game.incomeHistory, current: current)
            })
    }

    private func incomeRange(id: String, title: String, span: TimeInterval?, peakTitle: String, samples: [IncomeSample],
                             current: IncomeSample) -> IncomeRangeView {
        let end = current.date
        let cutoff = span.map { end.addingTimeInterval(-$0) }
        var points = samples.filter { sample in sample.date < end && (cutoff.map { sample.date >= $0 } ?? true) }
        // A range that starts partway through the history begins at its left edge, at the income
        // of the sample just before it, so the line doesn't start partway across.
        if let cutoff, points.first?.date != cutoff, let before = samples.last(where: { $0.date < cutoff }) {
            points.insert(IncomeSample(date: cutoff, income: before.income), at: 0)
        }
        points.append(current)
        let peak = points.map(\.income).max() ?? 0
        let lowest = points.map(\.income).filter { $0 > 0 }.min() ?? 0
        // A linear axis from zero while income stays within a hundredfold; past that, a log axis
        // from the power of ten below the lowest income, with about four lines.
        var bottom = 0.0
        var top = peak > 0 ? peak * 1.15 : 1
        var logTicks: [Double] = []
        if lowest > 0, peak / lowest > 100 {
            let low = log10(lowest).rounded(.down)
            bottom = pow(10, low)
            top = max(peak * 1.6, bottom * 10)
            let high = log10(top).rounded(.down)
            let every = max(1, Int((Double(high - low) / 4).rounded(.up)))
            logTicks = stride(from: Int(low), through: Int(high), by: every).map { pow(10, Double($0)) }
            // A log scale can't show zero: those points (the very start, a reset) are left out.
            points = points.filter { $0.income > 0 }
        }
        let start = points.first?.date ?? end
        let isDrawable = points.count >= 2 && peak > 0 && end.timeIntervalSince(start) >= 60
        var logNote: String?
        if logTicks.count >= 2 {
            let multiple = (logTicks[1] / logTicks[0]).rounded()
            let text = multiple < 1e6 ? CoinFormat.grouped(Int(multiple)) : CoinFormat.short(multiple)
            logNote = "The scale grows \(text) times per line, so early and late income both show."
        }
        let ticks = logTicks.isEmpty ? Self.linearTicks(top: top) : logTicks
        return IncomeRangeView(
            id: id, title: title, peakTitle: peakTitle, peak: "\(CoinFormat.rate(peak))/s", isDrawable: isDrawable,
            points: points.flatMap { [finite($0.date.timeIntervalSince1970), finite($0.income)] },
            start: start.timeIntervalSince1970, end: end.timeIntervalSince1970, bottom: finite(bottom), top: finite(top),
            isLog: !logTicks.isEmpty, ticks: ticks.map { ChartTickView(value: finite($0), label: CoinFormat.rate($0)) },
            logNote: logNote,
            accessibility: "From \(CoinFormat.rate(points.first?.income ?? 0)) to \(CoinFormat.rate(current.income)) coins per second, best \(CoinFormat.rate(peak))")
    }

    /// About four lines at round numbers from zero to `top`: 1, 2 or 5 times a power of ten apart.
    static func linearTicks(top: Double) -> [Double] {
        guard top > 0, top.isFinite else { return [0] }
        let rough = top / 4
        let power = pow(10, log10(rough).rounded(.down))
        let step = [1.0, 2, 5, 10].map { $0 * power }.first { $0 >= rough } ?? rough
        return stride(from: 0.0, through: top, by: step).map { $0 }
    }

    // MARK: Your Journey

    var journeyPageView: JourneyPageView {
        let game = state
        var footer = "When each first happened, and how long after you started. Firsts stay when you prestige."
        if let since = game.journey.since, since.timeIntervalSince(game.created) > 60 {
            footer += " Recording began on \(dayText(since)); firsts from before then weren't kept."
        }
        return JourneyPageView(
            entries: game.journeyEntries.map { entry in
                JourneyEntryView(id: entry.id, icon: entry.icon, title: entry.title, date: entry.date.timeIntervalSince1970,
                                 after: entry.kind == .started ? nil : "after \(CoinFormat.duration(max(0, entry.date.timeIntervalSince(game.created))))")
            },
            footer: footer)
    }

    /// "Nov 26, 2026", written the same on every phone.
    private func dayText(_ date: Date) -> String {
        let parts = StepDay.calendar().dateComponents([.year, .month, .day], from: date)
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let month = months[max(0, min(11, (parts.month ?? 1) - 1))]
        return "\(month) \(parts.day ?? 1), \(parts.year ?? 2026)"
    }
}

extension LineView {
    /// A date, written by the app in the phone's language: with its time, or the day alone.
    static func date(_ title: String, _ date: Date, time: Bool) -> LineView {
        LineView(kind: time ? "dateTime" : "date", title: title, value: nil, detail: nil, bold: false, emoji: nil, symbol: nil,
                 share: nil, date: date.timeIntervalSince1970)
    }
}

// MARK: - How to Play

extension GameSession {
    /// iOS's guide, with the parts about the iPhone (the watch, Siri, the Live Activity and
    /// iCloud) written for Android: Health Connect, the home screen widget and Android's backups.
    var howToPlayPageView: HowToPlayPageView {
        HowToPlayPageView(
            intro: "Mine coins, build a mining empire and keep it growing, even while you're away.",
            chapters: HowToGuide.chapters,
            games: MiniGame.byPrice.map { UnplayedGameIDView(id: $0.rawValue, icon: $0.info.icon, name: $0.name) },
            gamesFooter: "The full rules for every game, locked or not. Each game also has a How to Play button of its own.")
    }
}

/// The topics of How to Play, grouped by what they're for (iOS: HowToChapter).
private enum HowToGuide {
    static func topic(_ icon: String, _ title: String, _ summary: String, _ points: [String] = []) -> HowToTopicView {
        HowToTopicView(icon: icon, title: title, summary: summary, points: points)
    }

    static var chapters: [HowToChapterView] { [mining, rewards, games, progress, beyondTheApp] }

    static let mining = HowToChapterView(title: "Mining", topics: [
        topic("hand.tap.fill", "Tap to mine", "Tap the coin to earn coins.", [
            "Tapping upgrades add a share of a second's production to every tap, up to a whole second's worth.",
            "Tap your balance to switch between 12.3K and 12,345 (Settings and the Income page have the same switch).",
            "Tap the rates under it, or the balance bar on the other tabs, to see where every coin comes from.",
        ]),
        topic("flame.fill", "Combos", "Tap quickly and each tap earns more.", [
            "Every four or five quick taps add ×0.1, so about 45 make ×2.",
            "Pause for more than about half a second (longer with Combo Keeper) and the combo starts over.",
            "The flame under the coin shows your biggest combo.",
        ]),
        topic("bolt.fill", "Combo power-ups", "Bought in levels in Shop › Power-ups, and kept when you prestige.", [
            "Combo Booster: the biggest combo grows ×0.5 a level, up to ×5.",
            "Combo Overdrive: then ×1 a level, up to ×10.",
            "Quick Combos: each ×0.1 comes 50% faster a level, up to four times as fast.",
            "Combo Keeper: a combo waits 0.2 seconds longer for your next tap a level, from 0.6 up to 2.2 seconds.",
            "The Combo Master perk doubles that speed and lifts the biggest combo to at least ×3.",
        ]),
        topic("cpu", "Miners", "Miners earn coins every second while the app is open.", [
            "A Chromebook mines a coin every four seconds, and each tier after mines several times more.",
            "Each unit costs 15% more than the last, so the next tier soon becomes the better buy. The first three GPU Rigs and Servers cost less, to bring them sooner.",
            "In the Shop, each miner shows what one more adds, and Best value marks the best buy. Tap a miner's icon for its share of your income and how soon one more pays for itself.",
            "Your first of each tier, and every milestone, gets a celebration that shows how much faster you now mine.",
            "Once the list is long, the shortcuts at the top of the Shop jump to Miners, Power-ups, Upgrades and Prestige.",
        ]),
        topic("arrow.up.right.circle.fill", "Milestones and Mk upgrades", "The more of a miner you own, the more each one mines.", [
            "Owning every 25 of a miner up to 250, every 50 up to 1,000 and every 100 after that doubles its output each time.",
            "At 20, 50, 80, 100, 150, 200, 300, 400 and 500 owned, a Mk upgrade (Mk II to Mk X) appears in the Shop.",
            "Each Mk upgrade doubles that miner again for the rest of the run.",
            "Legacy, late in the game: each miner you own 100 of makes every miner four or more tiers older earn ×5.",
        ]),
        topic("sparkles", "Upgrades", "One-time purchases in the Shop.", [
            "Multiply production and power up taps.",
            "Add automatic taps, each worth half a tap.",
            "Boost steps and mini-games.",
            "Each shows what it adds to your income, and how soon it pays for itself, or to each tap.",
        ]),
        topic("moon.zzz.fill", "Offline Mining", "Keeps your miners earning while the app is closed.", [
            "Without it, miners stop a minute after you leave.",
            "You start with six minutes of time away. The first level adds a minute, then each adds a minute up to 10 minutes, 5 minutes up to an hour, 15 minutes up to 3 hours, and half an hour up to three days. Every level costs more than the last.",
            "Time away pays a tenth of your income. Offline Efficiency, also in Power-ups, adds 5% for each of its 18 levels, up to all of it.",
            "Both are power-ups, so they stay when you prestige.",
        ]),
    ])

    static var rewards: HowToChapterView { HowToChapterView(title: "Rewards", topics: [
        topic("shippingbox.fill", "Airdrops", "Once you've mined \(CoinFormat.grouped(Int(Tuning.airdropUnlockCoins))) coins, an airdrop falls every few minutes: tap it to catch it.", [
            "It holds a pile of coins, or a Bull Run that multiplies production by 7 for a minute.",
            "Now and then a whale swims by instead: up to an hour of income at once.",
            "Early in a run, a whale pays at most what the run has mined so far.",
        ]),
        topic("gift.fill", "Daily rewards and quests", "From your second day, in Trophies › Daily.", [
            "Claim a reward every day to build a streak: day 7 pays an hour of income.",
            "Three new quests arrive each day.",
            "Coin rewards grow with your income: up to three times over the day, and up to twice once a quest is finished but not yet claimed.",
        ]),
        topic("target", "Daily challenge", "From your second day, a challenge a day in one of your games.", [
            "A \(MiniGame.tetris.name) score, a \(MiniGame.merge2048.name) miner, a Pump and Dump run, a Token Swap score, invaders shot, good casino hands, or points in three arcade games.",
            "Each pays 15 minutes of income, and five in a week (Monday to Sunday) pay two hours more.",
            "On Block Day, \(MiniGame.tetris.name) deals everyone the same pieces.",
        ]),
        topic("figure.walk", "Steps", "After \(CoinFormat.grouped(Tuning.stepsUnlockTaps)) taps, your steps turn into coins.", [
            "Steps are paid as you walk, and count toward quests and achievements.",
            "Your first day's steps are paid the next day, a coin each, so walking can't skip the opening.",
            "Steps come from Health Connect, which combines your phone's and your watch's, and each one is paid once. Steps grow more valuable as your income grows, and the step boosters in the Shop multiply them, the biggest late in a run.",
        ]),
        topic("trophy.fill", "Achievements", "Bronze, silver, gold and mythic stars, in Trophies.", [
            "Every star adds 1% to production for good.",
            "They're in collections (Mining, Fleet, Arcade, Casino, Market, Daily and Prestige), each showing how many of its stars you have.",
            "Hard Hat and Scam Buster are badges for clearing levels of Hash Smash and waves of Scam Invaders in one game on Hard.",
            "Stars unlock finishes, rims and tap effects for the coin in Settings › Appearance.",
        ]),
    ]) }

    static var games: HowToChapterView { HowToChapterView(title: "Tokens and Games", topics: [
        topic("chart.line.uptrend.xyaxis", "Tokens", "Buy and sell crypto in Shop › Tokens.", [
            "The tokens and their prices are simulated by the game: they aren't real cryptocurrency prices, and no real money is involved.",
            "Prices drift every five minutes, usually a few percent a day, and news nudges them.",
            "Tether is a stablecoin: it barely moves, so it's a calm place to keep tokens.",
            "Bet tokens at the casino, or sell them later: selling costs a 10% fee. Before you sell, each token shows the fee, the coins you'd get, and how that compares with what you paid for the ones you hold.",
            "The wallet shows what your tokens cost against what they're worth now, and Recent Trades lists your latest 50 trades. Selling for more than you paid earns Buy Low, Sell High.",
            "Pick ×1, ×10, ×100 or Max to buy and sell in bulk.",
            "What you paid follows the tokens you bought. They're sold first, each with its share of what they cost; tokens lost in the casino come out of the ones you won first; and tokens you won or were given cost nothing, so selling them is never a profit or a loss.",
            "Settings › Statistics shows what each token you hold cost, and how it's done since.",
            "Tokens reset when you prestige.",
        ]),
        topic("gamecontroller.fill", "Arcade", "Games unlock one at a time, from a few thousand coins up to about one and a half trillion.", [
            "Arcade games pay coins for every point, and half as much again for a new best.",
            "A minute of good play pays about four minutes of income in the arcade, and three to four at the casino's tables.",
            "Playing earns XP for your Arcade Rank: each game shows what it earned, with more for a new best, the first game of each kind each day and the daily challenge. Casino rounds earn a little, up to a daily limit. Six different games in a week pay half an hour of income.",
            "Arcade Rank unlocks looks for every game in Style, on the Arcade's rank card. Some also come sooner with a game's achievement.",
            "Stats under a game's Play button shows its records before you start.",
            "Star a game to pin it to the top of the Arcade under Favorites. Your last games are under Jump back in, and new games are marked until you play them.",
            "Every game has a How to Play button with its full rules.",
        ]),
        topic("suit.spade.fill", "Casino", "\(MiniGame.blackjack.name), Crypto Slots, \(MiniGame.videoPoker.name) and To the Moon: bet your tokens.", [
            "Wins pay tokens, plus a coin bonus.",
            "Diamond Hands: HODL the cards you believe in and draw once. Hint HODLs what a strong player would.",
            "To the Moon: cash out before the market crashes, or set an automatic cash-out.",
        ]),
        topic("square.grid.3x3.fill", "More ways to play", "Every action game opens on a start screen of its ways to play and its settings.", [
            "\(MiniGame.tetris.name): Endless, Block Rush and today's pieces. \(MiniGame.snake.name): Classic in four arenas, and Coin Rush.",
            "\(MiniGame.merge2048.name): Classic and the Daily Puzzle. Building the Lunar Base pays twenty minutes of income on top.",
            "Token Swap has 30 levels in two chapters, whose stars each pay once, a daily puzzle and random levels.",
            "\(MiniGame.brickBreaker.name) and Scam Invaders have their levels or waves, random ones, and speed. Start at any level or wave you've reached; a later start pays a smaller share of its points.",
            "Pump and Dump plays on a 3×3, 4×4 or 5×5 board, at the speed you pick. Each board keeps its own best.",
            "\(MiniGame.bubbleBlaster.name): Waves, a two-minute Flash Market and today's market, with the shots' speed and a shorter aiming guide to pick.",
            "Go back (swipe in from the edge of the screen, or the back button) to leave a game.",
        ]),
    ]) }

    static let progress = HowToChapterView(title: "Progress", topics: [
        topic("flag.fill", "Goals", "Trophies › Goals shows what to aim for next.", [
            "The next miner, milestone, upgrade and game, the closest achievement star, and more.",
            "Each goal shows how close you are: tap one to go where it's done.",
            "On the Mine tab, the flag beside your tokens fills as the closest goal nears: tap it for your next goals.",
        ]),
        topic("chart.bar.xaxis", "Statistics", "Settings › Statistics keeps every record.", [
            "Chart your income over the last day, week or month, or all time.",
            "This run against your best run and your best income, and your steps this week against your best week.",
            "Your Journey lists when each first happened, and how long after you started.",
        ]),
        topic("rosette", "Prestige and perks", "After 15 billion coins mined in all, start a new run for prestige points.", [
            "Every point adds 5% production for good, and points buy permanent perks.",
            "The Shop suggests your first prestige once it would make you at least half as fast again, and later ones once they would make you nearly twice as fast.",
            "Your first prestige reveals three new miners.",
            "Hard earns half as many points again, and Easy half as many: pick in Settings.",
        ]),
        topic("clock.arrow.circlepath", "Run History", "History on the Prestige card compares every run.", [
            "How long each run took, what it mined, the points it earned, and your records: the fastest, the most points, the most coins and the highest income.",
            "Milestones at 1, 5, 10, 25 and 50 prestiges each unlock a coin finish.",
        ]),
    ])

    static let beyondTheApp = HowToChapterView(title: "Beyond the App", topics: [
        topic("rectangle.stack.fill", "Widget and notifications", "Watch your balance grow without opening the game.", [
            "Add the Balance widget to your home screen: it shows your balance as you left, what your miners earn a second and what you'll have when they stop.",
            "Settings › Notifications can tell you when your miners stop and when a daily reward is waiting. They're sent only while the game is closed.",
        ]),
        topic("clock.arrow.circlepath", "Backup", "Settings › Backup and Save Files keeps your game safe.", [
            "Your game is copied every ten minutes or so while you play and whenever you leave, with a copy a day for the last week. The copies are kept with the game, and your phone's backup to your Google account includes them.",
            "Pick a folder, on the phone, a memory card or a cloud storage app that offers folders, and your game is backed up there too. A new phone can pick the same folder and carry on from it.",
            "A backup in a folder only replaces an earlier copy of the same game. If one is further on (played on another device) or of another game (from before a reset, say), it stays, and the Backup page lets you restore it or replace it.",
            "Before a restore or a reset, your game is kept as a snapshot you can restore.",
            "Restore any backup, or export a save file to keep or move your game yourself and import one to carry on from it. Save files also open in the game on iOS.",
            "Steps from Health Connect stay on your phone.",
        ]),
    ])
}

// MARK: - Testing Tools

/// What the Testing Tools show about the game (view "testingTools"; iOS: TestingToolsView), in
/// builds with the Testing Tools only.
struct TestingToolsPageView: Encodable {
    let balance: String
    /// "12.3K per second"
    let income: String
    let hasIncome: Bool
    let eachTap: String
    let lifetimeCoins: String
    /// "+3 points ready" or "Not yet"
    let prestigeReady: String
    /// "+1.2M": an hour and a day of income.
    let hourIncome: String
    let dayIncome: String
    let hasEveryUpgrade: Bool
    /// "12 to spend · 40 earned"
    let points: String
    let questsDone: Bool
    /// "Level 3" and "10m" (or "Off"), with what Max It Out reaches.
    let offlineTitle: String
    let offlineValue: String
    let offlineMax: String
    let offlineMaxed: Bool
    let offlineOff: Bool
    let legendRank: Int
    let legendTitle: String
    let hasLegendRank: Bool
    let hasEveryStar: Bool
    let hasEveryLook: Bool
    let looksFooter: String
    let hasEveryGame: Bool
    let taps: String
    let stepsUnlocked: Bool
    let stepsFooter: String
    let eventsFooter: String
    /// Every game, to show each one's How to Play again.
    let games: [String]
}

extension GameSession {
    /// The rank that unlocks the last look (iOS: TestingToolsView.legendRank).
    static var legendRank: Int { Cosmetic.highestRank }

    var testingToolsView: TestingToolsPageView {
        let game = state
        let now = self.now
        let income = game.idleIncome(at: now)
        let legend = Self.legendRank
        let lastMilestone = CoinFinish.prestigeMilestones.max() ?? 0
        let points = game.claimablePrestigePoints
        return TestingToolsPageView(
            balance: CoinFormat.short(game.coins), income: "\(CoinFormat.rate(income)) per second", hasIncome: income > 0,
            eachTap: CoinFormat.short(game.tapValue(at: now)),
            lifetimeCoins: CoinFormat.short(game.stats.lifetimeCoins),
            prestigeReady: points > 0 ? "+\(CoinFormat.grouped(points)) points ready" : "Not yet",
            hourIncome: "+\(CoinFormat.short(income * 3_600))", dayIncome: "+\(CoinFormat.short(income * 86_400))",
            hasEveryUpgrade: game.upgrades.count == UpgradeID.allCases.count,
            points: "\(CoinFormat.grouped(game.availablePrestigePoints)) to spend · \(CoinFormat.grouped(game.prestigePoints)) earned",
            questsDone: game.daily.quests.allSatisfy { $0.isClaimed || game.isComplete($0) },
            offlineTitle: "Level \(game.offlineMiningLevel)",
            offlineValue: game.offlineCap > 0 ? CoinFormat.duration(game.offlineCap) : "Off",
            offlineMax: CoinFormat.duration(GameState.offlineCap(level: Tuning.offlineMiningMaxLevel)),
            offlineMaxed: game.offlineMiningLevel >= Tuning.offlineMiningMaxLevel,
            offlineOff: game.offlineMiningLevel == 0,
            legendRank: legend, legendTitle: ArcadeRank.title(forRank: legend), hasLegendRank: game.arcadeRank >= legend,
            hasEveryStar: game.earnedAchievementTiers >= AchievementCatalog.tierCount,
            hasEveryLook: Cosmetic.allCases.allSatisfy(game.isUnlocked) && CoinFinish.allCases.allSatisfy(game.isUnlocked)
                && game.earnedAchievementTiers >= AchievementCatalog.tierCount,
            looksFooter: "Rank \(legend) and every star unlock every look in Style and every coin rim and tap effect, and the coin finishes stars unlock. Unlock Every Look also counts prestiges up to \(lastMilestone), for the finishes prestiges unlock. The stars' production bonus comes with them.",
            hasEveryGame: MiniGame.allCases.allSatisfy(game.isUnlocked),
            taps: CoinFormat.grouped(game.stats.taps), stepsUnlocked: game.areStepsUnlocked,
            stepsFooter: "Steps unlock after \(CoinFormat.grouped(Tuning.stepsUnlockTaps)) taps. The emulator starts with no steps: add some in Health Connect's own data, or with an app that writes steps to it, then come back to the game.",
            eventsFooter: "Airdrops and time away close this screen so you can see them. Right now time away pays for up to \(CoinFormat.duration(game.timeAwayLimit)): the first six minutes, or the Offline Mining limit once it's longer.",
            games: MiniGame.allCases.map(\.rawValue))
    }
}
