import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Daily quests")
struct DailyQuestTests {
    /// 10 coins per second.
    func player() -> GameState { GameState.make(miners: minersEarning(10)) }

    @Test func threeDifferentQuestsAreIssuedOncePerDay() {
        var game = player()
        game.refreshDaily(today: "2026-10-24", canWalk: false, at: t0)
        let quests = game.daily.quests
        #expect(quests.count == 3)
        #expect(Set(quests.map(\.kind)).count == 3)
        #expect(game.daily.questDay == "2026-10-24")
        // A brand-new game has no mini-games or steps, so only the basic quests can appear.
        #expect(Set(quests.map(\.kind)).isSubset(of: [.tapCoin, .buyMiners, .earnCoins, .catchAirdrops]))
        // Refreshing again the same day changes nothing...
        #expect(game.refreshDaily(today: "2026-10-24", canWalk: false, at: at(60)).isEmpty)
        #expect(game.daily.quests == quests)
        // ...and the same day always gets the same quests.
        var again = player()
        again.refreshDaily(today: "2026-10-24", canWalk: false, at: at(500))
        #expect(again.daily.quests.map(\.kind) == quests.map(\.kind))
        #expect(again.daily.quests.map(\.target) == quests.map(\.target))
    }

    @Test func unlockedGamesAndStepsWidenThePool() {
        var game = player()
        game.unlockedGames = Set(MiniGame.allCases)
        game.steps.isConnected = true
        game.stats.tokensBought = [.shibaInu: 1]
        #expect(game.eligibleQuestKinds(canWalk: true) == QuestKind.allCases)
        #expect(!game.eligibleQuestKinds(canWalk: false).contains(.walkSteps))
        var seen = Set<QuestKind>()
        for day in 1...28 {
            var copy = game
            copy.refreshDaily(today: String(format: "2026-11-%02d", day), canWalk: true, at: t0)
            seen.formUnion(copy.daily.quests.map(\.kind))
        }
        #expect(seen.count >= 10) // Different days bring different quests.
    }

    @Test func progressCountsFromWhenTheQuestWasIssued() throws {
        var game = player()
        game.stats.taps = 1_000
        game.daily.quests = [Quest(kind: .tapCoin, target: 200, baseline: 1_000, reward: .coins(seconds: 600))]
        game.daily.questDay = "2026-10-24"
        let quest = try #require(game.daily.quests.first)
        #expect(game.progress(of: quest) == 0)
        game.tap(count: 150, at: t0)
        #expect(game.progress(of: quest) == 150)
        #expect(!game.isComplete(quest))
        #expect(game.claimQuest(quest.id, at: t0) == nil) // Not finished yet.
        game.tap(count: 80, at: t0)
        #expect(game.progress(of: quest) == 200) // Never past the target.
        #expect(game.claimableQuestCount == 1)
        let coins = game.coins
        #expect(game.claimQuest(quest.id, at: t0) == .coins(6_000)) // 10 minutes of income.
        #expect(game.coins == coins + 6_000)
        #expect(game.stats.earnedFromDaily == 6_000)
        #expect(game.stats.questsCompleted == 1)
        #expect(game.claimQuest(quest.id, at: t0) == nil) // Only once.
        #expect(game.claimableQuestCount == 0)
    }

    @Test func finishedQuestsLeftUnclaimedArePaidAtMidnight() {
        var game = player()
        game.stats.airdrops = 3
        game.daily.quests = [
            Quest(kind: .catchAirdrops, target: 2, baseline: 1, reward: .coins(seconds: 1_200)), // Done.
            Quest(kind: .tapCoin, target: 500, baseline: 0, reward: .coins(seconds: 600)), // Not done.
        ]
        game.daily.questDay = "2026-10-24"
        let paid = game.refreshDaily(today: "2026-10-25", canWalk: false, at: t0)
        #expect(paid == [.coins(12_000)])
        #expect(game.stats.questsCompleted == 1)
        #expect(game.daily.questDay == "2026-10-25")
        #expect(game.daily.quests.count == 3)
        #expect(game.daily.quests.allSatisfy { !$0.isClaimed })
    }

    /// The first two days of dailies (the game's second and third) pay 60% and then 80% of the
    /// usual: the login reward, the quests and the challenge alike.
    @Test func theFirstTwoDaysOfDailiesPayLess() throws {
        var game = GameState.make(miners: minersEarning(10))
        game.unlockedGames = [.snake]
        game.daily.firstDay = "2026-10-01"
        func refresh(_ day: Int) {
            game.refreshDaily(today: "2026-10-0\(day)", canWalk: false, at: at(Double(day) * 86_400))
        }
        func coinSeconds(_ quest: Quest) -> Double? {
            if case .coins(let seconds) = quest.reward { seconds } else { nil }
        }
        refresh(2)
        #expect(game.daily.daysIssued == 1 && game.earlyDailyShare == 0.6)
        #expect(coinSeconds(game.daily.quests[0]) == 360 && coinSeconds(game.daily.quests[1]) == 720)
        #expect(game.daily.quests[2].reward != .bullRun)
        #expect(game.challengeReward == Tuning.challengeRewardSeconds * 0.6 * 10)
        #expect(game.claimDailyReward(today: "2026-10-02", yesterday: "2026-10-01", at: t0) == .coins(1_800))
        game.daily.challenge = DailyChallenge(day: "2026-10-02", kind: .snake, target: 1)
        #expect(game.finishSnake(score: 10, length: 4).challenge?.coins == Tuning.challengeRewardSeconds * 0.6 * 10)
        refresh(3)
        #expect(game.earlyDailyShare == 0.8)
        #expect(coinSeconds(game.daily.quests[0]) == 480 && coinSeconds(game.daily.quests[1]) == 960)
        #expect(game.challengeReward == Tuning.challengeRewardSeconds * 0.8 * 10)
        #expect(game.claimDailyReward(today: "2026-10-03", yesterday: "2026-10-02", at: t0) == .coins(4_800))
        refresh(4)
        #expect(game.earlyDailyShare == 1)
        #expect(coinSeconds(game.daily.quests[0]) == 600 && coinSeconds(game.daily.quests[1]) == 1_200)
        #expect(game.challengeReward == Tuning.challengeRewardSeconds * 10)
        // Counted in the save; a save from before, which has had dailies, is past its first days.
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.daily.daysIssued == 3)
        let older = try GameCoding.decoder().decode(DailyProgress.self, from: Data(#"{"streak": 3, "lastRewardDay": "2026-10-01"}"#.utf8))
        #expect(older.daysIssued > Tuning.earlyDailyShares.count)
        let fresh = try GameCoding.decoder().decode(DailyProgress.self, from: Data(#"{"firstDay": "2026-10-01"}"#.utf8))
        #expect(fresh.daysIssued == 0)
    }

    @Test func rewardsCanBeTokensOrABullRun() {
        var game = GameState.make(miners: [.server: 100]) // Tens of thousands of coins per second.
        #expect(game.tokenReward(worth: 400) == nil) // Not even five SafeMoon.
        #expect(game.tokenReward(worth: 4_000) == .tokens(.safeMoon, 40)) // SafeMoon below five Shiba Inu.
        #expect(game.tokenReward(worth: 5_000) == .tokens(.shibaInu, 5))
        #expect(game.tokenReward(worth: 2e6) == .tokens(.dogecoin, 20))
        #expect(game.tokenReward(worth: 5e17) == .tokens(.bitcoin, 500))
        // Worth more than 500 of the dearest: coins cover it instead.
        #expect(game.tokenReward(worth: 5.1e17) == nil && game.tokenReward(worth: 1e40) == nil)
        // A later run's token prices are higher, so tokens cover more.
        var later = game
        later.prestigePotentialClaimed = 1_000_000 // 10 octillion coins mined before this run.
        #expect(later.tokenPriceScale == 1e10)
        #expect(later.tokenReward(worth: 5.1e17) == .tokens(.xrp, 5) && later.tokenReward(worth: 5e27) == .tokens(.bitcoin, 500))
        game.daily.quests = [Quest(kind: .tapCoin, target: 1, baseline: 0, reward: .bullRun)]
        game.tap(at: t0)
        #expect(game.claimQuest(QuestKind.tapCoin.rawValue, at: at(10)) == .bullRun(multiplier: 7, duration: 60))
        #expect(game.boost?.endsAt == at(70))
    }

    /// Raises a 10-coins-a-second game's income to `income` with prestige points (5% each for the
    /// first 50, then with their square root: see `Tuning.prestigeGain(points:)`).
    func earning(_ income: Double, _ game: inout GameState) {
        let gain = income / 10 - 1, linear = Tuning.prestigeFullPoints * Tuning.productionPerPrestigePoint
        let points = gain <= linear ? gain / Tuning.productionPerPrestigePoint : Tuning.prestigeFullPoints * pow(gain / linear, 2)
        game.prestigePoints = Int(points.rounded())
        #expect(approx(game.rewardIncome, income))
    }

    @Test func rewardsGrowAtMostThreefoldOverTheDayAndTwofoldWhileWaitingToBeClaimed() throws {
        var game = player() // 10 coins per second.
        game.refreshDaily(today: "2026-10-24", canWalk: false, at: t0)
        #expect(game.daily.dayIncome == 10)
        game.daily.quests = [
            Quest(kind: .tapCoin, target: 10, baseline: Double(game.stats.taps), reward: .coins(seconds: 600)),
            Quest(kind: .catchAirdrops, target: 1, baseline: 0, reward: .coins(seconds: 1_200)),
        ]
        // Income grows tenfold before either is finished: their coins only threefold.
        earning(100, &game)
        let tap = try #require(game.daily.quests.first)
        #expect(game.rewardIncome(for: tap) == 30)
        #expect(game.payout(of: tap.reward, income: game.rewardIncome(for: tap)) == .coins(18_000))
        // Finished now, the first is worth what it was then: 30 a second, not 100...
        game.tap(count: 10, at: t0)
        game.advance(to: at(1))
        #expect(game.daily.quests[0].completedIncome.map { approx($0, 100) } == true)
        #expect(game.rewardIncome(for: game.daily.quests[0]) == 30)
        // ...and while it waits to be claimed it grows with income, but no more than twofold.
        earning(150, &game)
        #expect(approx(game.rewardIncome(for: game.daily.quests[0]), 45))
        earning(1_000, &game)
        #expect(game.rewardIncome(for: game.daily.quests[0]) == 60)
        #expect(game.claimQuest(tap.id, at: at(2)) == .coins(36_000))
        // The unfinished one is still held to three times the day's start...
        #expect(game.rewardIncome(for: game.daily.quests[1]) == 30)
        // ...and finished and claimed at once, it pays what it's worth then.
        game.stats.airdrops = 1
        #expect(game.claimQuest(QuestKind.catchAirdrops.rawValue, at: at(3)) == .coins(36_000))
    }

    @Test func theDailyRewardGrowsAtMostTwofoldAndTheChallengeThreefold() {
        var game = player()
        game.stats.longestStreak = 7 // Past the first week, when day 1 pays in full...
        game.daily.daysIssued = 5 // ...and past the first days of dailies.
        game.refreshDaily(today: "2026-10-24", canWalk: false, at: t0)
        earning(100, &game)
        // The daily reward is ready from the start of the day, so it waits at most twofold...
        #expect(game.streakRewardIncome == 20)
        #expect(game.claimDailyReward(today: "2026-10-24", yesterday: "2026-10-23", at: t0) == .coins(6_000))
        // ...and the challenge, finished later in the day, grows threefold at most.
        #expect(game.challengeRewardIncome == 30)
        #expect(game.challengeReward == Tuning.challengeRewardSeconds * 30)
        // A new day starts counting from the income then.
        game.refreshDaily(today: "2026-10-25", canWalk: false, at: at(86_400))
        #expect(game.daily.dayIncome.map { approx($0, 100) } == true)
        #expect(approx(game.streakRewardIncome, 100))
    }

    @Test func aPrestigeResizesUnfinishedQuestsForTheNewRun() throws {
        var game = GameState.make(miners: [.server: 100]) // Thousands of coins per second.
        game.stats.lifetimeCoins = 1e12
        game.refreshDaily(today: "2026-10-24", canWalk: false, at: t0)
        let before = game.rewardIncome
        game.daily.quests = [
            Quest(kind: .earnCoins, target: GameState.roundTarget(3_600 * before), baseline: game.stats.lifetimeCoins,
                  reward: .coins(seconds: 600)),
            Quest(kind: .tapCoin, target: 300, baseline: Double(game.stats.taps), reward: .tokens(.bitcoin, 5)),
        ]
        // A quarter of the way to its target when the run ends.
        game.stats.lifetimeCoins += game.daily.quests[0].target / 4
        #expect(game.prestige(at: at(10)) > 0)
        let after = game.rewardIncome
        #expect(after < before / 100)
        // The coin target is sized for the new run's income and keeps its progress...
        let earn = try #require(game.daily.quests.first { $0.kind == .earnCoins })
        #expect(earn.target == GameState.roundTarget(game.daily.quests[0].target))
        #expect(earn.target < GameState.roundTarget(3_600 * before) / 100)
        #expect(approx(game.progress(of: earn) / earn.target, 0.25, tolerance: 0.02))
        #expect(!game.isComplete(earn))
        // ...and tokens not yet claimed shrink with it, so the old run's income can't be sold into the new one.
        let tap = try #require(game.daily.quests.first { $0.kind == .tapCoin })
        #expect(tap.reward != .tokens(.bitcoin, 5))
        if case .tokens(let token, let count) = tap.reward {
            #expect(Double(count) * token.price <= 5 * TokenID.bitcoin.price * after / before * 5)
        }
        // Other targets don't depend on income and stay as they were.
        #expect(tap.target == 300)
    }

    @Test func coinTargetsAreRoundNumbers() {
        #expect(GameState.roundTarget(12) == 1_000)
        #expect(GameState.roundTarget(18_000) == 18_000)
        #expect(GameState.roundTarget(18_250) == 19_000)
        #expect(GameState.roundTarget(3.14159e12) == 3.2e12)
    }
}

@Suite("Daily reward")
struct DailyRewardTests {
    func player() -> GameState { GameState.make(miners: minersEarning(10)) } // 10 coins per second.

    @Test func dailiesStartOnTheGamesSecondDay() throws {
        var game = GameState(now: t0)
        let first = StepDay.key(for: t0)
        let second = StepDay.key(for: at(86_400))
        #expect(game.daily.firstDay == first)
        #expect(game.isFirstDay(first))
        // No reward, quests or challenge on the first day, even with a game unlocked...
        game.unlockedGames = [.tetris]
        #expect(!game.isDailyRewardReady(today: first))
        #expect(game.claimDailyReward(today: first, yesterday: "2000-01-01", at: t0) == nil)
        #expect(!game.needsDailyRefresh(today: first))
        #expect(game.refreshDaily(today: first, canWalk: false, at: t0).isEmpty)
        #expect(game.daily.quests.isEmpty && game.dailyChallenge(today: first) == nil)
        // ...then all of them from the next day on.
        #expect(game.isDailyRewardReady(today: second))
        #expect(game.needsDailyRefresh(today: second))
        game.refreshDaily(today: second, canWalk: false, at: at(86_400))
        #expect(game.daily.quests.count == 3)
        #expect(game.dailyChallenge(today: second) != nil)
        // (The very first day 1 pays 60%: five minutes of the minimum income, cut to three.)
        #expect(game.claimDailyReward(today: second, yesterday: first, at: at(86_400)) == .coins(180))
        #expect(game.daily.streak == 1)
        // The day is saved, and games begun before it was (with no first day) are never held back.
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.daily.firstDay == first)
        let older = try GameCoding.decoder().decode(DailyProgress.self, from: Data(#"{"streak": 3}"#.utf8))
        #expect(older.firstDay == nil)
        #expect(player().isDailyRewardReady(today: StepDay.key(for: t0)) == false)
        var veteran = player()
        veteran.daily = older
        #expect(veteran.isDailyRewardReady(today: StepDay.key(for: t0)))
    }

    @Test func theStreakGrowsOnConsecutiveDaysAndRestartsAfterAGap() {
        var game = player()
        game.stats.longestStreak = 7 // Past the first week: every day pays in full.
        #expect(game.isDailyRewardReady(today: "2026-10-01"))
        #expect(game.claimDailyReward(today: "2026-10-01", yesterday: "2026-09-30", at: t0) == .coins(3_000))
        #expect(game.daily.streak == 1)
        #expect(!game.isDailyRewardReady(today: "2026-10-01"))
        #expect(game.claimDailyReward(today: "2026-10-01", yesterday: "2026-09-30", at: t0) == nil)
        #expect(game.claimDailyReward(today: "2026-10-02", yesterday: "2026-10-01", at: t0) == .coins(6_000))
        #expect(game.daily.streak == 2)
        #expect(game.currentStreak(today: "2026-10-03", yesterday: "2026-10-02") == 2)
        // Missing a day breaks the streak.
        #expect(game.currentStreak(today: "2026-10-04", yesterday: "2026-10-03") == 0)
        #expect(game.streakIfClaimed(today: "2026-10-04", yesterday: "2026-10-03") == 1)
        game.claimDailyReward(today: "2026-10-04", yesterday: "2026-10-03", at: t0)
        #expect(game.daily.streak == 1)
        #expect(game.stats.longestStreak == 7)
    }

    @Test func theVeryFirstDayOneAndDayTwoPayLessThenEveryDayPaysInFull() {
        var game = player() // 10 coins a second: day 1 is usually 3,000 coins, day 2 6,000.
        #expect(game.streakReward(day: 1) == .coins(seconds: 180))
        #expect(game.streakReward(day: 2) == .coins(seconds: 480))
        #expect(game.claimDailyReward(today: "2026-10-01", yesterday: "2026-09-30", at: t0) == .coins(1_800))
        // A broken streak: day 1 has been claimed before, so it pays in full; day 2 never has.
        #expect(game.claimDailyReward(today: "2026-10-03", yesterday: "2026-10-02", at: t0) == .coins(3_000))
        #expect(game.claimDailyReward(today: "2026-10-04", yesterday: "2026-10-03", at: t0) == .coins(4_800))
        game.claimDailyReward(today: "2026-10-05", yesterday: "2026-10-04", at: t0)
        // From then on, also after the streak breaks or the week starts again, both pay in full.
        #expect(game.streakReward(day: 1) == .coins(seconds: 300))
        #expect(game.streakReward(day: 2) == .coins(seconds: 600))
        #expect(game.claimDailyReward(today: "2026-10-07", yesterday: "2026-10-06", at: t0) == .coins(3_000))
        #expect(game.claimDailyReward(today: "2026-10-08", yesterday: "2026-10-07", at: t0) == .coins(6_000))
        #expect(game.streakReward(day: 8) == .coins(seconds: 300))
    }

    @Test func theWeekBuildsUpToABigSeventhDayAndRepeats() {
        var game = player()
        #expect(GameState.streakCycleDay(1) == 1)
        #expect(GameState.streakCycleDay(7) == 7)
        #expect(GameState.streakCycleDay(8) == 1)
        #expect(game.streakReward(day: 5) == .bullRun)
        #expect(game.streakReward(day: 7) == .coins(seconds: 3_600))
        #expect(game.streakReward(day: 14) == .coins(seconds: 3_600))
        // Day 3 pays a quarter of an hour of income in tokens, once that buys five or more.
        #expect(game.streakReward(day: 3) == .tokens(.shibaInu, 9))
        // Even a new player's quarter hour buys five SafeMoon, the cheapest token (100 coins).
        #expect(GameState.make().streakReward(day: 3) == .tokens(.safeMoon, 9))
        game.daily.streak = 9
        game.daily.lastRewardDay = "2026-10-01"
        #expect(game.claimDailyReward(today: "2026-10-02", yesterday: "2026-10-01", at: t0) == .tokens(.shibaInu, 9))
        #expect(game.tokenCount(.shibaInu) == 9)
    }

    @Test func luckyStreakDoublesDailyRewards() {
        var game = player()
        game.stats.longestStreak = 7
        game.perks = [.luckyStreak]
        #expect(game.claimDailyReward(today: "2026-10-01", yesterday: "2026-09-30", at: t0) == .coins(6_000))
        game.daily.quests = [Quest(kind: .tapCoin, target: 1, baseline: 0, reward: .tokens(.shibaInu, 5))]
        game.tap(at: t0)
        #expect(game.claimQuest(QuestKind.tapCoin.rawValue, at: t0) == .tokens(.shibaInu, 10))
        #expect(game.tokenCount(.shibaInu) == 10)
    }
}

@Suite("Daily challenge")
struct DailyChallengeTests {
    func player(_ games: Set<MiniGame> = []) -> GameState {
        var game = GameState.make(miners: minersEarning(10)) // 10 coins per second.
        game.unlockedGames = games
        return game
    }

    func with(_ kind: DailyChallengeKind, target: Int, day: String = "2026-10-26", games: Set<MiniGame> = []) -> GameState {
        var game = player(games)
        game.daily.challenge = DailyChallenge(day: day, kind: kind, target: target)
        return game
    }

    @Test func aChallengeArrivesOnceAGameIsUnlocked() throws {
        var game = player()
        game.refreshDaily(today: "2026-10-26", canWalk: false, at: t0)
        #expect(game.daily.challenge == nil)
        #expect(!game.needsDailyRefresh(today: "2026-10-26"))
        game.unlockedGames.insert(.snake)
        #expect(game.needsDailyRefresh(today: "2026-10-26"))
        game.refreshDaily(today: "2026-10-26", canWalk: false, at: t0)
        let challenge = try #require(game.dailyChallenge(today: "2026-10-26"))
        #expect(challenge.kind == .snake)
        #expect(DailyChallengeKind.snake.targets.contains(challenge.target))
        #expect(challenge.goal == "Mine \(challenge.target) coins in one Hash Chain game")
        // Asking again the same day changes nothing, even with more games unlocked.
        game.unlockedGames.insert(.tetris)
        #expect(!game.needsDailyRefresh(today: "2026-10-26"))
        game.refreshDaily(today: "2026-10-26", canWalk: false, at: t0)
        #expect(game.daily.challenge == challenge)
        #expect(game.dailyChallenge(today: "2026-10-27") == nil)
    }

    @Test func challengesRotateAndDontRepeatTheDayBefore() {
        var game = player([.tetris, .snake, .merge2048, .blackjack])
        var kinds: [DailyChallengeKind] = []
        for day in 20...30 {
            game.refreshDaily(today: "2026-10-\(day)", canWalk: false, at: t0)
            kinds.append(game.daily.challenge?.kind ?? .arcadeMix)
        }
        for (yesterday, today) in zip(kinds, kinds.dropFirst()) {
            #expect(yesterday != today)
            #expect(yesterday.game == nil || yesterday.game != today.game) // Not even Blackjack's other one.
        }
        #expect(Set(kinds).count >= 3)
        // The arcade mix is possible with three arcade games unlocked.
        #expect(Set(kinds).isSubset(of: [.tetris, .snake, .merge2048, .blackjack, .blackjackNatural, .arcadeMix]))
        #expect(!player([.tetris, .snake, .blackjack]).eligibleChallengeKinds().contains(.arcadeMix))
    }

    @Test func aBestOfOneGameChallengeCountsTheBestGame() throws {
        var game = with(.snake, target: 12, games: [.snake])
        let first = game.finishSnake(score: 100, length: 13) // 10 coins.
        #expect(first.challenge == nil)
        #expect(game.daily.challenge?.progress == 10)
        let second = game.finishSnake(score: 50, length: 8)
        #expect(second.challenge == nil)
        #expect(game.daily.challenge?.progress == 10)
        let coinsBefore = game.coins
        let third = game.finishSnake(score: 120, length: 15)
        let reward = try #require(third.challenge)
        #expect(reward == ChallengeReward(coins: 9_000, weeklyBonus: 0)) // 15 minutes at 10 coins per second.
        #expect(game.coins == coinsBefore + third.coins + 9_000)
        #expect(game.daily.challenge?.isComplete == true)
        #expect(game.stats.challengesCompleted == 1)
        #expect(game.stats.earnedFromDaily == 9_000)
        // It pays once.
        #expect(game.finishSnake(score: 300, length: 33).challenge == nil)
        #expect(game.stats.challengesCompleted == 1)
    }

    @Test func defenseDayCountsTheInvadersShotInOneGame() throws {
        var game = with(.invaders, target: 40, games: [.invaders])
        #expect(DailyChallengeKind.invaders.dayName == "Defense Day")
        #expect(game.daily.challenge?.goal == "Shoot 40 invaders in one Scam Invaders game")
        game.finishInvaders(score: 900, destroyed: 30, wave: 1)
        game.finishInvaders(score: 400, destroyed: 20, wave: 1)
        #expect(game.daily.challenge?.progress == 30) // The best game, not the day's total.
        let paid = game.finishInvaders(score: 1_500, destroyed: 44, wave: 2)
        #expect(try #require(paid.challenge).coins == 9_000)
        // Shooting invaders is a quest once the game is unlocked.
        #expect(player().eligibleQuestKinds(canWalk: false).contains(.shootInvaders) == false)
        #expect(player([.invaders]).eligibleQuestKinds(canWalk: false).contains(.shootInvaders))
        #expect(QuestKind.shootInvaders.title(target: 60) == "Shoot 60 invaders in Scam Invaders")
    }

    @Test func otherGamesDontCount() {
        var game = with(.tetris, target: 2_000, games: [.tetris, .snake])
        game.finishSnake(score: 5_000, length: 400)
        #expect(game.daily.challenge?.progress == 0)
        game.finishTetris(score: 2_500, lines: 12, rewardPoints: 2_500)
        #expect(game.daily.challenge?.isComplete == true)
    }

    @Test func theNaturalChallengeCountsNaturalsOnly() {
        var game = with(.blackjackNatural, target: 1, games: [.blackjack])
        game.tokens = [.dogecoin: 20]
        game.placeBlackjackBet(.dogecoin, amount: 2)
        game.settleBlackjack([BlackjackResult(outcome: .win, bet: 1, payout: 2), BlackjackResult(outcome: .win, bet: 1, payout: 2)],
                             token: .dogecoin)
        #expect(game.daily.challenge?.progress == 0)
        game.placeBlackjackBet(.dogecoin, amount: 1)
        game.settleBlackjack([BlackjackResult(outcome: .blackjack, bet: 1, payout: 3)], token: .dogecoin)
        #expect(game.daily.challenge?.isComplete == true)
        #expect(DailyChallengeKind.blackjackNatural.game == .blackjack)
        #expect(DailyChallengeKind.blackjackNatural.goal(target: 1) == "Deal yourself a natural 21 today")
    }

    @Test func blackjackDaysAskForWinsOrANaturalButNoMoreOftenThanOtherGames() {
        var kinds: [DailyChallengeKind: Int] = [:]
        for day in 1...28 {
            var game = player([.blackjack, .slots])
            game.refreshDaily(today: String(format: "2026-11-%02d", day), canWalk: false, at: t0)
            if let kind = game.daily.challenge?.kind { kinds[kind, default: 0] += 1 }
        }
        let blackjackDays = kinds[.blackjack, default: 0] + kinds[.blackjackNatural, default: 0]
        #expect(blackjackDays > 0 && kinds[.slots, default: 0] > 0)
        #expect(kinds[.blackjackNatural, default: 0] > 0)
        // Two games, so about half the days each, whichever Blackjack challenge it is.
        #expect((7...21).contains(blackjackDays))
        #expect(!game(eligibleFor: [.blackjack]).contains(.blackjackNatural))
    }

    func game(eligibleFor games: Set<MiniGame>) -> [DailyChallengeKind] {
        player(games).eligibleChallengeKinds()
    }

    @Test func casinoChallengesAddUpOverTheDay() {
        var blackjack = with(.blackjack, target: 3, games: [.blackjack])
        blackjack.tokens = [.dogecoin: 20]
        blackjack.placeBlackjackBet(.dogecoin, amount: 2)
        blackjack.settleBlackjack([BlackjackResult(outcome: .win, bet: 1, payout: 2), BlackjackResult(outcome: .lose, bet: 1, payout: 0)],
                                  token: .dogecoin)
        blackjack.placeBlackjackBet(.dogecoin, amount: 1)
        blackjack.settleBlackjack([BlackjackResult(outcome: .push, bet: 1, payout: 1)], token: .dogecoin)
        #expect(blackjack.daily.challenge?.progress == 1)
        blackjack.placeBlackjackBet(.dogecoin, amount: 2)
        blackjack.settleBlackjack([BlackjackResult(outcome: .win, bet: 1, payout: 2), BlackjackResult(outcome: .blackjack, bet: 1, payout: 3)],
                                  token: .dogecoin)
        #expect(blackjack.daily.challenge?.isComplete == true)
        #expect(blackjack.stats.challengesCompleted == 1)

        var moon = with(.moon, target: 2, games: [.moon])
        moon.tokens = [.dogecoin: 100]
        var rng = SeededGenerator(seed: 1)
        for _ in 0..<40 where moon.daily.challenge?.isComplete == false {
            moon.launchMoon(.dogecoin, bet: 1, autoCashOut: 2, using: &rng)
            moon.settleMoon(after: 60)
        }
        #expect(moon.daily.challenge?.isComplete == true)
        #expect(moon.daily.challenge?.progress == 2)
    }

    @Test func theArcadeMixNeedsThreeDifferentGames() {
        var game = with(.arcadeMix, target: 3, games: [.tetris, .snake, .merge2048])
        game.finishSnake(score: 10, length: 4)
        game.finishSnake(score: 20, length: 5)
        game.finishTetris(score: 0, lines: 0, rewardPoints: 0) // Scoring nothing doesn't count.
        #expect(game.daily.challenge?.progress == 1)
        game.finishTetris(score: 300, lines: 1, rewardPoints: 300)
        #expect(game.finishMerge2048(score: 16, bestTile: 8).challenge != nil)
        #expect(game.daily.challenge?.gamesScored == [.snake, .tetris, .merge2048])
    }

    @Test func theFifthChallengeOfAWeekPaysTheWeeklyBonus() {
        var game = player([.snake])
        var bonuses: [Double] = []
        // Monday 19 October to Monday 26 October 2026.
        for day in 19...26 {
            game.daily.challenge = DailyChallenge(day: "2026-10-\(day)", kind: .snake, target: 1)
            bonuses.append(game.finishSnake(score: 10, length: 4).challenge?.weeklyBonus ?? -1)
        }
        #expect(bonuses == [0, 0, 0, 0, 72_000, 0, 0, 0]) // Two hours at 10 coins per second, on the fifth.
        #expect(game.challengesCompleted(inWeekOf: "2026-10-26") == 1)
        #expect(game.challengesCompleted(inWeekOf: "2026-10-25") == 0)
        #expect(game.stats.challengesCompleted == 8)
    }

    @Test func luckyStreakDoublesTheReward() {
        var game = with(.tetris, target: 100, games: [.tetris])
        game.perks = [.luckyStreak]
        #expect(game.finishTetris(score: 100, lines: 1, rewardPoints: 100).challenge?.coins == 18_000)
    }

    @Test func weeksStartOnMonday() {
        #expect(StepDay.weekKey(of: "2026-10-26") == "2026-10-26") // A Monday.
        #expect(StepDay.weekKey(of: "2026-10-25") == "2026-10-19") // A Sunday.
        #expect(StepDay.weekKey(of: "2026-10-21") == "2026-10-19")
        #expect(StepDay.weekKey(of: "2027-01-01") == "2026-12-28") // Across the new year.
        #expect(StepDay.weekKey(of: "2024-03-01") == "2024-02-26") // Across a leap day.
        #expect(StepDay.weekKey(of: "not a day") == "not a day")
    }

    @Test func anOlderSavesTetrisChallengeMakesWayForANewOne() throws {
        let json = #"{"streak": 2, "lastRewardDay": "2026-10-25", "challengeDay": "2026-10-25", "challengeBest": 900, "challengeRewarded": true}"#
        let daily = try GameCoding.decoder().decode(DailyProgress.self, from: Data(json.utf8))
        #expect(daily.challenge == nil)
        #expect(daily.streak == 2)
    }

    @Test func everyoneGetsTheSameTetrisPiecesAllDay() {
        #expect(GameState.dailyChallengeSeed(day: "2026-10-24") == GameState.dailyChallengeSeed(day: "2026-10-24"))
        #expect(GameState.dailyChallengeSeed(day: "2026-10-24") != GameState.dailyChallengeSeed(day: "2026-10-25"))
    }
}

@Suite("Income history")
struct IncomeHistoryTests {
    @Test func samplesAreTakenEveryMinuteAndThinnedAsTheyAge() {
        var game = GameState.make(miners: minersEarning(15)) // 15 coins a second.
        game.recordIncomeSample(at: t0)
        game.recordIncomeSample(at: at(30))
        #expect(game.incomeHistory == [IncomeSample(date: t0, income: 15)])
        game.recordIncomeSample(at: at(60))
        #expect(game.incomeHistory.count == 2)
        // The first hour keeps every minute.
        for minute in 2...59 { game.recordIncomeSample(at: at(Double(minute) * 60)) }
        #expect(game.incomeHistory.count == 60)
        // Then forty days: every five minutes, and every minute for the last two days. The last
        // hour stays in minutes, the rest of the day in five minutes, then half hours for the week,
        // six hours for the month and days beyond.
        var income = 15.0
        let fiveMinuteSteps = 38 * 288
        for step in 12...fiveMinuteSteps {
            if step % 50 == 0 { income += 1; game.miners = minersEarning(min(income, 50)) }
            game.recordIncomeSample(at: at(Double(step) * 300))
        }
        let lastFive = Double(fiveMinuteSteps) * 300
        for minute in 1...(2 * 1_440) { game.recordIncomeSample(at: at(lastFive + Double(minute) * 60)) }
        let end = at(lastFive + 2 * 86_400)
        let history = game.incomeHistory
        #expect(history.last?.date == end)
        #expect(history.map(\.date) == history.map(\.date).sorted())
        func count(_ hours: Range<Double>) -> Int {
            history.filter { hours.contains(end.timeIntervalSince($0.date) / 3_600) }.count
        }
        #expect(count(0..<1) == 60) // Minutes.
        #expect((275...277).contains(count(1..<24))) // 23 hours of five minutes.
        #expect((286...290).contains(count(24..<168))) // Six days of half hours.
        #expect((88...93).contains(count(168..<720))) // 23 days of six hours.
        #expect((9...11).contains(count(720..<961))) // Ten days.
        #expect(history.count < 760)
        // Each period keeps its highest income.
        #expect(history.first.map { $0.income >= 15 } == true)
        // A clock that jumps back drops the samples from the "future".
        game.recordIncomeSample(at: at(100 * 300))
        #expect(game.incomeHistory.last?.date == at(100 * 300))
        #expect(game.incomeHistory.allSatisfy { $0.date <= at(100 * 300) })
    }

    @Test func thinningKeepsTheHighestOfEachPeriodAndCapsTheCount() {
        let now = at(90 * 86_400)
        // Three samples in one six-hour period, ten days old.
        let base = 80 * 86_400.0
        let samples = [IncomeSample(date: at(base), income: 5), IncomeSample(date: at(base + 3_600), income: 9),
                       IncomeSample(date: at(base + 7_200), income: 7)]
        #expect(GameState.thinned(samples, at: at(base + 10 * 86_400)) == [samples[1]])
        // A sample from every day of six years is capped at the newest 2,000.
        let years = (0..<(6 * 365)).map { IncomeSample(date: at(Double($0) * 86_400 - 6 * 365 * 86_400 + 90 * 86_400), income: 1) }
        let capped = GameState.thinned(years, at: now)
        #expect(capped.count == Tuning.maxIncomeSamples)
        #expect(capped.last == years.last)
    }
}
