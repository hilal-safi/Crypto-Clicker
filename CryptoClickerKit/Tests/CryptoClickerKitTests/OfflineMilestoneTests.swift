import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Offline milestones")
struct OfflineMilestoneTests {
    @Test func theyMarkABreakAStretchANightADayAndThree() {
        #expect(OfflineMilestone.allCases.map(\.limit) == [1_800, 7_200, 28_800, 86_400, 259_200])
        // Each multiplies what time away pays by more than the one before.
        let bonuses = OfflineMilestone.allCases.map(\.bonus)
        #expect(bonuses.count == Tuning.offlineMilestoneBonuses.count && bonuses.first.map { $0 > 1 } == true)
        #expect(zip(bonuses, bonuses.dropFirst()).allSatisfy { $0 < $1 })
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

    @Test func buyingTheWayToOneRaisesWhatTimeAwayPays() {
        var game = GameState.make(miners: [.desktop: 10])
        game.powerUps[.offlineEfficiency] = 30 // 20%.
        #expect(game.offlineMilestone == nil && game.nextOfflineMilestone == .backgroundMiner && game.offlineBonus == 1)
        #expect(approx(game.awayShare, 0.2))
        game.offlineMiningLevel = GameState.offlineLevel(of: .backgroundMiner) - 1
        #expect(game.price(of: .backgroundMiner) == game.offlineMiningPrice)
        game.coins = 1e30
        #expect(game.buyOfflineMining() == true)
        #expect(game.offlineMilestone == .backgroundMiner && game.nextOfflineMilestone == .autonomousOperation)
        #expect(game.price(of: .backgroundMiner) == nil)
        #expect(approx(game.awayShare, 0.2 * OfflineMilestone.backgroundMiner.bonus))
        #expect(approx(game.paidAwaySeconds(1_800), 1_800 * game.awayShare))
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
            #expect(approx(game.awayShare, 0.2 * milestone.bonus))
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
        let before = game.coins
        let share = game.awayShare, income = game.baseIdleIncome
        game.advance(to: at(days[2] + 20 * 3_600), wasAway: true)
        #expect(approx(game.coins - before, 7_200 * income * share))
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
        #expect(first.title == "Mine for 30m offline" && first.progress == 0 && first.reward == nil)
        #expect(first.detail == "Then time away pays \(CoinFormat.multiplier(OfflineMilestone.backgroundMiner.bonus))")
        game.offlineMiningLevel = GameState.offlineLevel(of: .backgroundMiner)
        let second = try #require(game.nextGoals.first { $0.kind == .offline })
        #expect(second.title == "Mine for 2h offline" && second.progress == 0)
        game.offlineMiningLevel = GameState.offlineLevel(of: .autonomousOperation) - 1
        #expect(game.nextGoals.first { $0.kind == .offline }.map { (0.9..<1).contains($0.progress) } == true)
        game.offlineMiningLevel = Tuning.offlineMiningMaxLevel
        #expect(!game.nextGoals.contains { $0.kind == .offline })
    }

    // MARK: Coming back

    @Test func aLongBreakStartsABullRun() {
        var game = GameState.make(miners: [.desktop: 1])
        let runs = Tuning.returnBullRuns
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

@Suite("Extra quests")
struct ExtraQuestTests {
    let day = "2026-10-05"

    /// A game on its fourth day of dailies with the day's quests issued, and claimed when `done`.
    func player(done: Bool = true, games: Set<MiniGame> = []) -> GameState {
        var game = GameState.make(miners: [.desktop: 10])
        game.unlockedGames = games
        game.daily.daysIssued = 3
        game.refreshDaily(today: day, canWalk: false, at: t0)
        if done {
            for index in game.daily.quests.indices { game.daily.quests[index].isClaimed = true }
        }
        return game
    }

    @Test func theyComeOnceTheDaysThreeAreClaimed() {
        var waiting = player(done: false)
        #expect(!waiting.hasClaimedTodaysQuests)
        #expect(waiting.refreshExtraQuest(at: t0) == nil)
        #expect(waiting.daily.extraQuest == nil)
        var game = player()
        #expect(game.refreshExtraQuest(at: t0) == nil)
        #expect(game.daily.extraQuest != nil && game.daily.extraQuestsDone == 0)
        // A new game has none on its first day.
        var fresh = GameState(now: t0)
        #expect(fresh.refreshExtraQuest(at: t0) == nil)
        #expect(fresh.daily.extraQuest == nil)
    }

    @Test func eachPaysByItselfAndBringsTheNext() throws {
        var game = player()
        game.refreshExtraQuest(at: t0)
        for number in 1...30 {
            let quest = try #require(game.daily.extraQuest)
            #expect(game.refreshExtraQuest(at: t0) == nil) // Not done yet.
            // Done: bump what it counts.
            game.daily.extraQuest = quest.restarted(target: quest.target, baseline: game.questMetric(quest.kind) - quest.target)
            let before = game.coins, income = game.rewardIncome
            let done = game.refreshExtraQuest(at: at(Double(number)))
            let payout = try #require(done)
            #expect(payout.quest.kind == quest.kind && payout.payout == .coins((Tuning.extraQuestSeconds * income).rounded()))
            #expect(game.coins == before + (Tuning.extraQuestSeconds * income).rounded())
            #expect(game.daily.extraQuestsDone == number && game.daily.extraQuest == payout.next)
            #expect(payout.next.kind != quest.kind) // Never the same twice in a row.
        }
        // They're counted apart from the day's quests, as daily rewards.
        #expect(game.stats.questsCompleted == 0 && game.rewardCount(.extraQuest) == 30)
        #expect(approx(game.stats.earnedFromDaily, 30 * Tuning.extraQuestSeconds * game.rewardIncome))
        // The next day's quests end them until those are claimed.
        game.refreshDaily(today: "2026-10-06", canWalk: false, at: at(86_400))
        #expect(game.daily.extraQuest == nil && game.daily.extraQuestsDone == 0)
    }

    @Test func theyTakeTurnsBetweenMiningAndTheArcade() {
        var game = player(games: [.snake, .tetris, .blackjack])
        var kinds: [QuestKind] = []
        for number in 0..<40 {
            game.daily.extraQuestsDone = number
            let quest = game.makeExtraQuest(for: day)
            #expect(quest == game.makeExtraQuest(for: day)) // The same however often it's made.
            kinds.append(quest.kind)
        }
        let mining: Set<QuestKind> = [.tapCoin, .buyMiners, .earnCoins, .catchAirdrops]
        #expect(kinds.enumerated().allSatisfy { mining.contains($1) == ($0 % 2 == 0) })
        #expect(Set(kinds.filter { !mining.contains($0) }) == [.eatSnakeCoins, .clearLines]) // Never the casino.
        // Without a game they're all for the Mine tab; airdrops only once they fall.
        var early = player()
        let first = (0..<40).map { number in
            early.daily.extraQuestsDone = number
            return early.makeExtraQuest(for: day).kind
        }
        #expect(Set(first) == [.tapCoin, .buyMiners, .earnCoins])
    }

    @Test func theyAskForLessThanTheDaysQuests() {
        let game = player()
        var rng = SeededGenerator(seed: 4)
        for kind in QuestKind.allCases {
            let smallest = (0..<60).map { _ in game.questTarget(kind, using: &rng) }.min() ?? 0
            #expect(game.extraQuestTarget(kind) <= smallest, "\(kind)")
            #expect(game.extraQuestTarget(kind) >= 1)
        }
        #expect(QuestKind.catchAirdrops.title(target: 1) == "Catch an airdrop")
        #expect(QuestKind.reach2048Goals.title(target: 1) == "Reach a miner goal in Merge Mining")
    }

    @Test func aPrestigeStartsOneOverAndASaveKeepsIt() throws {
        var game = player()
        game.refreshExtraQuest(at: t0)
        game.daily.extraQuestsDone = 4
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.daily.extraQuest == game.daily.extraQuest && saved.daily.extraQuestsDone == 4)
        game.stats.lifetimeCoins = 1e12
        #expect(game.prestige(at: at(5)) > 0)
        #expect(game.daily.extraQuest == nil && game.daily.extraQuestsDone == 4)
        game.refreshExtraQuest(at: at(6))
        #expect(game.daily.extraQuest != nil)
    }
}
