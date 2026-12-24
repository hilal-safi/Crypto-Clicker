import Foundation

/// The small bonus every goal on the Goals page pays when it's reached. It pays by itself, unlike
/// the starter milestones, which are claimed and worth far more.
extension Goal.Kind {
    /// What reaching it pays, in seconds of income. Token Swap's levels pay for their stars, and a
    /// prestige pays points.
    var rewardSeconds: Double? {
        switch self {
        case .miner, .game, .arcadeRank: Tuning.bigGoalSeconds
        case .milestone, .upgrade, .achievement: Tuning.smallGoalSeconds
        case .tokenSwap, .prestige: nil
        }
    }
}

extension GameState {
    /// The coins reaching `count` goals of a kind pays at today's income.
    public func goalReward(_ kind: Goal.Kind, count: Int = 1) -> Double {
        guard count > 0, let seconds = kind.rewardSeconds else { return 0 }
        return Self.wholeCoins(seconds * rewardIncome, minimum: 1) * Double(count)
    }

    /// The coins buying `quantity` more of `miner` pays in goals: its first of the run, and every
    /// milestone the purchase reaches.
    public func goalReward(buying miner: MinerID, quantity: Int) -> Double {
        let count = owned(miner)
        let reached = Tuning.milestones.filter { $0 > count && $0 - count <= quantity }.count
        guard count == 0 || reached > 0 else { return 0 }
        return goalReward(.miner, count: count == 0 ? 1 : 0) + goalReward(.milestone, count: reached)
    }

    /// Adds Arcade XP, and pays for the ranks it reaches. Returns the coins.
    @discardableResult
    mutating func addArcadeXP(_ xp: Int) -> Double {
        let before = arcadeRank
        arcade.xp = arcade.xp.addingCount(xp)
        let reward = goalReward(.arcadeRank, count: arcadeRank - before)
        credit(reward, source: .goals)
        return reward
    }
}
