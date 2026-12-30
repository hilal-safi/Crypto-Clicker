import Foundation

/// What a daily quest asks for. Progress counts up from the moment the quest is issued.
public enum QuestKind: String, Codable, CaseIterable, Sendable {
    case tapCoin, buyMiners, earnCoins, catchAirdrops, walkSteps
    case winBlackjack, spinSlots, clearLines, eatSnakeCoins, breakBricks, popBubbles, sellTokens, score2048
    case cashOutMoon, hitPumpCoins, winPoker, matchTokens
    case winTokenSwapLevels, clearPumpRounds, reach2048Goals
    case shootInvaders

    /// The instruction, with the target filled in: "Tap the coin 500 times".
    public func title(target: Double) -> String {
        let amount = CoinFormat.short(target)
        return switch self {
        case .tapCoin: localized("Tap the coin \(amount) times")
        case .buyMiners: localized("Buy \(amount) miners")
        case .earnCoins: localized("Earn \(amount) coins")
        case .catchAirdrops: target == 1 ? localized("Catch an airdrop") : localized("Catch \(amount) airdrops")
        case .walkSteps: localized("Walk \(amount) steps")
        case .winBlackjack: localized("Win \(amount) \(MiniGame.blackjack.name) hands")
        case .spinSlots: localized("Spin Crypto Slots \(amount) times")
        case .clearLines: localized("Clear \(amount) lines in \(MiniGame.tetris.name)")
        case .eatSnakeCoins: localized("Mine \(amount) coins in \(MiniGame.snake.name)")
        case .breakBricks: localized("Smash \(amount) hash blocks")
        case .popBubbles: localized("Pop \(amount) bubbles")
        case .sellTokens: localized("Sell \(amount) tokens on the market")
        case .score2048: localized("Score \(amount) points in \(MiniGame.merge2048.name)")
        case .cashOutMoon: localized("Cash out \(amount) times in To the Moon")
        case .hitPumpCoins: localized("Hit \(amount) coins in Pump and Dump")
        case .winPoker: localized("Win \(amount) \(MiniGame.videoPoker.name) hands")
        case .matchTokens: localized("Match \(amount) tokens in Token Swap")
        case .winTokenSwapLevels: target == 1 ? localized("Win a Token Swap level") : localized("Win \(amount) Token Swap levels")
        case .clearPumpRounds: localized("Clear \(amount) rounds in Pump and Dump")
        case .reach2048Goals:
            target == 1 ? localized("Reach a miner goal in \(MiniGame.merge2048.name)")
                : localized("Reach \(amount) miner goals in \(MiniGame.merge2048.name)")
        case .shootInvaders: localized("Shoot \(amount) invaders in Scam Invaders")
        }
    }

    /// SF Symbol shown with the quest.
    public var symbol: String {
        switch self {
        case .tapCoin: "hand.tap.fill"
        case .buyMiners: "cpu"
        case .earnCoins: "bitcoinsign.circle.fill"
        case .catchAirdrops: "shippingbox.fill"
        case .walkSteps: "figure.walk"
        case .winBlackjack: "suit.spade.fill"
        case .spinSlots: "dollarsign.arrow.circlepath"
        case .clearLines: "square.stack.3d.down.forward.fill"
        case .eatSnakeCoins: "arrow.turn.up.right"
        case .breakBricks: "square.grid.3x2.fill"
        case .popBubbles: "circle.hexagongrid.fill"
        case .sellTokens: "chart.line.uptrend.xyaxis"
        case .score2048: "square.grid.3x3.fill"
        case .cashOutMoon: "airplane.departure"
        case .hitPumpCoins: "hammer.fill"
        case .winPoker: "suit.diamond.fill"
        case .matchTokens: "diamond.fill"
        case .winTokenSwapLevels: "star.circle.fill"
        case .clearPumpRounds: "flag.checkered"
        case .reach2048Goals: "target"
        case .shootInvaders: "scope"
        }
    }
}

extension QuestKind {
    /// The game it's played in, or nil for a quest outside the arcade.
    var game: MiniGame? {
        switch self {
        case .tapCoin, .buyMiners, .earnCoins, .catchAirdrops, .walkSteps, .sellTokens: nil
        case .winBlackjack: .blackjack
        case .spinSlots: .slots
        case .cashOutMoon: .moon
        case .winPoker: .videoPoker
        case .clearLines: .tetris
        case .eatSnakeCoins: .snake
        case .breakBricks: .brickBreaker
        case .popBubbles: .bubbleBlaster
        case .score2048, .reach2048Goals: .merge2048
        case .hitPumpCoins, .clearPumpRounds: .pumpDump
        case .matchTokens, .winTokenSwapLevels: .tokenSwap
        case .shootInvaders: .invaders
        }
    }
}

/// What a quest or a streak day pays.
public enum QuestReward: Codable, Equatable, Sendable {
    /// Coins worth this many seconds of income at the moment the reward is claimed.
    case coins(seconds: Double)
    case tokens(TokenID, Int)
    case bullRun
}

/// What a claimed reward actually paid.
public enum RewardPayout: Equatable, Sendable {
    case coins(Double)
    case tokens(TokenID, Int)
    case bullRun(multiplier: Double, duration: TimeInterval)
}

/// An extra quest that was just done: what it paid, and the one that follows it.
public struct ExtraQuestPayout: Equatable, Sendable {
    public let quest: Quest
    public let payout: RewardPayout
    public let next: Quest
}

/// One of the day's three quests, or an extra one after them.
public struct Quest: Codable, Equatable, Sendable, Identifiable {
    public let kind: QuestKind
    public let target: Double
    /// The tracked statistic when the quest was issued; progress counts up from here.
    public let baseline: Double
    public internal(set) var reward: QuestReward
    public internal(set) var isClaimed = false
    /// Income when it was finished, so waiting to claim can't grow its coins more than
    /// `Tuning.dailyRewardClaimCap` times. `nil` until finished.
    public internal(set) var completedIncome: Double?

    public var id: String { kind.rawValue }
    public var title: String { kind.title(target: target) }

    init(kind: QuestKind, target: Double, baseline: Double, reward: QuestReward) {
        self.kind = kind
        self.target = target
        self.baseline = baseline
        self.reward = reward
    }

    /// The same quest counting `target` from `baseline` (after a prestige, for a target sized by income).
    func restarted(target: Double, baseline: Double) -> Quest {
        var quest = Quest(kind: kind, target: target, baseline: baseline, reward: reward)
        quest.isClaimed = isClaimed
        quest.completedIncome = completedIncome
        return quest
    }
}

/// What a daily challenge asks for. Each kind belongs to one game (or, for the arcade mix, to
/// three of them), and is only picked once that game is unlocked.
public enum DailyChallengeKind: String, Codable, CaseIterable, Sendable {
    case tetris, merge2048, snake, brickBreaker, bubbleBlaster, pumpDump, tokenSwap, invaders
    case blackjack, slots, moon, videoPoker
    /// Score in three different arcade games.
    case arcadeMix
    /// Deal yourself a natural at Blackjack: Blackjack's other challenge, picked instead of the
    /// hands-won one half the time, so Blackjack comes up no more often than any other game.
    case blackjackNatural

    /// The game this challenge is played in; `nil` for the arcade mix.
    public var game: MiniGame? {
        switch self {
        case .tetris: .tetris
        case .merge2048: .merge2048
        case .snake: .snake
        case .brickBreaker: .brickBreaker
        case .bubbleBlaster: .bubbleBlaster
        case .pumpDump: .pumpDump
        case .tokenSwap: .tokenSwap
        case .invaders: .invaders
        case .blackjack: .blackjack
        case .slots: .slots
        case .moon: .moon
        case .videoPoker: .videoPoker
        case .arcadeMix: nil
        case .blackjackNatural: .blackjack
        }
    }

    /// The day's theme, shown above the goal.
    public var dayName: String {
        switch self {
        case .tetris: localized("Block Day")
        case .merge2048: localized("Puzzle Day")
        case .snake: localized("Survival Day")
        case .brickBreaker: localized("Precision Day")
        case .bubbleBlaster: localized("Pop Day")
        case .pumpDump: localized("Reflex Day")
        case .tokenSwap: localized("Match Day")
        case .invaders: localized("Defense Day")
        case .blackjack, .slots, .moon, .videoPoker, .blackjackNatural: localized("Casino Day")
        case .arcadeMix: localized("Arcade Day")
        }
    }

    /// The goal, with the target filled in: "Mine 15 coins in one Hash Chain game".
    public func goal(target: Int) -> String {
        let amount = CoinFormat.grouped(target)
        return switch self {
        case .tetris: localized("Score \(amount) in one \(MiniGame.tetris.name) game")
        case .merge2048: localized("Merge your way to the \(Merge2048Game.miner(for: target).name) (\(target)) in \(MiniGame.merge2048.name)")
        case .snake: localized("Mine \(amount) coins in one \(MiniGame.snake.name) game")
        case .brickBreaker: localized("Smash \(amount) blocks in one \(MiniGame.brickBreaker.name) game")
        case .bubbleBlaster: localized("Pop \(amount) bubbles in one \(MiniGame.bubbleBlaster.name) game")
        case .pumpDump: localized("Score \(amount) in one Pump and Dump run")
        case .tokenSwap: localized("Score \(amount) in one round of Token Swap Classic")
        case .invaders: localized("Shoot \(amount) invaders in one Scam Invaders game")
        case .blackjack: localized("Win \(amount) \(MiniGame.blackjack.name) hands today")
        case .slots: localized("Win \(amount) spins at Crypto Slots today")
        case .moon: localized("Cash out at 2× or more \(amount) times in To the Moon today")
        case .videoPoker: localized("Make two pair or better \(amount) times in \(MiniGame.videoPoker.name) today")
        case .arcadeMix: localized("Score in \(amount) different arcade games today")
        case .blackjackNatural: target == 1 ? localized("Deal yourself a natural 21 today") : localized("Deal yourself \(amount) natural 21s today")
        }
    }

    /// Counts the best single game rather than a running total for the day.
    public var isBestOfOneGame: Bool {
        switch self {
        case .tetris, .merge2048, .snake, .brickBreaker, .bubbleBlaster, .pumpDump, .tokenSwap, .invaders: true
        case .blackjack, .slots, .moon, .videoPoker, .arcadeMix, .blackjackNatural: false
        }
    }

    /// The targets a day can ask for.
    var targets: [Int] {
        switch self {
        case .tetris: [2_000, 3_500, 5_000]
        case .merge2048: [256, 512]
        case .snake: [12, 18, 25]
        case .brickBreaker: [25, 35, 50]
        case .bubbleBlaster: [30, 45, 60]
        case .pumpDump: [2_000, 3_000, 4_500]
        case .tokenSwap: [2_000, 3_000, 4_000]
        case .invaders: [40, 60, 80]
        case .blackjack: [2, 3, 4]
        case .slots: [3, 5]
        case .moon: [2, 3]
        case .videoPoker: [2, 3]
        case .arcadeMix: [3]
        case .blackjackNatural: [1]
        }
    }
}

/// Today's challenge and how far it has come.
public struct DailyChallenge: Codable, Equatable, Sendable {
    /// The day it belongs to (a `StepDay` key).
    public let day: String
    public let kind: DailyChallengeKind
    public let target: Int
    /// The best single game so far today, or today's running total, depending on the kind.
    public internal(set) var progress = 0
    /// Arcade games scored in today, for the arcade mix.
    public internal(set) var gamesScored: Set<MiniGame> = []
    /// Reached the target; the reward has been paid.
    public internal(set) var isComplete = false

    public var goal: String { kind.goal(target: target) }

    public init(day: String, kind: DailyChallengeKind, target: Int) {
        self.day = day
        self.kind = kind
        self.target = target
    }

    private enum CodingKeys: String, CodingKey { case day, kind, target, progress, gamesScored, isComplete }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        day = try c.decode(String.self, forKey: .day)
        kind = try c.decode(DailyChallengeKind.self, forKey: .kind)
        target = max(1, try c.decode(Int.self, forKey: .target))
        progress = max(0, c.value(.progress, default: 0))
        gamesScored = c.enumSet(.gamesScored, as: MiniGame.self)
        isComplete = c.value(.isComplete, default: false)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(day, forKey: .day)
        try c.encode(kind, forKey: .kind)
        try c.encode(target, forKey: .target)
        try c.encode(progress, forKey: .progress)
        try c.encode(gamesScored.sortedRawValues, forKey: .gamesScored)
        try c.encode(isComplete, forKey: .isComplete)
    }
}

/// What completing a daily challenge paid.
public struct ChallengeReward: Equatable, Sendable {
    public let coins: Double
    /// Paid as well when this challenge completed the week's set; 0 otherwise.
    public let weeklyBonus: Double
}

/// Daily quests, the daily-reward streak and the daily challenge.
public struct DailyProgress: Codable, Equatable, Sendable {
    /// The day the game began (a `StepDay` key). Daily rewards, quests and the challenge start the
    /// day after, so they don't swamp the first minutes of play. `nil` for games begun before this.
    public internal(set) var firstDay: String?
    /// The day today's quests belong to (a `StepDay` key).
    public internal(set) var questDay: String?
    public internal(set) var quests: [Quest] = []
    /// Consecutive days the daily reward was claimed, as of `lastRewardDay`.
    public internal(set) var streak = 0
    public internal(set) var lastRewardDay: String?
    /// The latest daily challenge (today's, once it has been issued).
    public internal(set) var challenge: DailyChallenge?
    /// The week (the `StepDay` key of its Monday) that `challengesThisWeek` counts.
    public internal(set) var challengeWeek: String?
    public internal(set) var challengesThisWeek = 0
    /// Income when today's quests were issued: the day's coin rewards grow from here, up to
    /// `Tuning.dailyRewardDayCap` times (the daily reward, ready all day, up to
    /// `Tuning.dailyRewardClaimCap` times). `nil` before the first quests.
    public internal(set) var dayIncome: Double?
    /// How many days quests have been issued, today's included: the first two pay less
    /// (`Tuning.earlyDailyShares`).
    public internal(set) var daysIssued = 0
    /// The small quest going now, once the day's three are claimed, and how many were done today.
    public internal(set) var extraQuest: Quest?
    public internal(set) var extraQuestsDone = 0

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case firstDay, questDay, quests, streak, lastRewardDay, challenge, challengeWeek, challengesThisWeek, dayIncome
        case daysIssued, extraQuest, extraQuestsDone
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        firstDay = c.value(.firstDay, default: nil)
        quests = c.value(.quests, default: [])
        // Quests that can't be read are issued again rather than lost for the day.
        questDay = quests.isEmpty ? nil : c.value(.questDay, default: nil)
        streak = max(0, c.value(.streak, default: 0))
        lastRewardDay = c.value(.lastRewardDay, default: nil)
        // Older saves kept a Tetris-only challenge under other names; a new one is issued instead.
        challenge = c.value(.challenge, default: nil)
        challengeWeek = c.value(.challengeWeek, default: nil)
        challengesThisWeek = max(0, c.value(.challengesThisWeek, default: 0))
        let income: Double? = c.value(.dayIncome, default: nil)
        dayIncome = income.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
        // A save from before this was counted: past its first days if it has had any dailies.
        let hadDailies = questDay != nil || lastRewardDay != nil || challenge != nil
        daysIssued = max(0, c.value(.daysIssued, default: hadDailies ? Tuning.earlyDailyShares.count + 1 : 0))
        extraQuest = c.value(.extraQuest, default: nil)
        extraQuestsDone = max(0, c.value(.extraQuestsDone, default: 0))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(firstDay, forKey: .firstDay)
        try c.encodeIfPresent(questDay, forKey: .questDay)
        try c.encode(quests, forKey: .quests)
        try c.encode(streak, forKey: .streak)
        try c.encodeIfPresent(lastRewardDay, forKey: .lastRewardDay)
        try c.encodeIfPresent(challenge, forKey: .challenge)
        try c.encodeIfPresent(challengeWeek, forKey: .challengeWeek)
        try c.encode(challengesThisWeek, forKey: .challengesThisWeek)
        try c.encodeIfPresent(dayIncome, forKey: .dayIncome)
        try c.encode(daysIssued, forKey: .daysIssued)
        try c.encodeIfPresent(extraQuest, forKey: .extraQuest)
        if extraQuestsDone > 0 { try c.encode(extraQuestsDone, forKey: .extraQuestsDone) }
    }
}

/// Idle income at a moment, for the income chart.
public struct IncomeSample: Codable, Equatable, Sendable {
    public let date: Date
    public let income: Double

    public init(date: Date, income: Double) {
        self.date = date
        self.income = income
    }
}
