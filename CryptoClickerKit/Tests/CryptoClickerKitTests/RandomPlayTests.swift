import Foundation
import Testing
@testable import CryptoClickerKit

/// Random players press everything, in any order and with any amounts, senseless ones too. After
/// every action the books must balance: each coin mined came from a source Statistics lists, each
/// reward was counted once, nothing is negative or infinite, and a refused action changes nothing.
@Suite("Random play")
struct RandomPlayTests {
    @Test(arguments: 1...24) func theBooksBalanceWhateverIsPressed(seed: UInt64) throws {
        var player = RandomPlayer(seed: seed)
        for step in 1...1_500 {
            let action = player.act()
            if let problem = player.problem {
                Issue.record("Seed \(seed), step \(step), after \(action): \(problem)")
                return
            }
            guard step.isMultiple(of: 150) else { continue }
            let data = try GameCoding.encoder().encode(player.game)
            let saved = try GameCoding.decoder().decode(GameState.self, from: data)
            if saved != player.game {
                Issue.record("Seed \(seed), step \(step): the save changed \(differences(player.game, saved))")
                return
            }
        }
        // It got somewhere, so the checks meant something.
        #expect(player.game.stats.lifetimeCoins > 1_000)
        #expect(player.done.count > 20, "only \(player.done.keys.sorted())")
    }

    /// The stored properties that differ, however deep, with both values.
    private func differences(_ a: Any, _ b: Any, _ name: String = "game") -> String {
        func same<T: Equatable>(_ a: T, _ b: Any) -> Bool { (b as? T) == a }
        if let a = a as? any Equatable, same(a, b) { return "" }
        let mine = Mirror(reflecting: a), theirs = Mirror(reflecting: b)
        guard mine.displayStyle == .struct, !mine.children.isEmpty, !(a is Date) else { return "\(name): \(a) → \(b)" }
        return zip(mine.children, theirs.children)
            .map { differences($0.value, $1.value, "\(name).\($0.label ?? "?")") }
            .filter { !$0.isEmpty }.joined(separator: "; ")
    }

    /// Between them the random players do everything the game can do.
    @Test func everyActionHappens() {
        var done: Set<String> = []
        for seed in 101...112 as ClosedRange<UInt64> {
            var player = RandomPlayer(seed: seed)
            for _ in 1...1_500 { player.act() }
            done.formUnion(player.done.keys)
        }
        let missing = Set(RandomPlayer.Action.allCases.map(\.rawValue)).subtracting(done)
        #expect(missing.isEmpty, "never done: \(missing.sorted())")
    }
}

private struct RandomPlayer {
    enum Action: String, CaseIterable {
        case wait, leave, tap, watchTaps, miner, minerUpgrade, upgrade, offlineMining, powerUp, difficulty
        case airdrop, missAirdrop, steps, daily, quest, dailyReward, starter, achievements, prestige, perk
        case buyTokens, sellTokens, unlock, blackjack, slots, moon, poker, arcade, tokenSwapLevel, dailyPuzzle, rank
    }

    private(set) var game = GameState(now: t0)
    private var now = t0
    private var rng: SeededGenerator
    /// Actions that did something, and how often.
    private(set) var done: [String: Int] = [:]
    /// Coins the test handed out so that everything can be afforded sooner or later.
    private var given = 0.0
    private var refused: String?

    init(seed: UInt64) { rng = SeededGenerator(seed: seed) }

    private mutating func roll(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &rng) }
    private mutating func chance(_ share: Double) -> Bool { Double.random(in: 0..<1, using: &rng) < share }
    private mutating func any<C: Collection>(_ values: C) -> C.Element { values.randomElement(using: &rng)! }
    /// Mostly sensible amounts, now and then a senseless one.
    private mutating func amount(_ range: ClosedRange<Int>) -> Int { chance(0.05) ? any([0, -1, -1_000, Int.max]) : roll(range) }
    private func day(_ offset: Int = 0) -> String { StepDay.key(for: now.addingTimeInterval(Double(offset) * 86_400)) }

    @discardableResult
    mutating func act() -> String {
        if chance(0.04) {
            let coins = pow(10, Double.random(in: 3...30, using: &rng))
            game.debugAddCoins(coins)
            given += coins
        }
        let action = any(Action.allCases)
        let before = game
        if perform(action) {
            done[action.rawValue, default: 0] += 1
        } else if game != before {
            refused = "it was refused but changed the game"
        }
        return action.rawValue
    }

    /// Does `action` with random choices; whether the game accepted it.
    private mutating func perform(_ action: Action) -> Bool {
        switch action {
        case .wait: now += Double(roll(1...50)); game.advance(to: now); return true
        case .leave: now += Double(roll(60...200_000)); game.advance(to: now); return true
        case .tap: return game.tap(count: roll(1...40), at: now, combo: roll(1...400)) > 0
        case .watchTaps: return game.applyWatchTaps(WatchTapBatch(taps: roll(1...300), date: now), at: now) != nil
        case .miner: return game.buy(any(MinerID.allCases), quantity: amount(1...60))
        case .minerUpgrade: return game.buyMinerUpgrade(any(MinerID.allCases))
        case .upgrade: return game.buy(any(UpgradeID.allCases))
        case .offlineMining: return game.buyOfflineMining()
        case .powerUp: return game.buyPowerUp(any(PowerUpID.allCases))
        case .difficulty: game.setDifficulty(any(Difficulty.allCases)); return true
        case .airdrop: game.claimAirdrop(any([AirdropKind.coins, .bullRun, .whale]), at: now); return true
        case .missAirdrop: game.missAirdrop(any([AirdropKind.coins, .bullRun, .whale]), at: now); return true
        case .steps:
            if !game.steps.isConnected { return game.connectSteps(today: day()) }
            game.creditSteps([StepDay(key: day(-1), steps: roll(0...30_000)), StepDay(key: day(), steps: roll(0...30_000))],
                             today: day(), at: now)
            return true
        case .daily: game.refreshDaily(today: day(), canWalk: chance(0.5), at: now); return true
        case .quest:
            game.refreshDaily(today: day(), canWalk: false, at: now)
            if chance(0.5) { game.debugCompleteQuests() }
            let ids = game.daily.quests.map(\.id)
            return ids.isEmpty ? false : game.claimQuest(any(ids), at: now) != nil || claimedNothing()
        case .dailyReward: return game.claimDailyReward(today: day(), yesterday: day(-1), at: now) != nil
        case .starter: return game.claim(any(StarterMilestone.allCases), at: now) != nil
        case .achievements: return !game.refreshAchievements().isEmpty
        case .prestige: return chance(0.2) && game.prestige(at: now) > 0
        case .perk: return game.buyPerk(any(PerkID.allCases))
        case .buyTokens: return game.buyTokens(any(TokenID.allCases), quantity: amount(1...500), at: now)
        case .sellTokens:
            let token = any(TokenID.allCases)
            return game.sellTokens(token, quantity: amount(1...max(1, game.tokenCount(token))), at: now) != nil
        case .unlock: return game.unlock(any(MiniGame.allCases))
        case .blackjack: return playBlackjack()
        case .slots:
            return game.spinSlots(any(TokenID.allCases), bet: amount(1...20), machine: any(SlotMachineKind.allCases), using: &rng) != nil
        case .moon:
            if game.moonRound == nil {
                return game.launchMoon(any(TokenID.allCases), bet: amount(1...20), autoCashOut: chance(0.5) ? 2 : nil, using: &rng)
            }
            return chance(0.1) ? game.refundMoonRound() != nil : game.settleMoon(after: Double(roll(0...20))) != nil
        case .poker:
            guard game.pokerRound != nil else { return game.dealPoker(any(TokenID.allCases), bet: amount(1...20), using: &rng) != nil }
            return chance(0.1) ? game.finishPokerRound() != nil : game.drawPoker(holding: Set((0..<5).filter { _ in chance(0.5) })) != nil
        case .arcade: return playArcade()
        case .tokenSwapLevel:
            game.finishTokenSwapLevel(any(TokenSwapLevel.all.prefix(6)), won: chance(0.7), score: roll(0...5_000), tokens: roll(0...200),
                                      bestChain: roll(1...6), specials: roll(0...4))
            return true
        case .dailyPuzzle:
            if chance(0.5) {
                game.finishMerge2048Daily(day: day(), score: roll(0...20_000), bestTile: 1 << roll(1...11))
            } else {
                game.finishTokenSwapDaily(day: day(), won: chance(0.7), tokens: roll(0...200), bestChain: roll(1...6), specials: roll(0...4))
            }
            return true
        case .rank:
            game.arcade.xp += roll(0...400)
            return game.awardArcadeProgress(since: game.arcadeSnapshot, today: day()) != nil || claimedNothing()
        }
    }

    /// For an action that sets something up before it asks: a refusal there isn't a pure one.
    private mutating func claimedNothing() -> Bool { true }

    private mutating func playBlackjack() -> Bool {
        let token = any(TokenID.allCases)
        if let stake = game.blackjackStake {
            if chance(0.1) { return game.refundBlackjackStake() != nil }
            let won = chance(0.45)
            game.settleBlackjack([BlackjackResult(outcome: won ? .win : .lose, bet: stake.amount, payout: won ? stake.amount * 2 : 0)],
                                 token: stake.token)
            return true
        }
        return game.placeBlackjackBet(token, amount: amount(1...20))
    }

    private mutating func playArcade() -> Bool {
        let before = game.arcadeSnapshot
        let points = chance(0.05) ? any([0, -5, 100_000_000]) : roll(1...20_000)
        switch any(MiniGame.allCases.filter { !$0.isCasino }) {
        case .tetris: game.finishTetris(score: points, lines: points / 150, rewardPoints: points)
        case .snake: game.finishSnake(score: points, length: points / 10 + 3)
        case .brickBreaker: game.finishBrickBreaker(score: points, bricks: points / 10, level: 2)
        case .bubbleBlaster: game.finishBubbleBlaster(score: points, popped: points / 10, bestShot: 6)
        case .merge2048: game.finishMerge2048(score: points, bestTile: 256)
        case .pumpDump: game.finishPumpDump(score: points, coinsHit: points / 12, bestCombo: 10)
        case .tokenSwap: game.finishTokenSwap(score: points, tokens: points / 14, bestChain: 3)
        case .invaders: game.finishInvaders(score: points, destroyed: points / 16, wave: 2)
        case .blackjack, .slots, .moon, .videoPoker: return false
        }
        game.awardArcadeProgress(since: before, today: day())
        return true
    }

    /// What is wrong with the game now, if anything.
    var problem: String? {
        if let refused { return refused }
        let stats = game.stats
        guard game.coins.isFinite, game.coins >= 0 else { return "the balance is \(game.coins)" }
        guard stats.lifetimeCoins.isFinite, stats.runCoins >= 0, stats.runCoins <= stats.lifetimeCoins * (1 + 1e-9) else {
            return "\(stats.runCoins) mined in the run, \(stats.lifetimeCoins) in all"
        }
        guard game.idleIncome(at: now).isFinite, game.tapValue(at: now).isFinite else { return "the income is \(game.idleIncome(at: now))" }
        if let token = TokenID.allCases.first(where: { game.tokenCount($0) < 0 }) { return "\(game.tokenCount(token)) \(token) tokens" }
        let sources = stats.earnedFromTaps + stats.earnedFromIdle + stats.earnedOffline + stats.earnedFromSteps + stats.earnedFromGames
            + stats.earnedFromAirdrops + stats.earnedFromDaily + stats.earnedFromGoals
        guard approx(stats.lifetimeCoins, sources + given, tolerance: 1e-6) else {
            return "\(stats.lifetimeCoins) mined, but the sources add up to \(sources + given)"
        }
        let rewards = RewardKind.allCases.reduce(0) { $0 + stats.rewardCoins[$1, default: 0] }
        guard approx(rewards, stats.earnedFromGoals + stats.earnedFromDaily, tolerance: 1e-6) else {
            return "the rewards add up to \(rewards), not \(stats.earnedFromGoals + stats.earnedFromDaily)"
        }
        let games = MiniGame.allCases.reduce(0) { $0 + stats.coinsFromGame[$1, default: 0] }
        guard approx(games, stats.earnedFromGames, tolerance: 1e-6) else { return "the games add up to \(games), not \(stats.earnedFromGames)" }
        if let kind = RewardKind.allCases.first(where: { stats.rewardCoins[$0, default: 0] > 0 && stats.rewardCounts[$0, default: 0] == 0 }) {
            return "\(kind) paid without being counted"
        }
        return nil
    }
}
