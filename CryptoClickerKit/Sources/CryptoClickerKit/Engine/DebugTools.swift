#if DEBUG
import Foundation

/// Testing aids for builds run from Xcode (the Debug configuration). They are compiled out of
/// release builds, so they can never reach the App Store.
extension GameState {
    /// Adds coins as if they had been mined: they count toward lifetime and run totals, so
    /// upgrades, achievements and prestige unlock just as they would in play.
    public mutating func debugAddCoins(_ amount: Double) {
        guard amount.isFinite, amount > 0 else { return }
        coins += amount
        stats.lifetimeCoins += amount
        stats.runCoins += amount
    }

    /// Adds `amount` of every token.
    public mutating func debugAddTokens(_ amount: Int) {
        for token in TokenID.allCases { giveTokens(token, amount: amount) }
    }

    /// Adds `count` of every miner without paying for them.
    public mutating func debugAddMiners(_ count: Int) {
        guard count > 0 else { return }
        for miner in MinerID.allCases {
            let total = owned(miner) + count
            miners[miner] = total
            stats.maxOwned[miner] = max(stats.maxOwned[miner, default: 0], total)
        }
        stats.maxTotalMiners = max(stats.maxTotalMiners, totalMiners)
    }

    /// Gives every upgrade for free.
    public mutating func debugGiveAllUpgrades() {
        upgrades = Set(UpgradeID.allCases)
        stats.maxUpgrades = max(stats.maxUpgrades, upgrades.count)
    }

    /// Adds `hours` to the Offline Mining limit for free (a negative count takes them away), within
    /// its range.
    public mutating func debugAddOfflineMining(hours: Double) {
        offlineMiningLevel = Self.offlineMiningLevel(reaching: max(0, offlineCap + hours * 3_600))
    }

    /// Takes Offline Mining to its next milestone for free.
    public mutating func debugReachNextMilestone() {
        guard let next = nextOfflineMilestone else { return }
        reachOfflineMining(level: Self.offlineMiningLevel(reaching: next.limit), at: lastUpdate)
    }

    /// Puts every power-up at its last level.
    public mutating func debugMaxPowerUps() {
        for powerUp in PowerUpID.allCases { powerUps[powerUp] = powerUp.maxLevel }
    }

    public mutating func debugUnlockAllGames() {
        unlockedGames = Set(MiniGame.allCases)
    }

    /// Raises Arcade Rank to `rank` (Legend at 30), past every look a rank unlocks.
    public mutating func debugReachArcadeRank(_ rank: Int) {
        arcade.xp = max(arcade.xp, ArcadeRank.xpNeeded(forRank: rank))
    }

    /// Earns every tier of every achievement at once, unlocking every look the stars and
    /// achievements hold (coin finishes, rims, tap effects and the games' looks). Their production
    /// bonus comes with them. No banners: there would be hundreds.
    public mutating func debugEarnAllAchievements() {
        for achievement in AchievementCatalog.all {
            achievementTiers[achievement.id] = achievement.thresholds.count
        }
    }

    /// Counts enough taps to unlock steps, and adds the miner they wait for.
    public mutating func debugUnlockSteps() {
        stats.taps = max(stats.taps, Tuning.stepsUnlockTaps)
        if !hasStepsMiner { miners[Tuning.stepsUnlockMiner] = 1 }
    }

    public mutating func debugStartBullRun(at now: Date) {
        boost = Boost(multiplier: bullRunMultiplier, endsAt: now.addingTimeInterval(bullRunDuration))
    }

    /// Adds prestige points without prestiging: they add production and can be spent on perks.
    public mutating func debugAddPrestigePoints(_ points: Int) {
        guard points > 0 else { return }
        prestigePoints = Self.addingPoints(prestigePoints, min(points, Tuning.maxPrestigePoints))
    }

    /// Counts `count` more prestiges without starting over, for the coin finishes and achievements
    /// that prestiges unlock. The runs aren't added to the run history.
    public mutating func debugCountPrestiges(_ count: Int) {
        guard count > 0 else { return }
        stats.prestiges = stats.prestiges.addingCount(min(count, 1_000))
    }

    /// Marks today's quests as done, ready to claim.
    public mutating func debugCompleteQuests() {
        daily.quests = daily.quests.map { quest in
            quest.restarted(target: quest.target, baseline: questMetric(quest.kind) - quest.target)
        }
        noteQuestCompletions()
    }

    /// Makes the daily reward, new quests and a fresh daily challenge available again today (even on
    /// the game's first day), keeping the streak going.
    public mutating func debugResetDaily(yesterday: String) {
        daily.firstDay = nil
        if daily.lastRewardDay != nil { daily.lastRewardDay = yesterday }
        daily.questDay = nil
        daily.quests = []
        daily.challenge = nil
    }

    /// Counts `seconds` more in the app toward the active bonus.
    public mutating func debugStay(_ seconds: TimeInterval) {
        guard seconds.isFinite, seconds > 0 else { return }
        activeSince = (activeSince ?? lastUpdate).addingTimeInterval(-seconds)
    }

    /// Moves the game clock back, as if the app had been closed for `seconds`. The next
    /// `advance(to:)` then pays the time away (up to the Offline Mining limit) with a welcome-back report.
    /// A running Bull Run moves back too, so it covers only the time it had left when the player "left".
    public mutating func debugRewind(_ seconds: TimeInterval) {
        guard seconds.isFinite, seconds > 0 else { return }
        lastUpdate = lastUpdate.addingTimeInterval(-seconds)
        if let boost {
            self.boost = Boost(multiplier: boost.multiplier, endsAt: boost.endsAt.addingTimeInterval(-seconds))
        }
    }
}
#endif
