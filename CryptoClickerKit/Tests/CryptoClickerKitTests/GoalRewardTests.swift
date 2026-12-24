import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Goal rewards")
struct GoalRewardTests {
    @Test func theyPayFarLessThanTheStarterMilestones() {
        let starters = StarterMilestone.allCases.compactMap { milestone -> Double? in
            if case .coins(let seconds) = milestone.reward { seconds } else { nil }
        }
        let goals = Goal.Kind.allCases.compactMap(\.rewardSeconds)
        #expect(goals.count == 6) // Token Swap pays for its stars, a prestige in points.
        #expect(goals.max().map { $0 * 3 <= starters.min() ?? 0 } == true)
        #expect(goals.min().map { $0 > 0 } == true)
    }

    @Test func buyingTheFirstOfAMinerPaysOnceARun() {
        var game = GameState.make(coins: 1e6, miners: minersEarning(10))
        let price = game.price(of: .gpuRig, quantity: 1)
        #expect(game.goalReward(buying: .gpuRig, quantity: 1) == 300) // 30 seconds of 10 a second.
        #expect(game.buy(.gpuRig, quantity: 1) == true)
        #expect(game.coins == 1e6 - price + 300)
        #expect(game.stats.earnedFromGoals == 300)
        #expect(game.goalReward(buying: .gpuRig, quantity: 1) == 0)
        game.buy(.gpuRig, quantity: 1)
        #expect(game.stats.earnedFromGoals == 300)
    }

    @Test func aPurchasePaysForEveryMilestoneItReaches() {
        var game = GameState.make(coins: 1e12, miners: [.chromebook: 24])
        let each = game.goalReward(.milestone)
        #expect(each == (Tuning.smallGoalSeconds * game.rewardIncome).rounded())
        #expect(game.goalReward(buying: .chromebook, quantity: 1) == each)
        #expect(game.goalReward(buying: .chromebook, quantity: 25) == each)
        #expect(game.goalReward(buying: .chromebook, quantity: 26) == each * 2) // 25 and 50.
        game.buy(.chromebook, quantity: 26)
        #expect(game.stats.earnedFromGoals == each * 2)
        #expect(game.goalReward(buying: .chromebook, quantity: 24) == 0)
    }

    @Test func aFailedPurchasePaysNothing() {
        var game = GameState.make(coins: 1)
        let bought = [game.buy(.chromebook, quantity: 1), game.buy(.coinClicker), game.unlock(.blackjack)]
        #expect(bought == [false, false, false])
        #expect(game.coins == 1 && game.stats.earnedFromGoals == 0)
    }

    @Test func anUpgradeAndAGamePay() {
        var game = GameState.make(coins: 1e6, miners: minersEarning(10))
        game.stats.runCoins = 1_000 // The upgrade shows in the Shop.
        #expect(game.buy(.coinClicker) == true)
        #expect(game.stats.earnedFromGoals == 200)
        let unlocking = game.goalReward(.game)
        #expect(game.unlock(.blackjack) == true)
        #expect(game.stats.earnedFromGoals == 200 + unlocking)
    }

    @Test func anAchievementStarPaysAtTheIncomeBeforeIt() {
        var game = GameState.make(miners: minersEarning(10))
        game.refreshAchievements() // Whatever the miners themselves had reached.
        let start = game.stats.earnedFromGoals
        let each = game.goalReward(.achievement)
        let rank = game.arcadeRank
        game.stats.taps = 1_000_000
        let earned = game.refreshAchievements()
        #expect(!earned.isEmpty && game.arcadeRank == rank)
        #expect(game.stats.earnedFromGoals - start == each * Double(earned.count))
        #expect(game.refreshAchievements().isEmpty)
        #expect(game.stats.earnedFromGoals - start == each * Double(earned.count))
    }

    @Test func aNewArcadeRankPaysOnce() {
        var game = GameState.make(miners: minersEarning(10))
        let before = game.arcadeSnapshot
        game.arcade.xp = ArcadeRank.xpNeeded(forRank: game.arcadeRank + 1) - 1
        game.stats.snakeGames = 1
        let award = game.awardArcadeProgress(since: before, today: "2026-01-05")
        #expect(award?.rankedUp == true)
        #expect(award?.rankReward == 300)
        #expect(game.stats.earnedFromGoals == 300)
        let again = game.addArcadeXP(0)
        #expect(again == 0)
    }

    @Test func theGoalsShowWhatTheyPay() {
        let game = GameState.make(coins: 1_000, miners: [.chromebook: 22])
        for goal in game.nextGoals {
            #expect(goal.reward == (goal.kind.rewardSeconds == nil ? nil : game.goalReward(goal.kind)), "\(goal.kind)")
        }
    }

    @Test func theyAreCountedApartAndSaved() throws {
        var game = GameState.make(coins: 1e6, miners: minersEarning(10))
        game.stats.runCoins = 1_000
        game.buy(.coinClicker)
        #expect(game.stats.earnedFromDaily == 0)
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.stats.earnedFromGoals == 200)
    }
}
