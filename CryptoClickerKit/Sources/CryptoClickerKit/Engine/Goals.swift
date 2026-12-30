import Foundation

/// One thing worth working toward next, for the Goals page: what it is, how far along it is, and
/// what it's worth.
public struct Goal: Equatable, Sendable, Identifiable {
    public enum Kind: String, CaseIterable, Sendable {
        case miner, milestone, upgrade, offline, game, achievement, arcadeRank, tokenSwap, prestige

        /// Small for what's bought over and over, large for firsts and ranks.
        public var size: Size {
            switch self {
            case .milestone, .upgrade: .small
            case .miner, .offline, .game, .achievement, .arcadeRank, .tokenSwap, .prestige: .large
            }
        }
    }

    /// How big a goal is: what reaching it pays, and where the Goals page lists it.
    public enum Size: CaseIterable, Sendable {
        case small, large

        /// What reaching one pays, in seconds of income.
        public var rewardSeconds: Double {
            switch self {
            case .small: Tuning.smallGoalSeconds
            case .large: Tuning.largeGoalSeconds
            }
        }
    }

    public let kind: Kind
    /// What to do: "Buy a Data Center", "Own 25 GPU Rigs".
    public let title: String
    /// What it brings, or how far there is to go.
    public let detail: String
    /// From 0 to 1.
    public let progress: Double
    /// The coins it pays when it's reached, at today's income; nil when it pays something else.
    public let reward: Double?

    public var id: String { kind.rawValue }

    init(_ kind: Kind, _ title: String, _ detail: String, progress: Double, reward: Double? = nil) {
        self.kind = kind
        self.title = title
        self.detail = detail
        self.progress = progress.isFinite ? min(max(progress, 0), 1) : 0
        self.reward = reward
    }
}

extension GameState {
    /// The next few meaningful goals, one of each kind that applies, in the order they matter for
    /// this run: the next miner, a milestone, the cheapest upgrade, the next offline milestone, the
    /// cheapest game to unlock, the closest achievement star, the next Arcade Rank, the next Token
    /// Swap level and the next prestige.
    public var nextGoals: [Goal] {
        [minerGoal, milestoneGoal, upgradeGoal, offlineGoal, gameGoal, achievementGoal, arcadeRankGoal, tokenSwapGoal, prestigeGoal]
            .compactMap(\.self)
    }

    /// Those of one size, the closest to done first (in the order above on a tie).
    public func nextGoals(_ size: Goal.Size) -> [Goal] {
        nextGoals.filter { $0.kind.size == size }.enumerated()
            .sorted { ($1.element.progress, $0.offset) < ($0.element.progress, $1.offset) }
            .map(\.element)
    }

    /// The one goal the Mine tab shows: the prestige when the Shop suggests one, otherwise this
    /// run's goal (the next miner, a milestone, an upgrade or a game to unlock) that's closest to
    /// done, the first of them on a tie. Nil once there's nothing left to buy or unlock.
    public var featuredGoal: Goal? {
        if isPrestigeRecommended, let prestige = prestigeGoal { return prestige }
        return [minerGoal, milestoneGoal, upgradeGoal, gameGoal].compactMap(\.self).max { $0.progress < $1.progress }
    }

    /// The next tier to buy, or what reveals it.
    private var minerGoal: Goal? {
        guard let miner = MinerID.allCases.first(where: { owned($0) == 0 }) else { return nil }
        if isRevealed(miner) {
            let price = price(of: miner, quantity: 1)
            return Goal(.miner, localized("Buy \(miner.article) \(miner.name)"),
                        localized("Mines \(CoinFormat.rate(rate(ofOneMore: miner))) a second · \(CoinFormat.short(price)) coins"),
                        progress: coins / price, reward: goalReward(.miner))
        }
        if stats.prestiges < miner.prestigesNeeded {
            let left = miner.prestigesNeeded - stats.prestiges
            let detail = stats.prestiges == 0
                ? localized("Three new miners appear after the first prestige")
                : left == 1 ? localized("It appears after your next prestige") : localized("It appears after \(left) more prestiges")
            return Goal(.miner, localized("Prestige to reveal the \(miner.name)"), detail,
                        progress: Double(claimablePrestigePoints) / Double(prestigePointsToRecommend))
        }
        return nil
    }

    /// The owned miner closest (in units) to its next milestone, which doubles its output.
    private var milestoneGoal: Goal? {
        let candidates = MinerID.allCases.compactMap { miner -> (miner: MinerID, next: Int, left: Int)? in
            let count = owned(miner)
            guard count > 0, let next = nextMilestone(for: miner) else { return nil }
            return (miner, next, next - count)
        }
        guard let best = candidates.min(by: { $0.left < $1.left }) else { return nil }
        let count = owned(best.miner)
        let previous = Tuning.milestones.last { $0 <= count } ?? 0
        return Goal(.milestone, localized("Own \(CoinFormat.grouped(best.next)) \(best.miner.pluralName)"),
                    localized("\(CoinFormat.grouped(best.left)) more doubles what they mine"),
                    progress: Double(count - previous) / Double(max(1, best.next - previous)), reward: goalReward(.milestone))
    }

    /// The cheapest upgrade on offer.
    private var upgradeGoal: Goal? {
        let offered = UpgradeID.allCases.filter { !upgrades.contains($0) && isRevealed($0) && $0.category != .steps }
        guard let upgrade = offered.min(by: { $0.cost < $1.cost }) else { return nil }
        let price = upgradePrice(upgrade)
        return Goal(.upgrade, localized("Buy \(upgrade.name)"), localized("\(CoinFormat.short(price)) coins in the Shop"),
                    progress: coins / price, reward: goalReward(.upgrade))
    }

    /// The next offline milestone, once there's a miner to work while the player is away: how far
    /// Offline Mining's levels have come toward it from the one before.
    private var offlineGoal: Goal? {
        guard totalMiners > 0 || offlineMiningLevel > 0, let next = nextOfflineMilestone else { return nil }
        let start = offlineMilestone.map(Self.offlineLevel) ?? 0, end = Self.offlineLevel(of: next)
        return Goal(.offline, localized("Mine for \(CoinFormat.timeLimit(next.limit)) offline"),
                    localized("Then a Bull Run for \(CoinFormat.duration(bullRun(for: next)))"),
                    progress: Double(offlineMiningLevel - start) / Double(max(1, end - start)), reward: goalReward(.offline))
    }

    /// The cheapest game still locked.
    private var gameGoal: Goal? {
        guard let game = MiniGame.allCases.filter({ !isUnlocked($0) }).min(by: { $0.unlockCost < $1.unlockCost }) else {
            return nil
        }
        let price = unlockPrice(game)
        return Goal(.game, localized("Unlock \(game.name)"), localized("\(CoinFormat.short(price)) coins in the Arcade"),
                    progress: coins / price, reward: goalReward(.game))
    }

    /// The achievement closest to its next star. The arcade's wait until there's a game to play
    /// (Arcade Rank starts at 1, so it would otherwise look a third done on day one).
    private var achievementGoal: Goal? {
        let hasGames = !unlockedGames.isEmpty
        let candidates = AchievementCatalog.all.compactMap { achievement -> (achievement: Achievement, value: Double, share: Double)? in
            if !hasGames && AchievementCatalog.arcadeIDs.contains(achievement.id) { return nil }
            guard let next = nextThreshold(achievement), next > 0 else { return nil }
            let value = self.value(of: achievement.metric)
            return (achievement, value, value / next)
        }
        guard let closest = candidates.max(by: { $0.share < $1.share }) else { return nil }
        let achievement = closest.achievement
        let tier = AchievementCatalog.tierNames[min(tiersEarned(achievement), AchievementCatalog.tierNames.count - 1)]
        let next = nextThreshold(achievement) ?? closest.value
        return Goal(.achievement, "\(tier) star: \(achievement.name)",
                    localized("\(achievement.detail): \(CoinFormat.short(closest.value)) of \(CoinFormat.short(next))"),
                    progress: closest.share, reward: goalReward(.achievement))
    }

    /// The next Arcade Rank, once a game is unlocked.
    private var arcadeRankGoal: Goal? {
        guard !unlockedGames.isEmpty else { return nil }
        let progress = arcadeRankProgress
        return Goal(.arcadeRank, localized("Arcade Rank \(arcadeRank + 1)"),
                    localized("\(CoinFormat.grouped(max(0, progress.needed - progress.xp))) XP to go"),
                    progress: Double(progress.xp) / Double(max(1, progress.needed)), reward: goalReward(.arcadeRank))
    }

    /// The next Token Swap level to win, once Token Swap is unlocked.
    private var tokenSwapGoal: Goal? {
        guard isUnlocked(.tokenSwap), tokenSwap.levelsWon < TokenSwapLevel.all.count,
              let level = TokenSwapLevel.number(tokenSwap.nextLevel) else { return nil }
        return Goal(.tokenSwap, localized("Win Token Swap level \(level.id)"), localized("\(level.name): its first star pays coins"),
                    progress: Double(tokenSwap.levelsWon) / Double(TokenSwapLevel.all.count))
    }

    /// Prestige points: the first one, then the prestige the Shop suggests.
    private var prestigeGoal: Goal? {
        if isPrestigeRecommended {
            return Goal(.prestige, localized("Prestige for \(CoinFormat.grouped(claimablePrestigePoints)) points"),
                        localized("Production \(CoinFormat.multiplier(prestigeSpeedUp)) as fast afterwards"), progress: 1)
        }
        if claimablePrestigePoints == 0 {
            return Goal(.prestige, prestigePoints == 0 ? localized("Your first prestige point") : localized("Your next prestige point"),
                        localized("At \(CoinFormat.short(nextPrestigePointAt)) coins mined in all"),
                        progress: stats.lifetimeCoins / nextPrestigePointAt)
        }
        return Goal(.prestige, localized("A prestige worth \(CoinFormat.grouped(prestigePointsToRecommend)) points"),
                    localized("\(CoinFormat.grouped(claimablePrestigePoints)) ready now; the Shop suggests prestiging at \(CoinFormat.grouped(prestigePointsToRecommend))"),
                    progress: Double(claimablePrestigePoints) / Double(prestigePointsToRecommend))
    }

    /// New points a prestige needs before the Shop suggests it: enough to speed production up by
    /// `recommendedPrestigeSpeedUp` (8 for the first; then, while points add 5% each, 17 plus 85%
    /// of the points already earned). A hair is taken off before rounding up, so floating-point
    /// noise can't ask for one point too many.
    public var prestigePointsToRecommend: Int {
        // The bonus to reach, and the fewest new points that reach it (it grows with points).
        let target = recommendedPrestigeSpeedUp * prestigeBonus / veteranBonus(prestiges: stats.prestiges + 1) - 1
        var low = 0, high = 1
        while high < Tuning.maxPrestigePoints, prestigeGain(prestigePoints + high) < target - 1e-9 { high = min(high * 2, Tuning.maxPrestigePoints) }
        while low + 1 < high {
            let middle = (low + high) / 2
            if prestigeGain(prestigePoints + middle) < target - 1e-9 { low = middle } else { high = middle }
        }
        return max(1, high)
    }

    /// What one more unit of `miner` adds to production, milestones aside.
    private func rate(ofOneMore miner: MinerID) -> Double {
        miner.baseRate * tierMultiplier(miner, owned: owned(miner) + 1) * globalMultiplier
    }
}

extension MinerID {
    /// "a" or "an", for "Buy an AI Miner".
    public var article: String {
        let first = name.lowercased().first
        return first.map { "aeiou".contains($0) } == true ? "an" : "a"
    }
}
