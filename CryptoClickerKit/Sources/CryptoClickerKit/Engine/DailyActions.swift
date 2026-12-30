import Foundation

/// Daily quests, the daily-reward streak and the daily challenge. Days are `StepDay` keys
/// (`yyyy-MM-dd` in the player's time zone), passed in so tests can choose them.
extension GameState {
    // MARK: Quests

    /// The lifetime statistic a quest counts up from.
    func questMetric(_ kind: QuestKind) -> Double {
        switch kind {
        case .tapCoin: Double(stats.taps)
        case .buyMiners: Double(stats.minersBought)
        case .earnCoins: stats.lifetimeCoins
        case .catchAirdrops: Double(stats.airdrops)
        case .walkSteps: Double(stats.lifetimeSteps)
        case .winBlackjack: Double(stats.blackjackWins)
        case .spinSlots: Double(stats.slotsSpins)
        case .clearLines: Double(stats.tetrisLines)
        case .eatSnakeCoins: Double(stats.snakeCoinsEaten)
        case .breakBricks: Double(stats.bricksBroken)
        case .popBubbles: Double(stats.bubblesPopped)
        case .sellTokens: Double(stats.tokensSold)
        case .score2048: Double(stats.merge2048Points)
        case .cashOutMoon: Double(stats.moonCashOuts)
        case .hitPumpCoins: Double(stats.pumpDumpCoinsHit)
        case .winPoker: Double(stats.pokerWins)
        case .matchTokens: Double(stats.tokenSwapTokens)
        case .winTokenSwapLevels: Double(stats.tokenSwapLevelWins)
        case .clearPumpRounds: Double(stats.pumpDumpRoundsCleared)
        case .reach2048Goals: Double(stats.merge2048Goals)
        case .shootInvaders: Double(stats.invadersDestroyed)
        }
    }

    /// How far a quest has come, from 0 up to its target.
    public func progress(of quest: Quest) -> Double {
        min(max(0, questMetric(quest.kind) - quest.baseline), quest.target)
    }

    public func isComplete(_ quest: Quest) -> Bool { progress(of: quest) >= quest.target }

    /// Finished quests waiting to be claimed.
    public var claimableQuestCount: Int {
        daily.quests.filter { !$0.isClaimed && isComplete($0) }.count
    }

    /// Quests the player can work on now: games must be unlocked and steps connected.
    func eligibleQuestKinds(canWalk: Bool) -> [QuestKind] {
        QuestKind.allCases.filter { kind in
            switch kind {
            case .tapCoin, .buyMiners, .earnCoins, .catchAirdrops: true
            case .walkSteps: canWalk && steps.isConnected
            case .winBlackjack: isUnlocked(.blackjack)
            case .spinSlots: isUnlocked(.slots)
            case .clearLines: isUnlocked(.tetris)
            case .eatSnakeCoins: isUnlocked(.snake)
            case .breakBricks: isUnlocked(.brickBreaker)
            case .popBubbles: isUnlocked(.bubbleBlaster)
            case .sellTokens: stats.totalTokensBought > 0
            case .score2048: isUnlocked(.merge2048)
            case .cashOutMoon: isUnlocked(.moon)
            case .hitPumpCoins: isUnlocked(.pumpDump)
            case .winPoker: isUnlocked(.videoPoker)
            case .matchTokens, .winTokenSwapLevels: isUnlocked(.tokenSwap)
            case .clearPumpRounds: isUnlocked(.pumpDump)
            case .reach2048Goals: isUnlocked(.merge2048)
            case .shootInvaders: isUnlocked(.invaders)
            }
        }
    }

    /// The day the game began: the daily reward, quests and challenge start the next day, so the
    /// first minutes are spent learning to mine rather than claiming hundreds of coins.
    public func isFirstDay(_ today: String) -> Bool { daily.firstDay == today }

    /// Today's quests or challenge haven't been issued yet.
    public func needsDailyRefresh(today: String) -> Bool {
        guard !isFirstDay(today) else { return false }
        return daily.questDay != today || (daily.challenge?.day != today && !eligibleChallengeKinds().isEmpty)
    }

    /// Issues `today`'s quests and challenge if they haven't been issued yet (from the second day
    /// on). Quests finished on an earlier day but never claimed are paid first, so nothing earned is
    /// lost overnight. Returns those payouts.
    @discardableResult
    public mutating func refreshDaily(today: String, canWalk: Bool, at now: Date) -> [RewardPayout] {
        guard !isFirstDay(today) else { return [] }
        refreshChallenge(today: today)
        guard daily.questDay != today else {
            // A save from before the day's rewards were capped starts counting from now.
            if daily.dayIncome == nil { daily.dayIncome = rewardIncome }
            return []
        }
        var paid: [RewardPayout] = []
        for index in daily.quests.indices where !daily.quests[index].isClaimed && isComplete(daily.quests[index]) {
            noteCompletion(at: index)
            daily.quests[index].isClaimed = true
            stats.questsCompleted += 1
            paid.append(pay(daily.quests[index].reward, as: .quest, income: rewardIncome(for: daily.quests[index]), at: now))
        }
        daily.dayIncome = rewardIncome
        daily.daysIssued = daily.daysIssued.addingCount(1)
        daily.quests = makeQuests(for: today, canWalk: canWalk)
        daily.questDay = today
        daily.extraQuest = nil
        daily.extraQuestsDone = 0
        return paid
    }

    // MARK: Extra quests

    /// Whether the day's three quests have all been claimed, so extra ones come.
    public var hasClaimedTodaysQuests: Bool { !daily.quests.isEmpty && daily.quests.allSatisfy(\.isClaimed) }

    /// Brings a small extra quest once the day's three are claimed, pays it by itself when it's
    /// done and brings the next, for as long as the player keeps playing. Returns what was done, for
    /// its banner. Cheap enough to run on every tick.
    @discardableResult
    public mutating func refreshExtraQuest(at now: Date) -> ExtraQuestPayout? {
        guard hasClaimedTodaysQuests, let day = daily.questDay else { return nil }
        guard let quest = daily.extraQuest else {
            daily.extraQuest = makeExtraQuest(for: day)
            return nil
        }
        guard isComplete(quest) else { return nil }
        let payout = pay(quest.reward, as: .extraQuest, income: rewardIncome(for: quest), at: now)
        daily.extraQuestsDone = daily.extraQuestsDone.addingCount(1)
        let next = makeExtraQuest(for: day)
        daily.extraQuest = next
        return ExtraQuestPayout(quest: quest, payout: payout, next: next)
    }

    /// The day's next extra quest: something for the Mine tab and something in an arcade game that's
    /// unlocked by turns, never the same twice in a row. Picked the same way however often it's made.
    func makeExtraQuest(for day: String) -> Quest {
        let number = daily.extraQuestsDone
        var rng = SeededGenerator(seed: StableHash.mix(StableHash.of("extra-\(number)-" + day), StableHash.of(created)))
        let games = eligibleQuestKinds(canWalk: false).filter { $0.game.map { !$0.isCasino } == true }
        var kinds: [QuestKind] = [.tapCoin, .buyMiners, .earnCoins] + (areAirdropsUnlocked ? [.catchAirdrops] : [])
        if number % 2 == 1 && !games.isEmpty { kinds = games }
        if kinds.count > 1, let last = daily.extraQuest?.kind { kinds.removeAll { $0 == last } }
        let kind = kinds.randomElement(using: &rng) ?? .tapCoin
        return Quest(kind: kind, target: extraQuestTarget(kind), baseline: questMetric(kind),
                     reward: .coins(seconds: Tuning.extraQuestSeconds * earlyDailyShare))
    }

    /// What an extra quest asks for: a minute or three of play, less than any of the day's quests.
    func extraQuestTarget(_ kind: QuestKind) -> Double {
        switch kind {
        case .tapCoin: 150
        case .buyMiners, .spinSlots: 5
        case .winBlackjack, .winPoker, .cashOutMoon, .sellTokens: 2
        case .earnCoins: Self.roundTarget(600 * rewardIncome)
        case .catchAirdrops, .winTokenSwapLevels, .reach2048Goals: 1
        case .walkSteps: 500
        case .clearLines: 5
        case .eatSnakeCoins: 8
        case .breakBricks: 15
        case .popBubbles: 20
        case .score2048: 1_500
        case .hitPumpCoins, .shootInvaders: 25
        case .matchTokens: 60
        case .clearPumpRounds: 2
        }
    }

    // MARK: Reward caps

    /// The share of the usual reward today's quests and challenge pay: less on the first two days
    /// of dailies (`Tuning.earlyDailyShares`), then in full.
    public var earlyDailyShare: Double {
        let day = daily.daysIssued - 1
        return Tuning.earlyDailyShares.indices.contains(day) ? Tuning.earlyDailyShares[day] : 1
    }

    /// Income when today's quests were issued, which the day's coin rewards grow from.
    var dayStartIncome: Double { daily.dayIncome ?? rewardIncome }

    /// The income a quest's coins are sized by. Until it's finished: today's, but no more than
    /// `Tuning.dailyRewardDayCap` times what it was when the quest was issued. Once it's finished:
    /// what it was worth then, growing with income since, but no more than
    /// `Tuning.dailyRewardClaimCap` times (and shrinking with it after a prestige).
    public func rewardIncome(for quest: Quest) -> Double {
        let dayCap = dayStartIncome * Tuning.dailyRewardDayCap
        guard let completed = quest.completedIncome, completed > 0 else { return min(rewardIncome, dayCap) }
        return min(completed, dayCap) * min(rewardIncome / completed, Tuning.dailyRewardClaimCap)
    }

    /// The income the daily reward is sized by: ready from the start of the day, it grows no more
    /// than `Tuning.dailyRewardClaimCap` times from then.
    public var streakRewardIncome: Double {
        min(rewardIncome, dayStartIncome * Tuning.dailyRewardClaimCap)
    }

    /// The income the daily challenge and the week's bonus are sized by: today's, but no more than
    /// `Tuning.dailyRewardDayCap` times what it was when the day began.
    public var challengeRewardIncome: Double {
        min(rewardIncome, dayStartIncome * Tuning.dailyRewardDayCap)
    }

    /// Notes when quests are finished, so what they pay stops growing much while they wait to be
    /// claimed. Cheap enough to run on every tick.
    mutating func noteQuestCompletions() {
        for index in daily.quests.indices where daily.quests[index].completedIncome == nil
            && !daily.quests[index].isClaimed && isComplete(daily.quests[index]) {
            noteCompletion(at: index)
        }
    }

    private mutating func noteCompletion(at index: Int) {
        guard daily.quests[index].completedIncome == nil else { return }
        daily.quests[index].completedIncome = rewardIncome
    }

    /// After a prestige the new run earns far less: unfinished quests whose target was sized by
    /// income (earn so many coins) get a target sized for the new run, keeping how far along they
    /// were, and token rewards not yet claimed are made the size the new run's income would make
    /// them, so tokens from the old run's income can't be sold into the new one. An extra quest is
    /// made again. `previousIncome` and `previousTokenScale` are from before the prestige.
    mutating func rescaleQuestsForNewRun(previousIncome: Double, previousTokenScale: Double) {
        daily.extraQuest = nil
        let ratio = previousIncome > 0 ? min(rewardIncome / previousIncome, 1) : 1
        for index in daily.quests.indices where !daily.quests[index].isClaimed {
            let quest = daily.quests[index]
            if quest.kind == .earnCoins && !isComplete(quest) {
                let target = Self.roundTarget(quest.target * ratio)
                let done = min(max(progress(of: quest) / quest.target, 0), 1) * target
                daily.quests[index] = quest.restarted(target: target, baseline: questMetric(.earnCoins) - done)
            }
            if case .tokens(let token, let count) = quest.reward {
                let worth = Double(count) * token.price * previousTokenScale * ratio
                daily.quests[index].reward = tokenReward(worth: worth) ?? .coins(seconds: 1_800)
            }
        }
    }

    /// The day's quests: different kinds, picked the same way however often they are made.
    func makeQuests(for day: String, canWalk: Bool) -> [Quest] {
        var rng = SeededGenerator(seed: StableHash.mix(StableHash.of("quests-" + day), StableHash.of(created)))
        let kinds = eligibleQuestKinds(canWalk: canWalk).shuffled(using: &rng).prefix(Tuning.questsPerDay)
        var quests: [Quest] = []
        for (slot, kind) in kinds.enumerated() {
            let target = questTarget(kind, using: &rng)
            let reward = questReward(slot: slot, using: &rng)
            quests.append(Quest(kind: kind, target: target, baseline: questMetric(kind), reward: reward))
        }
        return quests
    }

    func questTarget<R: RandomNumberGenerator>(_ kind: QuestKind, using rng: inout R) -> Double {
        let choices: [Double] = switch kind {
        case .tapCoin: [200, 300, 500]
        case .buyMiners: [10, 15, 25]
        case .earnCoins: [1_800, 3_600].map { Self.roundTarget($0 * rewardIncome) }
        case .catchAirdrops: [2, 3, 4]
        case .walkSteps: [2_000, 4_000, 6_000]
        case .winBlackjack: [2, 3, 5]
        case .spinSlots: [10, 20, 30]
        case .clearLines: [5, 10, 20]
        case .eatSnakeCoins: [10, 15, 25]
        case .breakBricks: [20, 40, 60]
        case .popBubbles: [20, 40, 60]
        case .sellTokens: [3, 5, 10]
        case .score2048: [2_000, 5_000, 10_000]
        case .cashOutMoon: [3, 5, 10]
        case .hitPumpCoins: [30, 60, 100]
        case .winPoker: [3, 5, 8]
        case .matchTokens: [100, 200, 300]
        case .winTokenSwapLevels: [1, 2, 3]
        case .clearPumpRounds: [3, 5, 8]
        case .reach2048Goals: [2, 3, 4]
        case .shootInvaders: [30, 60, 100]
        }
        return choices.randomElement(using: &rng) ?? choices[0]
    }

    /// Rounds a coin target up to two significant figures, and to at least 1,000.
    static func roundTarget(_ value: Double) -> Double {
        guard value.isFinite, value > 1_000 else { return 1_000 }
        let unit = pow(10, (log10(value)).rounded(.down) - 1)
        return (value / unit).rounded(.up) * unit
    }

    /// The first quest pays 10 minutes of income, the second 20, and the third 30 minutes'
    /// worth of coins or tokens, or a Bull Run; on the first two days of dailies, their share of
    /// that (`earlyDailyShare`), with coins in place of a Bull Run.
    func questReward<R: RandomNumberGenerator>(slot: Int, using rng: inout R) -> QuestReward {
        let share = earlyDailyShare
        switch slot {
        case 0: return .coins(seconds: 600 * share)
        case 1: return .coins(seconds: 1_200 * share)
        default:
            let roll = Double.random(in: 0..<1, using: &rng)
            if roll < 0.25 && share >= 1 { return .bullRun }
            if roll < 0.6, let tokens = tokenReward(worth: 1_800 * share * rewardIncome) { return tokens }
            return .coins(seconds: 1_800 * share)
        }
    }

    /// Tokens worth about `value` coins at their usual price: the priciest kind that still makes
    /// five. Nil (for coins instead) when that's too little for five of the cheapest, or so much
    /// that even `Tuning.tokenRewardLimit` of the dearest fall short.
    func tokenReward(worth value: Double) -> QuestReward? {
        guard let token = TokenID.allCases.last(where: { tokenPrice($0) * 5 <= value }) else { return nil }
        let count = (value / tokenPrice(token) + 1e-9).rounded(.down)
        guard count <= Double(Tuning.tokenRewardLimit) else { return nil }
        return .tokens(token, max(5, Int(count)))
    }

    /// Pays a finished quest once.
    @discardableResult
    public mutating func claimQuest(_ id: Quest.ID, at now: Date) -> RewardPayout? {
        guard let index = daily.quests.firstIndex(where: { $0.id == id }),
              !daily.quests[index].isClaimed, isComplete(daily.quests[index]) else { return nil }
        noteCompletion(at: index)
        daily.quests[index].isClaimed = true
        stats.questsCompleted += 1
        return pay(daily.quests[index].reward, as: .quest, income: rewardIncome(for: daily.quests[index]), at: now)
    }

    // MARK: Daily reward

    /// A reward can be claimed once a day, from the game's second day on.
    public func isDailyRewardReady(today: String) -> Bool { daily.lastRewardDay != today && !isFirstDay(today) }

    /// The streak as of `today`: it is broken once a whole day passes without a claim.
    public func currentStreak(today: String, yesterday: String) -> Int {
        daily.lastRewardDay == today || daily.lastRewardDay == yesterday ? daily.streak : 0
    }

    /// The streak that claiming today's reward makes.
    public func streakIfClaimed(today: String, yesterday: String) -> Int {
        if daily.lastRewardDay == today { return daily.streak }
        return daily.lastRewardDay == yesterday ? daily.streak + 1 : 1
    }

    /// Position of streak day `streak` in the repeating week, from 1 to 7.
    public static func streakCycleDay(_ streak: Int) -> Int {
        (max(1, streak) - 1) % Tuning.streakCycle + 1
    }

    /// The reward for a day of the streak. The week builds up to an hour of income on day 7,
    /// then starts again. The very first day 1 and day 2 pay less (see `firstClaimShare`).
    public func streakReward(day streak: Int) -> QuestReward {
        switch Self.streakCycleDay(streak) {
        case 1: .coins(seconds: 300 * firstClaimShare(day: streak))
        case 2: .coins(seconds: 600 * firstClaimShare(day: streak))
        case 3: tokenReward(worth: 900 * streakRewardIncome) ?? .coins(seconds: 900)
        case 4: .coins(seconds: 1_200)
        case 5: .bullRun
        case 6: .coins(seconds: 1_800)
        default: .coins(seconds: 3_600)
        }
    }

    /// The share of a streak day's reward paid the first time it's claimed: 60% for the first day
    /// 1 and 80% for the first day 2 (`Tuning.earlyDailyShares`), so the start of the game doesn't
    /// race. Once a streak has reached that day, it pays in full, also after a broken streak
    /// starts again.
    public func firstClaimShare(day streak: Int) -> Double {
        guard streak >= 1, streak <= Tuning.earlyDailyShares.count, stats.longestStreak < streak else { return 1 }
        return Tuning.earlyDailyShares[streak - 1]
    }

    /// Pays today's daily reward and extends the streak (or starts a new one).
    @discardableResult
    public mutating func claimDailyReward(today: String, yesterday: String, at now: Date) -> RewardPayout? {
        guard isDailyRewardReady(today: today) else { return nil }
        let streak = streakIfClaimed(today: today, yesterday: yesterday)
        let reward = streakReward(day: streak) // Before the longest streak grows: the first claims pay less.
        daily.streak = streak
        daily.lastRewardDay = today
        stats.longestStreak = max(stats.longestStreak, streak)
        return pay(reward, as: .dailyReward, income: streakRewardIncome, at: now)
    }

    // MARK: Paying rewards

    /// Pays a quest or streak reward. Coins are worth `seconds` of `income` (today's, capped); Lucky
    /// Streak doubles coins and tokens, and makes a Bull Run last twice as long.
    mutating func pay(_ reward: QuestReward, as kind: RewardKind, income: Double, at now: Date) -> RewardPayout {
        let multiplier = dailyRewardMultiplier
        switch reward {
        case .coins(let seconds):
            let amount = Self.wholeCoins(seconds * income * multiplier, minimum: 1)
            credit(amount, source: .reward(kind))
            return .coins(amount)
        case .tokens(let token, let count):
            let amount = Int(Double(count) * multiplier)
            giveTokens(token, amount: amount)
            stats.noteReward(kind)
            return .tokens(token, amount)
        case .bullRun:
            let duration = bullRunDuration * multiplier
            startBullRun(duration: duration, at: now)
            stats.noteReward(kind)
            return .bullRun(multiplier: bullRunMultiplier, duration: duration)
        }
    }

    /// Coins worth `seconds` of the challenge's income, paid as a daily reward (Lucky Streak
    /// doubles them).
    mutating func payDailyCoins(seconds: Double, as kind: RewardKind) -> Double {
        let amount = Self.wholeCoins(seconds * challengeRewardIncome * dailyRewardMultiplier, minimum: 1)
        credit(amount, source: .reward(kind))
        return amount
    }

    // MARK: Daily challenge

    /// The seed for Tetris pieces on `day`: the same pieces all day, for everyone.
    public static func dailyChallengeSeed(day: String) -> UInt64 {
        StableHash.of("tetris-challenge-" + day)
    }

    /// Today's challenge, once it has been issued.
    public func dailyChallenge(today: String) -> DailyChallenge? {
        daily.challenge?.day == today ? daily.challenge : nil
    }

    /// Challenges the player can take on: the game must be unlocked, and the arcade mix needs three
    /// arcade games.
    func eligibleChallengeKinds() -> [DailyChallengeKind] {
        DailyChallengeKind.allCases.filter { kind in
            if kind == .blackjackNatural { return false } // Picked in place of `.blackjack` (see below).
            if let game = kind.game { return isUnlocked(game) }
            return unlockedGames.filter { !$0.isCasino }.count >= 3
        }
    }

    /// Issues today's challenge if there isn't one yet, avoiding the last one's kind when there's a
    /// choice. Picked the same way however often it is asked, so it can't be re-rolled.
    mutating func refreshChallenge(today: String) {
        guard daily.challenge?.day != today else { return }
        var kinds = eligibleChallengeKinds()
        guard !kinds.isEmpty else { return }
        if kinds.count > 1, let last = daily.challenge?.kind {
            let lastGame: DailyChallengeKind = last == .blackjackNatural ? .blackjack : last
            kinds.removeAll { $0 == lastGame }
        }
        var rng = SeededGenerator(seed: StableHash.mix(StableHash.of("challenge-" + today), StableHash.of(created)))
        var kind = kinds.randomElement(using: &rng) ?? kinds[0]
        var target = kind.targets.randomElement(using: &rng) ?? kind.targets[0]
        // Blackjack's day asks for hands won or, half the time, a natural.
        if kind == .blackjack && Bool.random(using: &rng) {
            kind = .blackjackNatural
            target = DailyChallengeKind.blackjackNatural.targets[0]
        }
        daily.challenge = DailyChallenge(day: today, kind: kind, target: target)
    }

    /// Counts a finished game toward the challenge: `value` is what the game measures (a score,
    /// coins eaten, hands won) and `scored` whether it scored at all, for the arcade mix. Completing
    /// the challenge pays its reward, and the week's bonus with the fifth one.
    @discardableResult
    mutating func recordChallenge(_ game: MiniGame, value: Int, scored: Bool) -> ChallengeReward? {
        guard var challenge = daily.challenge, !challenge.isComplete else { return nil }
        if challenge.kind == .arcadeMix {
            guard scored, !game.isCasino else { return nil }
            challenge.gamesScored.insert(game)
            challenge.progress = challenge.gamesScored.count
        } else {
            guard challenge.kind.game == game else { return nil }
            challenge.progress = challenge.kind.isBestOfOneGame
                ? max(challenge.progress, value)
                : challenge.progress + max(0, value)
        }
        var reward: ChallengeReward?
        if challenge.progress >= challenge.target {
            challenge.isComplete = true
            reward = payChallenge(day: challenge.day)
        }
        daily.challenge = challenge
        return reward
    }

    /// Pays a completed challenge, plus the weekly bonus when it's the week's
    /// `Tuning.weeklyChallengeGoal`th.
    private mutating func payChallenge(day: String) -> ChallengeReward {
        stats.challengesCompleted += 1
        let coins = payDailyCoins(seconds: Tuning.challengeRewardSeconds * earlyDailyShare, as: .challenge)
        let week = StepDay.weekKey(of: day)
        if daily.challengeWeek != week {
            daily.challengeWeek = week
            daily.challengesThisWeek = 0
        }
        daily.challengesThisWeek += 1
        let bonus = daily.challengesThisWeek == Tuning.weeklyChallengeGoal
            ? payDailyCoins(seconds: Tuning.weeklyChallengeBonusSeconds, as: .weeklyGoal) : 0
        return ChallengeReward(coins: coins, weeklyBonus: bonus)
    }

    /// Coins completing a challenge pays now (it grows with income, up to the day's cap; Lucky
    /// Streak doubles it; less on the first two days of dailies).
    public var challengeReward: Double {
        Self.wholeCoins(Tuning.challengeRewardSeconds * earlyDailyShare * challengeRewardIncome * dailyRewardMultiplier, minimum: 1)
    }

    /// Coins the week's bonus pays now.
    public var weeklyChallengeBonus: Double {
        Self.wholeCoins(Tuning.weeklyChallengeBonusSeconds * challengeRewardIncome * dailyRewardMultiplier, minimum: 1)
    }

    /// What a quest or daily reward pays if claimed now, for the screen: coins as the caps allow,
    /// tokens doubled by Lucky Streak, or a Bull Run.
    public func payout(of reward: QuestReward, income: Double) -> RewardPayout {
        let multiplier = dailyRewardMultiplier
        return switch reward {
        case .coins(let seconds): .coins(Self.wholeCoins(seconds * income * multiplier, minimum: 1))
        case .tokens(let token, let count): .tokens(token, Int(Double(count) * multiplier))
        case .bullRun: .bullRun(multiplier: bullRunMultiplier, duration: bullRunDuration * multiplier)
        }
    }

    /// Challenges completed in the week containing `today`.
    public func challengesCompleted(inWeekOf today: String) -> Int {
        daily.challengeWeek == StepDay.weekKey(of: today) ? daily.challengesThisWeek : 0
    }
}
