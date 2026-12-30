#if DEBUG
import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Testing tools")
struct DebugToolsTests {
    @Test func addedCoinsCountAsMined() {
        var game = GameState.make()
        game.debugAddCoins(2e10)
        #expect(game.coins == 2e10)
        #expect(game.stats.lifetimeCoins == 2e10)
        #expect(game.isRevealed(.solarFarm)) // Upgrades appear at a tenth of their price earned this run.
        #expect(game.claimablePrestigePoints == 1) // And a prestige becomes available.
        game.debugAddCoins(-5)
        game.debugAddCoins(.nan)
        #expect(game.coins == 2e10)
    }

    @Test func tokensMinersAndUpgradesAreFree() {
        var game = GameState.make(miners: [.desktop: 3])
        game.debugAddTokens(100)
        #expect(TokenID.allCases.allSatisfy { game.tokenCount($0) == 100 })
        game.debugAddMiners(10)
        #expect(game.owned(.desktop) == 13)
        #expect(game.owned(.spaceColony) == 10)
        #expect(game.owned(.multiverseMiner) == 10 && game.owned(.infinityEngine) == 10)
        #expect(game.stats.maxTotalMiners == 203)
        game.debugGiveAllUpgrades()
        #expect(game.upgrades.count == UpgradeID.allCases.count)
        #expect(game.coins == 0)
    }

    @Test func unlocksAndEvents() {
        var game = GameState.make()
        game.debugUnlockAllGames()
        #expect(MiniGame.allCases.allSatisfy(game.isUnlocked))
        game.debugUnlockSteps()
        #expect(game.areStepsUnlocked)
        game.debugStartBullRun(at: t0)
        #expect(game.activeBoost(at: at(30))?.multiplier == Tuning.bullRunMultiplier)
    }

    @Test func prestigePointsAndDailies() {
        var game = GameState.make()
        game.debugAddPrestigePoints(40)
        #expect(game.availablePrestigePoints == 40)
        #expect(approx(game.prestigeBonus, 3))
        game.refreshDaily(today: "2026-10-24", canWalk: false, at: t0)
        #expect(game.claimableQuestCount == 0)
        game.debugCompleteQuests()
        #expect(game.claimableQuestCount == 3)
        game.claimDailyReward(today: "2026-10-24", yesterday: "2026-10-23", at: t0)
        #expect(!game.isDailyRewardReady(today: "2026-10-24"))
        game.debugResetDaily(yesterday: "2026-10-23")
        #expect(game.isDailyRewardReady(today: "2026-10-24"))
        #expect(game.streakIfClaimed(today: "2026-10-24", yesterday: "2026-10-23") == 2) // The streak goes on.
        #expect(game.daily.quests.isEmpty)
    }

    @Test func offlineMiningLevelsStayInRange() {
        var game = GameState.make()
        game.debugAddOfflineMining(hours: 4)
        #expect(game.offlineCap == 4 * 3_600)
        #expect(game.offlineMiningLevel == 103) // 55 levels to an hour, 24 to two, then 5 minutes a level.
        game.debugAddOfflineMining(hours: 4)
        #expect(game.offlineCap == 8 * 3_600)
        game.debugAddOfflineMining(hours: -7.5)
        #expect(game.offlineCap == 30 * 60)
        #expect(game.offlineMiningLevel == 25)
        game.debugAddOfflineMining(hours: 500)
        #expect(game.offlineMiningLevel == Tuning.offlineMiningMaxLevel)
        game.debugAddOfflineMining(hours: -1_000)
        #expect(game.offlineMiningLevel == 0)
    }

    @Test func rewindingPaysTimeAwayWithAReport() throws {
        var game = GameState.make(miners: minersEarning(20)) // 20 coins per second.
        game.debugAddOfflineMining(hours: 1)
        game.debugRewind(3_600)
        let result = game.advance(to: t0)
        let report = try #require(result)
        #expect(report.elapsed == 3_600)
        // 5% of the income, without Offline Efficiency, times the 30-minute milestone's bonus.
        #expect(approx(game.coins, 20 * 3_600 * 0.05 * OfflineMilestone.backgroundMiner.bonus))
        #expect(approx(report.efficiency, 0.05) && report.milestoneBonus == OfflineMilestone.backgroundMiner.bonus)
    }

    @Test func rewindingKeepsABullRunToTheTimeItHadLeft() throws {
        var game = GameState.make(miners: minersEarning(20))
        game.debugAddOfflineMining(hours: 1)
        game.powerUps[.offlineEfficiency] = PowerUpID.offlineEfficiency.maxLevel // All of the income.
        game.debugStartBullRun(at: t0)
        game.debugRewind(3_600)
        let result = game.advance(to: t0)
        let report = try #require(result)
        // The boost covers only its own duration at the start of the hour, then ends.
        let boosted = Tuning.bullRunDuration
        let expected = 20 * (3_600 - boosted) + 20 * Tuning.bullRunMultiplier * boosted
        #expect(approx(report.earned, expected * report.milestoneBonus))
        #expect(game.activeBoost(at: t0) == nil)
    }
}
#endif
