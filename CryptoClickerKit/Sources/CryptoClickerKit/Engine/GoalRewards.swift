import Foundation

/// The small bonus every goal on the Goals page pays when it's reached. It pays by itself, unlike
/// the starter milestones, which are claimed and worth far more.
extension Goal.Kind {
    /// What reaching it pays, in seconds of income. An offline milestone pays more for every absence
    /// after it, Token Swap's levels for their stars, and a prestige points.
    var rewardSeconds: Double? {
        switch self {
        case .miner, .milestone, .upgrade, .game, .achievement, .arcadeRank: Tuning.goalSeconds
        case .offline, .tokenSwap, .prestige: nil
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
        goalReward(.miner, count: owned(miner) == 0 ? 1 : 0)
            + goalReward(.milestone, count: milestonesReached(buying: miner, quantity: quantity))
    }

    /// How many milestones (25, 50, 75 owned...) buying `quantity` more of `miner` reaches.
    func milestonesReached(buying miner: MinerID, quantity: Int) -> Int {
        let count = owned(miner)
        return Tuning.milestones.filter { $0 > count && $0 - count <= quantity }.count
    }

    /// Adds Arcade XP, and pays for the ranks it reaches. Returns the coins.
    @discardableResult
    mutating func addArcadeXP(_ xp: Int) -> Double {
        let before = arcadeRank
        arcade.xp = arcade.xp.addingCount(xp)
        let ranks = arcadeRank - before
        let reward = goalReward(.arcadeRank, count: ranks)
        credit(reward, source: .reward(.arcadeRank), count: ranks)
        return reward
    }
}
