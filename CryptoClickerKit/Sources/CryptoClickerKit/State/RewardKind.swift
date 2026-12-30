import Foundation

/// The rewards Statistics lists one by one, with how many were earned and the coins they paid.
/// (Mini-games are counted game by game instead: `Stats.coinsFromGame`.)
public enum RewardKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case achievement, starterMilestone, newMiner, minerMilestone, upgrade, gameUnlock, offlineMilestone, arcadeRank
    case dailyReward, quest, challenge, weeklyGoal

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .achievement: localized("Achievements")
        case .starterMilestone: localized("Starter milestones")
        case .newMiner: localized("New miners")
        case .minerMilestone: localized("Miner milestones")
        case .upgrade: localized("Upgrades")
        case .gameUnlock: localized("Games unlocked")
        case .offlineMilestone: localized("Offline milestones")
        case .arcadeRank: localized("Arcade Ranks")
        case .dailyReward: localized("Daily rewards")
        case .quest: localized("Quests")
        case .challenge: localized("Daily challenges")
        case .weeklyGoal: localized("Weekly goals")
        }
    }

    /// Whether its coins count as daily rewards (`Stats.earnedFromDaily`) rather than goals
    /// (`Stats.earnedFromGoals`).
    var isDaily: Bool {
        switch self {
        case .dailyReward, .quest, .challenge, .weeklyGoal: true
        default: false
        }
    }
}

extension Stats {
    /// Counts rewards of a kind, with the coins they paid (none for tokens or a Bull Run).
    mutating func noteReward(_ kind: RewardKind, count: Int = 1, coins: Double = 0) {
        guard count > 0 else { return }
        rewardCounts[kind] = rewardCounts[kind, default: 0].addingCount(count)
        if coins > 0 { rewardCoins[kind, default: 0] += coins }
    }

    /// Coins from goals and daily rewards earned before they were counted by kind.
    public var earlierRewardCoins: Double {
        Self.uncounted(earnedFromGoals + earnedFromDaily, counted: rewardCoins.values.reduce(0, +))
    }

    /// Mini-game coins earned before they were counted by game.
    public var earlierGameCoins: Double {
        Self.uncounted(earnedFromGames, counted: coinsFromGame.values.reduce(0, +))
    }

    /// What `counted` leaves of `total`, but for the rounding of two long sums.
    private static func uncounted(_ total: Double, counted: Double) -> Double {
        let left = total - counted
        return left > total * 1e-6 && left >= 1 ? left : 0
    }
}

extension GameState {
    /// How many rewards of `kind` were earned, over every version: the ones the game has always
    /// counted from their own totals, the others since they were counted by kind.
    public func rewardCount(_ kind: RewardKind) -> Int {
        let counted = stats.rewardCounts[kind, default: 0]
        return switch kind {
        case .achievement: max(counted, earnedAchievementTiers)
        case .starterMilestone: max(counted, starterMilestonesClaimed.count)
        case .gameUnlock: max(counted, unlockedGames.count)
        case .arcadeRank: max(counted, arcadeRank - 1) // The first rank is where everyone starts.
        case .quest: max(counted, stats.questsCompleted)
        case .challenge: max(counted, stats.challengesCompleted)
        case .weeklyGoal: max(counted, arcade.weeklyGoals)
        default: counted
        }
    }
}
