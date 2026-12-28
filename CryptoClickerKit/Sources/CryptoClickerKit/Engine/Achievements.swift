import Foundation

extension GameState {
    /// Current value of an achievement's metric. All metrics are lifetime highs.
    public func value(of metric: AchievementMetric) -> Double {
        switch metric {
        case .lifetimeCoins: stats.lifetimeCoins
        case .peakIncome: stats.peakIncome
        case .taps: Double(stats.taps)
        case .bestTap: stats.bestTap
        case .lifetimeSteps: Double(stats.lifetimeSteps)
        case .bestDaySteps: Double(stats.bestDaySteps)
        case .totalMiners: Double(stats.maxTotalMiners)
        case .miner(let miner): Double(stats.maxOwned[miner, default: 0])
        case .upgrades: Double(stats.maxUpgrades)
        case .minerUpgrades: Double(stats.minerUpgradesBought)
        case .bestCombo: Double(stats.bestCombo)
        case .blackjackWins: Double(stats.blackjackWins)
        case .blackjackNaturals: Double(stats.blackjackNaturals)
        case .tetrisLines: Double(stats.tetrisLines)
        case .tetrisBestScore: Double(stats.tetrisBestScore)
        case .slotsWins: Double(stats.slotsWins)
        case .snakeBestScore: Double(stats.snakeBestScore)
        case .bricksBroken: Double(stats.bricksBroken)
        case .bubblesPopped: Double(stats.bubblesPopped)
        case .merge2048BestTile: Double(stats.merge2048BestTile)
        case .moonBestMultiplier: stats.moonBestMultiplier
        case .pumpDumpCoinsHit: Double(stats.pumpDumpCoinsHit)
        case .pokerWins: Double(stats.pokerWins)
        case .tokenSwapTokens: Double(stats.tokenSwapTokens)
        case .challengesCompleted: Double(stats.challengesCompleted)
        case .tokensExchanged: Double(stats.totalTokensBought)
        case .token(let token): Double(stats.tokensBought[token, default: 0])
        case .tokensSold: Double(stats.tokensSold)
        case .questsCompleted: Double(stats.questsCompleted)
        case .longestStreak: Double(stats.longestStreak)
        case .airdrops: Double(stats.airdrops)
        case .whaleAirdrops: Double(stats.whaleAirdrops)
        case .prestiges: Double(stats.prestiges)
        case .perks: Double(perks.count)
        case .bestRunPoints: Double(stats.bestRunPoints)
        case .quickRuns: Double(stats.quickRuns)
        case .arcadeRank: Double(arcadeRank)
        case .tetrisSprints: Double(stats.tetrisSprints)
        case .brickBreakerBosses: Double(stats.brickBreakerBosses)
        case .bubbleBestWave: Double(stats.bubbleBestWave)
        case .tokenSwapStars: Double(tokenSwap.totalStars)
        case .merge2048DailyStars: Double(merge2048Daily.totalStars)
        case .weeklyVarietyGoals: Double(arcade.weeklyGoals)
        case .invadersDestroyed: Double(stats.invadersDestroyed)
        case .invadersBestWave: Double(stats.invadersBestWave)
        case .profitableSales: Double(stats.profitableSales)
        case .brickBreakerHardLevels: Double(stats.brickBreakerHardLevels)
        case .invadersHardWaves: Double(stats.invadersHardWaves)
        }
    }

    /// Stars earned in a collection's achievements.
    public func tiersEarned(in collection: AchievementCollection) -> Int {
        collection.achievements.reduce(0) { $0 + tiersEarned($1) }
    }

    /// Tiers earned for an achievement (0 to 4).
    public func tiersEarned(_ achievement: Achievement) -> Int {
        achievementTiers[achievement.id, default: 0]
    }

    /// The next threshold to reach, or `nil` when every tier is earned.
    public func nextThreshold(_ achievement: Achievement) -> Double? {
        let earned = tiersEarned(achievement)
        return earned < achievement.thresholds.count ? achievement.thresholds[earned] : nil
    }

    /// Records any newly reached tiers, pays for each star (`goalReward(.achievement)`) and returns
    /// them (for the unlock banner).
    /// Earned tiers are stored, so they stay earned even if a metric could ever drop.
    @discardableResult
    public mutating func refreshAchievements() -> [EarnedTier] {
        var newlyEarned: [EarnedTier] = []
        var reward = 0.0
        for achievement in AchievementCatalog.all {
            let current = value(of: achievement.metric)
            let reached = achievement.thresholds.lazy.filter { current >= $0 }.count
            let earned = tiersEarned(achievement)
            guard reached > earned else { continue }
            for tier in earned..<reached {
                newlyEarned.append(EarnedTier(achievement: achievement, tier: tier))
            }
            if reward == 0 { reward = goalReward(.achievement) } // Before the stars raise the income.
            achievementTiers[achievement.id] = reached
        }
        guard !newlyEarned.isEmpty else { return [] }
        credit(reward * Double(newlyEarned.count), source: .reward(.achievement), count: newlyEarned.count)
        awardAchievementXP(newlyEarned)
        return newlyEarned
    }
}
