import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Offline milestones")
struct OfflineMilestoneTests {
    @Test func theyMarkABreakAStretchANightADayAndThree() {
        #expect(OfflineMilestone.allCases.map(\.limit) == [1_800, 7_200, 28_800, 86_400, 259_200])
        // Each starts a longer Bull Run than the one before.
        #expect(OfflineMilestone.allCases.map(\.bullRun) == [120, 180, 300, 420, 600])
        // A level stops exactly at each, the last at the last.
        for milestone in OfflineMilestone.allCases {
            #expect(GameState.offlineCap(level: GameState.offlineLevel(of: milestone)) == milestone.limit)
        }
        #expect(GameState.offlineLevel(of: .perpetualMining) == Tuning.offlineMiningMaxLevel)
        // The first three come for free, each later than the one before.
        let free = OfflineMilestone.allCases.map(\.freeAfterDays)
        #expect(free == Tuning.offlineMilestoneFreeDays.map { $0 } + [nil, nil])
        #expect(zip(Tuning.offlineMilestoneFreeDays, Tuning.offlineMilestoneFreeDays.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test func buyingTheWayToOneReachesItAndPaysTheSameShare() {
        var game = GameState.make(miners: [.desktop: 10])
        game.powerUps[.offlineEfficiency] = 30 // 20%.
        #expect(game.offlineMilestone == nil && game.nextOfflineMilestone == .backgroundMiner)
        #expect(approx(game.offlineEfficiency, 0.2))
        game.offlineMiningLevel = GameState.offlineLevel(of: .backgroundMiner) - 1
        #expect(game.price(of: .backgroundMiner) == game.offlineMiningPrice)
        game.coins = 1e30
        #expect(game.buyOfflineMining() == true)
        #expect(game.offlineMilestone == .backgroundMiner && game.nextOfflineMilestone == .autonomousOperation)
        #expect(game.price(of: .backgroundMiner) == nil)
        // It covers more time, at the share Offline Efficiency sets.
        #expect(approx(game.offlineEfficiency, 0.2) && approx(game.paidAwaySeconds(1_800), 360))
        #expect(game.journey.offlineMilestones == [.backgroundMiner: t0])
        #expect(game.offlineMilestonesReached == [.backgroundMiner])
        // Several at once, in one purchase.
        let left = GameState.offlineLevel(of: .overnightEmpire) - game.offlineMiningLevel
        #expect(game.price(of: .overnightEmpire) == game.offlineMiningPrice(levels: left))
        #expect(game.buyOfflineMining(levels: left) == true)
        #expect(game.offlineMilestone == .overnightEmpire)
        #expect(Set(game.journey.offlineMilestones.keys) == [.backgroundMiner, .autonomousOperation, .overnightEmpire])
    }

    @Test func aPrestigeKeepsTheLastOneReached() {
        for milestone in OfflineMilestone.allCases {
            var game = GameState.make(miners: [.desktop: 3])
            // Two levels past it (none past the last).
            game.offlineMiningLevel = min(GameState.offlineLevel(of: milestone) + 2, Tuning.offlineMiningMaxLevel)
            game.powerUps[.offlineEfficiency] = 100
            game.stats.lifetimeCoins = 1e13
            #expect(game.prestige(at: at(10)) > 0)
            #expect(game.offlineCap == milestone.limit && game.offlineMilestone == milestone, "\(milestone)")
            #expect(approx(game.offlineEfficiency, 0.2)) // Offline Efficiency still goes back.
        }
    }

    @Test func theFirstThreeComeForFreeWithTime() {
        var game = GameState.make(miners: [.chromebook: 1])
        let days = Tuning.offlineMilestoneFreeDays.map { Double($0) * 86_400 }
        game.advance(to: at(days[0] - 1))
        #expect(game.offlineMilestone == nil)
        // On the day, whether the game is open or the player comes back to it.
        game.advance(to: at(days[0]))
        #expect(game.offlineMilestone == .backgroundMiner && game.offlineCap == 1_800)
        #expect(game.journey.offlineMilestones == [.backgroundMiner: at(days[0])] && game.journey.offlineMining == at(days[0]))
        game.advance(to: at(days[1] + 5_000), wasAway: true)
        #expect(game.offlineMilestone == .autonomousOperation)
        game.advance(to: at(days[2] - 1))
        #expect(game.offlineMilestone == .autonomousOperation)
        // The time away before it is paid at the limit it was spent under.
        let before = game.stats.earnedOffline
        let share = game.offlineEfficiency, income = game.baseIdleIncome
        game.advance(to: at(days[2] + 20 * 3_600), wasAway: true)
        #expect(approx(game.stats.earnedOffline - before, 7_200 * income * share))
        #expect(game.offlineMilestone == .overnightEmpire && game.offlineCap == 8 * 3_600)
        // No more after that, and a prestige keeps it.
        game.advance(to: at(400 * 86_400))
        #expect(game.offlineCap == 8 * 3_600)
        game.stats.lifetimeCoins = 1e13
        #expect(game.prestige(at: at(400 * 86_400 + 1)) > 0)
        #expect(game.offlineCap == 8 * 3_600)
        // A game away for all of it catches up to the furthest at once.
        var away = GameState.make(miners: [.chromebook: 1])
        away.advance(to: at(days[2] + 1), wasAway: true)
        #expect(away.offlineMilestone == .overnightEmpire)
        #expect(away.journey.offlineMilestones.count == 3)
        // Whoever bought further keeps what they have.
        var bought = GameState.make()
        bought.offlineMiningLevel = GameState.offlineLevel(of: .globalNetwork)
        bought.advance(to: at(days[2] + 1))
        #expect(bought.offlineMiningLevel == GameState.offlineLevel(of: .globalNetwork))
        #expect(bought.freeDate(of: .backgroundMiner) == at(days[0]) && bought.freeDate(of: .globalNetwork) == nil)
    }

    @Test func theJourneyListsThemAndTheSaveKeepsThem() throws {
        var game = GameState.make(coins: 1e30, miners: [.desktop: 1])
        game.buyOfflineMining(levels: 1)
        game.advance(to: at(50))
        game.buyOfflineMining(levels: GameState.offlineLevel(of: .autonomousOperation) - 1)
        let entries = game.journeyEntries
        #expect(entries.contains { $0.kind == .offlineMilestone(.backgroundMiner) && $0.date == at(50) })
        let two = try #require(entries.first { $0.kind == .offlineMilestone(.autonomousOperation) })
        #expect(two.title == "Autonomous Operation: 2h away" && two.icon == "🤖")
        #expect(Set(entries.map(\.id)).count == entries.count)
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.journey == game.journey && saved.offlineMilestone == .autonomousOperation)
        // A save from before them has the limit it had, and what that is worth now.
        let old = try GameCoding.decoder().decode(GameState.self, from: Data(#"{"version": 18, "offlineMiningLevel": 139}"#.utf8))
        #expect(old.offlineCap == 8 * 3_600 && old.offlineMilestone == .overnightEmpire && old.journey.offlineMilestones.isEmpty)
    }

    @Test func theNextOneIsAGoalUntilTheLast() throws {
        var game = GameState.make()
        #expect(!game.nextGoals.contains { $0.kind == .offline }) // Nothing mines yet.
        game.miners = [.chromebook: 1]
        let first = try #require(game.nextGoals.first { $0.kind == .offline })
        #expect(first.title == "Mine for 30m offline" && first.progress == 0 && first.reward == game.goalReward(.offline))
        #expect(first.detail == "Then a Bull Run for 2m")
        game.offlineMiningLevel = GameState.offlineLevel(of: .backgroundMiner)
        let second = try #require(game.nextGoals.first { $0.kind == .offline })
        #expect(second.title == "Mine for 2h offline" && second.progress == 0)
        game.offlineMiningLevel = GameState.offlineLevel(of: .autonomousOperation) - 1
        #expect(game.nextGoals.first { $0.kind == .offline }.map { (0.9..<1).contains($0.progress) } == true)
        game.offlineMiningLevel = Tuning.offlineMiningMaxLevel
        #expect(!game.nextGoals.contains { $0.kind == .offline })
    }

    @Test func eachPaysOnceLikeAnyLargeGoalBoughtOrFree() {
        var game = GameState.make(coins: 1e30, miners: minersEarning(10))
        let each = game.goalReward(.offline)
        #expect(each == 600) // A minute of income.
        let levels = GameState.offlineLevel(of: .autonomousOperation)
        let price = game.offlineMiningPrice(levels: levels) ?? 0
        #expect(game.buyOfflineMining(levels: levels) == true)
        #expect(game.stats.earnedFromGoals == 2 * each && game.rewardCount(.offlineMilestone) == 2)
        #expect(approx(game.coins, 1e30 - price + 2 * each))
        #expect(game.buyOfflineMining(levels: 5) == true)
        #expect(game.rewardCount(.offlineMilestone) == 2)
        // A prestige keeps the milestone, so buying back up to it pays nothing.
        game.stats.lifetimeCoins = 1e14
        #expect(game.prestige(at: at(5)) > 0)
        game.coins = 1e30
        game.buyOfflineMining(levels: 5)
        #expect(game.offlineMilestone == .autonomousOperation && game.rewardCount(.offlineMilestone) == 2)
        // One that comes for free pays too.
        var free = GameState.make(miners: minersEarning(10))
        free.advance(to: at(Double(Tuning.offlineMilestoneFreeDays[0]) * 86_400 + 1), wasAway: true)
        #expect(free.offlineMilestone == .backgroundMiner && free.rewardCount(.offlineMilestone) == 1)
    }

    // MARK: Bull Runs

    @Test func reachingOneStartsItsBullRunOnce() {
        var game = GameState.make(coins: 1e40, miners: [.desktop: 1])
        game.buyOfflineMining(levels: GameState.offlineLevel(of: .backgroundMiner) - 1)
        #expect(game.boost == nil)
        game.buyOfflineMining()
        #expect(game.activeBoost(at: t0)?.multiplier == Tuning.bullRunMultiplier && game.boost?.endsAt == at(120))
        // Past it nothing more starts, and several at once start the last one's.
        game.advance(to: at(121))
        game.buyOfflineMining()
        #expect(game.boost == nil)
        game.buyOfflineMining(levels: GameState.offlineLevel(of: .overnightEmpire) - game.offlineMiningLevel)
        #expect(game.boost?.endsAt == at(121 + 300))
        // A longer one that is already running is kept.
        game.boost = Boost(multiplier: 7, endsAt: at(9_000))
        game.buyOfflineMining(levels: GameState.offlineLevel(of: .globalNetwork) - game.offlineMiningLevel)
        #expect(game.boost?.endsAt == at(9_000))
        // A prestige keeps the milestones, so buying past them again starts none.
        game.stats.lifetimeCoins = 1e14
        #expect(game.prestige(at: at(9_001)) > 0)
        game.coins = 1e40
        game.miners = [.desktop: 1]
        game.buyOfflineMining(levels: 5)
        #expect(game.activeBoost(at: at(9_001)) == nil)
        // Bull Market makes it longer, and nothing runs without a miner.
        game.perks = [.bullMarket]
        #expect(game.bullRun(for: .backgroundMiner) == 120 * Tuning.bullMarketDuration / Tuning.bullRunDuration)
        var empty = GameState.make(coins: 1e40)
        empty.buyOfflineMining(levels: GameState.offlineLevel(of: .backgroundMiner))
        #expect(empty.offlineMilestone == .backgroundMiner && empty.boost == nil)
    }

    @Test func aFreeOneStartsItsBullRunWhenThePlayerIsThereForIt() throws {
        let day = Double(Tuning.offlineMilestoneFreeDays[0]) * 86_400
        // With the game open, at once.
        var open = GameState.make(miners: [.desktop: 1])
        open.lastUpdate = at(day - 1)
        open.advance(to: at(day))
        #expect(open.offlineMilestone == .backgroundMiner && open.boost?.endsAt == at(day + 120))
        // While away, when the player is back and has seen what it brought.
        var away = GameState.make(miners: [.desktop: 1])
        let result = away.advance(to: at(day + 10), wasAway: true)
        let report = try #require(result)
        #expect(report.gift == .backgroundMiner && away.boost == nil)
        // The longer of that and the one for the break.
        #expect(away.returnBullRun(after: 60, gift: report.gift) == 120 && away.returnBullRun(after: 60) == nil)
        #expect(away.returnBullRun(after: 90 * 86_400, gift: .autonomousOperation) == 180)
        #expect(away.startReturnBullRun(after: report.elapsed, gift: report.gift, at: at(day + 20)) == 120)
        #expect(away.boost?.endsAt == at(day + 140))
        // Later absences bring no more of it.
        let later = away.advance(to: at(day + 10_000), wasAway: true)
        #expect(later != nil && later?.gift == nil)
    }

    // MARK: Coming back

    @Test func aLongBreakStartsABullRun() {
        var game = GameState.make(miners: [.desktop: 1])
        let runs = Tuning.returnBullRuns
        let hours: [Double] = [10, 16, 24], lasts: [Double] = [20, 60, 120]
        #expect(runs.map { $0.away / 3_600 } == hours && runs.map { $0.lasts } == lasts)
        #expect(zip(runs, runs.dropFirst()).allSatisfy { $0.away < $1.away && $0.lasts < $1.lasts })
        #expect(game.returnBullRun(after: runs[0].away - 1) == nil)
        for run in runs { #expect(game.returnBullRun(after: run.away) == run.lasts) }
        #expect(game.returnBullRun(after: 90 * 86_400) == runs.last?.lasts)
        // It runs from the moment the player is back, and pays while they play.
        let back = at(runs[0].away)
        game.advance(to: back, wasAway: true)
        #expect(game.startReturnBullRun(after: runs[0].away, at: back) == runs[0].lasts)
        #expect(game.activeBoost(at: back)?.multiplier == Tuning.bullRunMultiplier)
        #expect(game.boost?.endsAt == back.addingTimeInterval(runs[0].lasts))
        // Bull Market makes it last longer, like any other; nothing runs without a miner.
        game.perks = [.bullMarket]
        #expect(game.returnBullRun(after: runs[0].away) == runs[0].lasts * Tuning.bullMarketDuration / Tuning.bullRunDuration)
        var empty = GameState.make()
        #expect(empty.startReturnBullRun(after: 1e6, at: t0) == nil)
        #expect(empty.boost == nil)
    }

    // MARK: Several levels at once

    @Test func levelsCanBeBoughtTenAtATimeOrAsManyAsTheBalanceAllows() {
        var one = GameState.make(coins: 1e6), ten = one
        for _ in 0..<10 { #expect(one.buyOfflineMining() == true) }
        let price = ten.offlineMiningPrice(levels: 10)
        #expect(price == (1...10).reduce(0) { $0 + GameState.offlineMiningShopPrice(level: $1) })
        #expect(ten.buyOfflineMining(levels: 10) == true)
        #expect(one.offlineMiningLevel == 10 && ten.offlineMiningLevel == 10 && one.coins == ten.coins)
        // As many as the balance buys, and not one more.
        let count = ten.affordableOfflineMiningLevels
        #expect(count > 0 && ten.offlineMiningPrice(levels: count).map { $0 <= ten.coins } == true)
        #expect(ten.offlineMiningPrice(levels: count + 1).map { $0 > ten.coins } == true)
        #expect(ten.buyOfflineMining(levels: count + 1) == false)
        #expect(ten.buyOfflineMining(levels: count) == true)
        #expect(ten.affordableOfflineMiningLevels == 0)
        // The last few when fewer than asked are left; none, or a nonsense count, buys nothing.
        ten.offlineMiningLevel = Tuning.offlineMiningMaxLevel - 3
        ten.coins = 1e30
        #expect(ten.affordableOfflineMiningLevels == 3)
        #expect(ten.buyOfflineMining(levels: 0) == false)
        #expect(ten.buyOfflineMining(levels: -5) == false)
        #expect(ten.buyOfflineMining(levels: .max) == true)
        #expect(ten.offlineMiningLevel == Tuning.offlineMiningMaxLevel && ten.offlineMiningPrice(levels: 10) == nil)
        #expect(ten.buyOfflineMining(levels: 10) == false)
    }

    @Test(arguments: PowerUpID.allCases) func powerUpLevelsToo(powerUp: PowerUpID) {
        var one = GameState.make(coins: 1e25)
        one.stats.lifetimeCoins = 1e25
        one.stats.prestiges = 5
        var many = one
        let levels = min(3, powerUp.maxLevel)
        for _ in 0..<levels { #expect(one.buyPowerUp(powerUp) == true) }
        #expect(many.buyPowerUp(powerUp, levels: levels) == true)
        #expect(one.powerUpLevel(powerUp) == levels && many.powerUpLevel(powerUp) == levels)
        #expect(approx(one.coins, many.coins) && many.stats.powerUpLevelsBought == levels)
        // All of what's left at once, whatever is asked for.
        #expect(many.affordableLevels(of: powerUp) == powerUp.maxLevel - levels)
        #expect(many.buyPowerUp(powerUp, levels: .max) == (powerUp.maxLevel > levels))
        #expect(many.powerUpLevel(powerUp) == powerUp.maxLevel && many.stats.powerUpLevelsBought == powerUp.maxLevel)
        #expect(many.powerUpPrice(powerUp, levels: 1) == nil)
        #expect(many.buyPowerUp(powerUp, levels: 2) == false)
        #expect(many.buyPowerUp(powerUp, levels: 0) == false)
        // Not enough for all of them buys none.
        one.coins = (one.powerUpPrice(powerUp, levels: 2) ?? 1) * 0.999
        guard powerUp.maxLevel > levels else { return }
        #expect(one.buyPowerUp(powerUp, levels: 2) == false)
        #expect(one.powerUpLevel(powerUp) == levels)
    }
}
