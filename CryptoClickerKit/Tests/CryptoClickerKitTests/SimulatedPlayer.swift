import Foundation
@testable import CryptoClickerKit

/// A player for the pacing tests and the balance report (`BalanceReportTests`). It plays the way
/// people do: taps a few times a second while the app is open (quick enough for combos at three
/// taps a second), catches most airdrops, claims quests and the daily reward, completes daily
/// challenges, spends some of each session in the arcade, earns achievements, buys whatever pays
/// back fastest (Mk upgrades included, and Offline Mining up to the next milestone), unlocks games
/// once they cost a few minutes of income, prestiges when the Shop suggests it and buys perks.
struct SimulatedPlayer {
    var game = GameState(now: t0)
    var now = t0
    let tapsPerSecond: Int
    /// Hours away between sessions each day, so the player can judge what Offline Mining is worth.
    let awayHours: [Double]
    var rng = SeededGenerator(seed: 1)
    /// Share of airdrops caught.
    var catchRate = 0.8
    /// Seconds of every ten minutes spent in an arcade game instead of tapping.
    var arcadeSecondsPerTen = 90.0
    /// Seconds a visit lasts, for judging what time away between two of them is worth.
    var sessionSeconds = 600.0
    /// Buys anything it can afford, picked at random, instead of what pays back fastest.
    var buysAtRandom = false
    /// Stops tapping for good once automatic taps are bought.
    var stopsTapping = false
    /// Prestiges as soon as the shop suggests it, then spends the points on perks.
    var prestigesWhenSuggested = true
    /// Steps walked a day, spread evenly from 7 am to 10 pm. Above zero, the player connects Apple
    /// Health as soon as steps unlock, syncs every check-in and buys the step upgrades.
    var stepsPerDay = 0
    private(set) var firstBought: [MinerID: TimeInterval] = [:]
    private(set) var firstUpgrade: [UpgradeID: TimeInterval] = [:]
    /// Each power-up level bought: which, the level, and when.
    private(set) var powerUpsBought: [(powerUp: PowerUpID, level: Int, at: TimeInterval)] = []
    /// Chromebooks owned when the first Desktop was bought, and Desktops at the first GPU Rig.
    private(set) var chromebooksAtFirstDesktop: Int?
    private(set) var desktopsAtFirstGPU: Int?
    private(set) var gamesUnlockedAt: [MiniGame: TimeInterval] = [:]
    /// When each starter milestone's reward was claimed on the Goals page.
    private(set) var starterClaimedAt: [StarterMilestone: TimeInterval] = [:]
    private(set) var firstPointAt: TimeInterval?
    private(set) var prestigeTimes: [TimeInterval] = []
    /// When each offline milestone was reached, and whether it had to be given.
    private(set) var milestonesAt: [OfflineMilestone: TimeInterval] = [:]
    private(set) var milestonesGiven: Set<OfflineMilestone> = []
    private(set) var perksBoughtAt: [PerkID: TimeInterval] = [:]
    /// Seconds spent playing.
    private(set) var played: TimeInterval = 0
    /// Things bought in the Shop so far, and the longest stretch of play without buying any.
    private(set) var purchases = 0
    private(set) var longestWait: TimeInterval = 0
    /// When that stretch ended.
    private(set) var longestWaitAt: TimeInterval = 0
    private var lastPurchaseAt: TimeInterval = 0
    private var nextAirdrop: TimeInterval = 0

    /// `seed` picks when the airdrops come and what they are, and which arcade games get played.
    init(tapsPerSecond: Int, awayHours: [Double] = [], seed: UInt64 = 1) {
        self.tapsPerSecond = tapsPerSecond
        self.awayHours = awayHours
        rng = SeededGenerator(seed: seed)
        nextAirdrop = Double.random(in: Tuning.airdropInterval, using: &rng)
    }

    var elapsed: TimeInterval { now.timeIntervalSince(t0) }
    var firstPrestigeAt: TimeInterval? { prestigeTimes.first }

    /// The day `offset` days from now, as a key in the time zone the game uses.
    func dayKey(_ offset: Int) -> String {
        StepDay.key(for: now.addingTimeInterval(Double(offset) * 86_400))
    }

    /// Income as the player experiences it while playing, with the combo a session of quick taps
    /// averages.
    func income(_ state: GameState) -> Double {
        guard isTapping else { return state.baseIdleIncome }
        return state.baseIdleIncome + Double(tapsPerSecond) * state.tapValue(at: now) * sessionCombo(state)
    }

    var isTapping: Bool { !(stopsTapping && firstUpgrade[.automatedClicker] != nil) }

    /// The average combo over a visit of quick taps: it climbs for `comboTapsToMax` taps, then
    /// stays at the top. Taps a second apart are too slow for combos.
    func sessionCombo(_ state: GameState) -> Double {
        guard 1 / Double(tapsPerSecond) <= state.comboWindow else { return 1 }
        let taps = sessionSeconds * Double(tapsPerSecond)
        let build = Double(state.comboTapsToMax)
        let top = state.comboMaxMultiplier
        guard build < taps else { return 1 + (top - 1) * taps / build / 2 }
        return (build * (1 + top) / 2 + (taps - build) * top) / taps
    }

    mutating func play(seconds: Int) {
        var streak = 0
        dailies()
        let inArcade = game.unlockedGames.contains { !$0.isCasino } ? Int(arcadeSecondsPerTen * Double(seconds) / 600) : 0
        for second in 0..<seconds {
            now += 1
            played += 1
            game.advance(to: now)
            if game.nextOfflineMilestone != nil { noteMilestones(given: true) } // One whose day came just now.
            if second < seconds - inArcade {
                if isTapping {
                    streak = 1 / Double(tapsPerSecond) <= game.comboWindow ? streak + tapsPerSecond : 1
                    game.tap(count: tapsPerSecond, at: now, combo: streak)
                }
            } else if second == seconds - 1 {
                playArcade(minutes: Double(inArcade) / 60)
            }
            if played >= nextAirdrop && game.areAirdropsUnlocked {
                nextAirdrop = played + Double.random(in: game.airdropInterval, using: &rng)
                if Double.random(in: 0..<1, using: &rng) < catchRate {
                    game.claimAirdrop(game.airdropKind(roll: Double.random(in: 0..<1, using: &rng)), at: now)
                }
            }
            if second % 2 == 0 { shop() }
            if second % 30 == 0 {
                dailies()
                game.refreshAchievements()
                claimStarterMilestones()
            }
            notePrestige()
        }
        game.refreshAchievements()
        claimStarterMilestones()
    }

    mutating func leave(for seconds: TimeInterval) {
        now += seconds
        game.advance(to: now, wasAway: true)
        game.startReturnBullRun(after: seconds, at: now)
        noteMilestones(given: true)
        game.refreshAchievements()
        claimStarterMilestones()
        shop()
        notePrestige()
    }

    /// Notes the offline milestones reached since the last look.
    private mutating func noteMilestones(given: Bool = false) {
        for milestone in OfflineMilestone.allCases where milestonesAt[milestone] == nil && game.isReached(milestone) {
            milestonesAt[milestone] = elapsed
            if given { milestonesGiven.insert(milestone) }
        }
    }

    /// Presses Claim on every starter milestone that is done (the Goals page), whenever the player
    /// looks: the rewards are coins, or a short Bull Run, and are worth having early.
    mutating func claimStarterMilestones() {
        for milestone in game.claimableStarterMilestones where game.claim(milestone, at: now) != nil {
            starterClaimedAt[milestone] = elapsed
        }
    }

    /// Steps walked so far today: the day's steps spread evenly from 7 am to 10 pm.
    func stepsSoFarToday() -> Int {
        let sinceMidnight = now.timeIntervalSince(Calendar.current.startOfDay(for: now))
        let share = min(1, max(0, (sinceMidnight - 7 * 3_600) / (15 * 3_600)))
        return Int(Double(stepsPerDay) * share)
    }

    /// Connects Apple Health once steps unlock, then syncs: yesterday's full total and today's so far.
    private mutating func syncSteps() {
        guard stepsPerDay > 0 else { return }
        let today = dayKey(0)
        if !game.steps.isConnected { game.connectSteps(today: today) }
        guard game.steps.isConnected else { return }
        let days = [StepDay(key: dayKey(-1), steps: stepsPerDay), StepDay(key: today, steps: stepsSoFarToday())]
        game.creditSteps(days, today: today, at: now)
    }

    /// Today's quests, challenge and daily reward (from the second day on).
    private mutating func dailies() {
        let today = dayKey(0)
        syncSteps()
        game.refreshDaily(today: today, canWalk: stepsPerDay > 0, at: now)
        game.claimDailyReward(today: today, yesterday: dayKey(-1), at: now)
        for quest in game.daily.quests where !quest.isClaimed && game.isComplete(quest) {
            game.claimQuest(quest.id, at: now)
        }
    }

    /// The first of the day's quests still to do that's done in a game.
    private var questInAGame: Quest? {
        game.daily.quests.first { !$0.isClaimed && !game.isComplete($0) && $0.kind.game.map(game.isUnlocked) == true }
    }

    /// Does a quest that points don't measure (hands won at the casino, levels won), in the time
    /// a visit has for games. Returns whether it was one.
    private mutating func playForQuest(_ quest: Quest) -> Bool {
        let count = Int(quest.target)
        switch quest.kind {
        case .winBlackjack: game.stats.blackjackWins += count
        case .spinSlots: game.stats.slotsSpins += count
        case .cashOutMoon: game.stats.moonCashOuts += count
        case .winPoker: game.stats.pokerWins += count
        case .winTokenSwapLevels: game.stats.tokenSwapLevelWins += count
        case .clearPumpRounds: game.stats.pumpDumpRoundsCleared += count
        case .reach2048Goals: game.stats.merge2048Goals += count
        default: return false
        }
        return true
    }

    /// An average player's arcade game: the one a quest asks for, or any that's unlocked. The same
    /// score whatever they've bought, worth about 90 seconds of income per minute played before the
    /// reward bonuses (the Bonus Rewards and Arcade Champion, up to ×202.5), paid through the game's
    /// own reward, so the bonuses, quests, challenges, Arcade Rank and the week's variety goal all
    /// count.
    private mutating func playArcade(minutes: Double) {
        let quest = questInAGame
        if let quest, playForQuest(quest) { return }
        let games = MiniGame.allCases.filter { !$0.isCasino && game.isUnlocked($0) }
        guard let pick = quest?.kind.game ?? games.randomElement(using: &rng) else { return }
        let before = game.arcadeSnapshot
        let points = max(1, Int(45 * Tuning.arcadePayBoost * minutes / pick.secondsPerPoint))
        switch pick {
        case .tetris: game.finishTetris(score: points, lines: points / 150, rewardPoints: points)
        case .snake: game.finishSnake(score: points, length: points / SnakeGame.pointsPerCoin + 3)
        case .brickBreaker: game.finishBrickBreaker(score: points, bricks: points / 10, level: 2)
        case .bubbleBlaster: game.finishBubbleBlaster(score: points, popped: points / 10, bestShot: 6)
        case .merge2048: game.finishMerge2048(score: points, bestTile: 256)
        case .pumpDump: game.finishPumpDump(score: points, coinsHit: points / 12, bestCombo: 10)
        case .tokenSwap: game.finishTokenSwap(score: points, tokens: points / 14, bestChain: 3)
        case .invaders: game.finishInvaders(score: points, destroyed: points / 16, wave: 2)
        case .blackjack, .slots, .moon, .videoPoker: break
        }
        game.awardArcadeProgress(since: before, today: dayKey(0))
    }

    private mutating func notePrestige() {
        if firstPointAt == nil && game.claimablePrestigePoints >= 1 { firstPointAt = elapsed }
        guard prestigesWhenSuggested, game.isPrestigeRecommended else { return }
        while let next = nextGame, game.unlock(next) { gamesUnlockedAt[next] = elapsed }
        game.prestige(at: now)
        prestigeTimes.append(elapsed)
        while let perk = PerkID.allCases.filter(game.canBuy).min(by: { $0.cost < $1.cost }) {
            game.buyPerk(perk)
            perksBoughtAt[perk] = elapsed
        }
    }

    private var nextGame: MiniGame? {
        MiniGame.allCases.filter { !game.isUnlocked($0) }.min { $0.unlockCost < $1.unlockCost }
    }

    /// Unlocks the next game once it costs three minutes of income or less, saving for it meanwhile
    /// (after the first few miners: nobody buys Blackjack before a Chromebook).
    private mutating func saveForGames() -> Bool {
        guard game.totalMiners >= 10 else { return false }
        while let next = nextGame {
            guard game.unlock(next) else { return next.unlockCost <= income(game) * 180 }
            gamesUnlockedAt[next] = elapsed
        }
        return false
    }

    /// What `levels` more of Offline Mining add, as income per second of play: the extra time they
    /// pay between visits (and a milestone's bonus, if they reach one), spread over a visit.
    private func offlineMiningGain(levels: Int = 1) -> Double {
        var more = game
        more.offlineMiningLevel += levels
        return awayGain(of: more)
    }

    /// What one more level of Offline Efficiency adds, as income per second of play: the share of
    /// each absence it pays, spread over a visit. It counts from the start of the game: it raises
    /// what the five minutes away the game starts with pay, with or without Offline Mining.
    private func offlineEfficiencyGain() -> Double {
        var more = game
        more.powerUps[.offlineEfficiency] = game.powerUpLevel(.offlineEfficiency) + 1
        return awayGain(of: more)
    }

    /// What `better` pays for the time between visits over the game now, spread over a visit.
    private func awayGain(of better: GameState) -> Double {
        guard !awayHours.isEmpty else { return 0 }
        let extra = awayHours.reduce(0.0) { total, hours in
            total + better.paidAwaySeconds(min(hours * 3_600, better.timeAwayLimit))
                - game.paidAwaySeconds(min(hours * 3_600, game.timeAwayLimit))
        }
        return game.baseIdleIncome * extra / (sessionSeconds * Double(awayHours.count))
    }

    /// What a level of Airdrop Magnet or Bull Run Booster adds a second while playing, on average,
    /// from the airdrops caught (`catchRate` of one every few minutes): a Bull Run multiplies the
    /// whole income (taps follow production), and a coin or whale airdrop pays 20% more.
    private func airdropGain(of powerUp: PowerUpID, income current: Double) -> Double {
        let interval = (game.airdropInterval.lowerBound + game.airdropInterval.upperBound) / 2
        let caught = catchRate / interval
        switch powerUp {
        case .bullRunBooster:
            return current * Tuning.bullRunBoosterStep * Tuning.bullRunChance * game.bullRunDuration * caught
        case .airdropMagnet:
            let multiple = game.airdropPayMultiplier
            let perCatch = (1 - Tuning.bullRunChance - game.whaleChance) * game.coinAirdropAmount / multiple
                + game.whaleChance * game.whaleAmount / multiple
            return perCatch * Tuning.airdropMagnetStep * caught
        default:
            return 0
        }
    }

    private mutating func shop() {
        if saveForGames() { return }
        if buysAtRandom { return shopAtRandom() }
        while true {
            let current = max(income(game), 1e-9)
            let coins = game.coins
            var best: (score: Double, apply: (inout GameState) -> Bool, miner: MinerID?, upgrade: UpgradeID?, powerUp: PowerUpID?)?
            func consider(cost: Double, gain: Double, miner: MinerID? = nil, upgrade: UpgradeID? = nil,
                          powerUp: PowerUpID? = nil, _ apply: @escaping (inout GameState) -> Bool) {
                guard gain > 0 else { return }
                let score = max(0, (cost - coins) / current) + cost / gain
                if score < best?.score ?? .infinity { best = (score, apply, miner, upgrade, powerUp) }
            }
            for miner in MinerID.allCases where game.isRevealed(miner) {
                var copy = game
                copy.miners[miner, default: 0] += 1
                consider(cost: game.price(of: miner, quantity: 1), gain: income(copy) - current, miner: miner) {
                    $0.buy(miner, quantity: 1)
                }
                if let upgrade = game.availableMinerUpgrade(miner) {
                    var upgraded = game
                    upgraded.minerUpgrades[miner] = upgrade.level + 1
                    consider(cost: upgrade.price, gain: income(upgraded) - current) { $0.buyMinerUpgrade(miner) }
                }
            }
            for upgrade in UpgradeID.allCases where !game.upgrades.contains(upgrade) && game.isRevealed(upgrade) {
                switch upgrade.category {
                case .steps:
                    // A day's extra step coins, spread over the day's forty minutes of play.
                    guard stepsPerDay > 0, game.steps.isConnected else { continue }
                    var copy = game
                    copy.upgrades.insert(upgrade)
                    let extra = Double(stepsPerDay) * (copy.stepValue - game.stepValue)
                    consider(cost: upgrade.cost, gain: extra / 2_400, upgrade: upgrade) { $0.buy(upgrade) }
                case .miniGames:
                    // Worth about as much as a small production boost to someone who plays.
                    consider(cost: upgrade.cost, gain: current * 0.03, upgrade: upgrade) { $0.buy(upgrade) }
                case .tapping, .production:
                    var copy = game
                    copy.upgrades.insert(upgrade)
                    consider(cost: upgrade.cost, gain: income(copy) - current, upgrade: upgrade) { $0.buy(upgrade) }
                }
            }
            if let price = game.offlineMiningPrice {
                consider(cost: price, gain: offlineMiningGain()) { $0.buyOfflineMining() }
            }
            // All the way to the next milestone, for what it multiplies.
            if let milestone = game.nextOfflineMilestone, let price = game.price(of: milestone) {
                let levels = GameState.offlineMiningLevel(reaching: milestone.limit) - game.offlineMiningLevel
                if levels > 1 { consider(cost: price, gain: offlineMiningGain(levels: levels)) { $0.buyOfflineMining(levels: levels) } }
            }
            for powerUp in PowerUpID.allCases where game.isRevealed(powerUp) {
                guard let price = game.powerUpPrice(powerUp) else { continue }
                if powerUp == .offlineEfficiency {
                    consider(cost: price, gain: offlineEfficiencyGain(), powerUp: powerUp) { $0.buyPowerUp(powerUp) }
                    continue
                }
                if powerUp == .airdropMagnet || powerUp == .bullRunBooster {
                    consider(cost: price, gain: airdropGain(of: powerUp, income: current), powerUp: powerUp) { $0.buyPowerUp(powerUp) }
                    continue
                }
                var copy = game
                copy.powerUps[powerUp] = game.powerUpLevel(powerUp) + 1
                consider(cost: price, gain: income(copy) - current, powerUp: powerUp) { $0.buyPowerUp(powerUp) }
            }
            guard let best, best.apply(&game) else { return }
            noteMilestones()
            purchases += 1
            if played - lastPurchaseAt > longestWait {
                longestWait = played - lastPurchaseAt
                longestWaitAt = elapsed
            }
            lastPurchaseAt = played
            if let powerUp = best.powerUp { powerUpsBought.append((powerUp, game.powerUpLevel(powerUp), elapsed)) }
            if let miner = best.miner, firstBought[miner] == nil {
                firstBought[miner] = elapsed
                if miner == .desktop { chromebooksAtFirstDesktop = game.owned(.chromebook) }
                if miner == .gpuRig { desktopsAtFirstGPU = game.owned(.desktop) }
            }
            if let upgrade = best.upgrade, firstUpgrade[upgrade] == nil { firstUpgrade[upgrade] = elapsed }
        }
    }

    /// Buys anything on sale that it can afford, picked at random.
    private mutating func shopAtRandom() {
        for _ in 0..<40 {
            var offers: [(miner: MinerID?, upgrade: UpgradeID?, apply: (inout GameState) -> Bool)] = []
            for miner in MinerID.allCases where game.isRevealed(miner) && game.price(of: miner, quantity: 1) <= game.coins {
                offers.append((miner, nil, { $0.buy(miner, quantity: 1) }))
                if let next = game.availableMinerUpgrade(miner), next.price <= game.coins {
                    offers.append((nil, nil, { $0.buyMinerUpgrade(miner) }))
                }
            }
            for upgrade in UpgradeID.allCases where !game.upgrades.contains(upgrade) && game.isRevealed(upgrade)
                && upgrade.category != .steps && game.upgradePrice(upgrade) <= game.coins {
                offers.append((nil, upgrade, { $0.buy(upgrade) }))
            }
            if let price = game.offlineMiningPrice, price <= game.coins {
                offers.append((nil, nil, { $0.buyOfflineMining() }))
            }
            for powerUp in PowerUpID.allCases where game.isRevealed(powerUp) {
                guard let price = game.powerUpPrice(powerUp), price <= game.coins else { continue }
                offers.append((nil, nil, { $0.buyPowerUp(powerUp) }))
            }
            guard let pick = offers.randomElement(using: &rng), pick.apply(&game) else { return }
            noteMilestones()
            purchases += 1
            if let miner = pick.miner, firstBought[miner] == nil { firstBought[miner] = elapsed }
            if let upgrade = pick.upgrade, firstUpgrade[upgrade] == nil { firstUpgrade[upgrade] = elapsed }
        }
    }
}

/// The kinds of player the balance is measured with, from the least time a day to the most.
enum PlayerProfile: String, CaseIterable {
    /// Three one-minute looks a day: no airdrops, no arcade.
    case glance
    /// Three three-minute looks a day: few airdrops, no arcade.
    case quick
    /// Two five-minute looks a day: slow taps, half the airdrops, no arcade.
    case light
    /// Four five-minute visits a day, with a little arcade.
    case short
    /// Four ten-minute check-ins every 22 hours, away for up to ten hours: the player the game is
    /// tuned for.
    case casual
    /// The casual player, walking 5,000 steps a day.
    case walker
    /// The casual player, tapping ten times a second.
    case fast
    /// The casual player, who stops tapping once automatic taps are bought.
    case handsOff
    /// The casual player, who buys anything affordable at random.
    case random
    /// Two half-hour sittings a day, long enough for the whole active bonus.
    case sitter
    /// Eight quarter-hour sessions a day, tapping four times a second.
    case active

    /// Hours from the start of each session to the start of the next.
    var gaps: [Double] {
        switch self {
        case .glance, .quick: [5, 6, 13]
        case .light: [10, 14]
        case .short: [3, 4, 5, 12]
        case .casual, .walker, .fast, .handsOff, .random: [3, 4, 5, 10]
        case .sitter: [9, 13]
        case .active: [1.5, 1.5, 2, 2, 2, 3, 3, 9]
        }
    }

    /// Seconds played in a session.
    var session: Int {
        switch self {
        case .glance: 60
        case .quick: 180
        case .light, .short: 300
        case .casual, .walker, .fast, .handsOff, .random: 600
        case .sitter: 1_800
        case .active: 900
        }
    }

    func player(seed: UInt64 = 1, difficulty: Difficulty = .normal) -> SimulatedPlayer {
        let taps = switch self {
        case .light: 1
        case .active: 4
        case .fast: 10
        default: 3
        }
        var player = SimulatedPlayer(tapsPerSecond: taps, awayHours: gaps, seed: seed)
        player.sessionSeconds = Double(session)
        switch self {
        case .glance: (player.catchRate, player.arcadeSecondsPerTen) = (0, 0)
        case .quick: (player.catchRate, player.arcadeSecondsPerTen) = (0.3, 0)
        case .light: (player.catchRate, player.arcadeSecondsPerTen) = (0.5, 0)
        case .short: (player.catchRate, player.arcadeSecondsPerTen) = (0.6, 60)
        case .walker: player.stepsPerDay = 5_000
        case .handsOff: player.stopsTapping = true
        case .random: player.buysAtRandom = true
        case .casual, .fast, .sitter, .active: break
        }
        player.game.setDifficulty(difficulty)
        return player
    }
}

extension SimulatedPlayer {
    /// Plays `profile`'s sessions until `days` days have passed, calling `afterSession` when each
    /// one and the time away after it are over.
    mutating func play(_ profile: PlayerProfile, days: Double, afterSession: (SimulatedPlayer) -> Void = { _ in }) {
        while elapsed < days * 86_400 {
            for gap in profile.gaps where elapsed < days * 86_400 {
                play(seconds: profile.session)
                leave(for: gap * 3_600 - Double(profile.session))
                afterSession(self)
            }
        }
    }
}

extension QuestKind {
    /// The game it's played in, or nil for a quest outside the arcade.
    var game: MiniGame? {
        switch self {
        case .tapCoin, .buyMiners, .earnCoins, .catchAirdrops, .walkSteps, .sellTokens: nil
        case .winBlackjack: .blackjack
        case .spinSlots: .slots
        case .cashOutMoon: .moon
        case .winPoker: .videoPoker
        case .clearLines: .tetris
        case .eatSnakeCoins: .snake
        case .breakBricks: .brickBreaker
        case .popBubbles: .bubbleBlaster
        case .score2048, .reach2048Goals: .merge2048
        case .hitPumpCoins, .clearPumpRounds: .pumpDump
        case .matchTokens, .winTokenSwapLevels: .tokenSwap
        case .shootInvaders: .invaders
        }
    }
}
