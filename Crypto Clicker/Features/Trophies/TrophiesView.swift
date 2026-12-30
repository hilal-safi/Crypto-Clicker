import SwiftUI
import CryptoClickerKit

/// What to work toward next, daily rewards and quests, and the achievements that add production.
struct TrophiesView: View {
    /// The page another tab asked for last: Goals or Daily (the Mine tab's tips) or Achievements (a goal).
    var request = TabRequest(Page.daily)
    /// Opens today's challenge in the Arcade.
    let openChallenge: () -> Void
    /// Opens where a goal is worked toward.
    let openGoal: (Goal.Kind) -> Void
    @Environment(GameStore.self) private var store
    @State private var page = Page.daily
    @State private var handledRequest = 0

    enum Page: String, CaseIterable, Identifiable {
        case goals = "Goals"
        case daily = "Daily"
        case achievements = "Achievements"

        var id: Self { self }

        /// The page's name, from the String Catalog.
        var title: LocalizedStringResource {
            switch self {
            case .goals: "Goals"
            case .daily: "Daily"
            case .achievements: "Achievements"
            }
        }
    }

    var body: some View {
        let game = store.game
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Picker("Page", selection: $page) {
                        ForEach(Page.allCases) { page in
                            Group {
                                if page == .daily && store.dailyBadgeCount > 0 {
                                    Text("\(Text(page.title)) (\(store.dailyBadgeCount))")
                                } else if page == .goals && !game.claimableStarterMilestones.isEmpty {
                                    Text("\(Text(page.title)) (\(game.claimableStarterMilestones.count))")
                                } else {
                                    Text(page.title)
                                }
                            }
                            .tag(page)
                        }
                    }
                    .pickerStyle(.segmented)
                    switch page {
                    case .goals:
                        GoalsPage(goals: game.nextGoals, open: openGoal)
                    case .daily:
                        DailyPage(openChallenge: openChallenge)
                    case .achievements:
                        TrophySummary(earned: game.earnedAchievementTiers, total: AchievementCatalog.tierCount,
                                      bonus: game.achievementBonus - 1)
                        // In collections, each with its share of the stars. Not lazy: the page's
                        // height stays put as it scrolls (see `CardGrid`).
                        ForEach(AchievementCatalog.collections) { collection in
                            CollectionHeader(collection: collection, earned: game.tiersEarned(in: collection))
                            CardGrid(minimum: 160, spacing: 12) {
                                ForEach(collection.achievements) { achievement in
                                    AchievementCard(achievement: achievement,
                                                    tiers: game.tiersEarned(achievement),
                                                    value: game.value(of: achievement.metric),
                                                    next: game.nextThreshold(achievement))
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .frame(maxWidth: 900)
                // Exactly the screen's width, so no card can make the page scroll sideways.
                .containerRelativeFrame(.horizontal)
            }
            .background { PageBackground(page: .trophies) }
            .navigationTitle("Trophies")
            .balanceToolbar()
        }
        .onAppear(perform: showPageIfAsked)
        .onChange(of: request) { _, _ in showPageIfAsked() }
    }

    private func showPageIfAsked() {
        guard handledRequest != request.number else { return }
        handledRequest = request.number
        page = request.place
    }
}

/// A collection's name over its achievements, with the stars it has of all it holds.
private struct CollectionHeader: View {
    let collection: AchievementCollection
    let earned: Int

    var body: some View {
        let total = collection.tierCount
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Label(collection.name, systemImage: collection.symbol)
                    .font(.title3.bold())
                Spacer(minLength: 8)
                Text("\(earned) of \(total) stars")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(earned >= total ? Theme.gain : .subtext)
            }
            ProgressView(value: Double(earned), total: Double(max(1, total)))
                .tint(earned >= total ? Theme.gain : Theme.gold)
        }
        .padding(.horizontal, 4)
        .padding(.top, 8)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Goals

/// The opening's starter milestones (until all are claimed), then the next few things worth
/// working toward, each with how far along it is.
private struct GoalsPage: View {
    let goals: [Goal]
    /// Opens where a goal is worked toward.
    let open: (Goal.Kind) -> Void
    @Environment(GameStore.self) private var store

    var body: some View {
        let game = store.game
        VStack(alignment: .leading, spacing: 12) {
            if game.hasUnclaimedStarterMilestones {
                Text("Starter milestones")
                    .font(.title3.bold())
                    .padding(.horizontal, 4)
                ForEach(StarterMilestone.allCases) { milestone in
                    StarterMilestoneCard(milestone: milestone, progress: game.progress(of: milestone),
                                         reward: game.isClaimed(milestone) ? game.paidReward(of: milestone) : game.payout(of: milestone),
                                         largest: game.largestPayout(of: milestone), isReached: game.isReached(milestone),
                                         isClaimed: game.isClaimed(milestone))
                }
            }
            Text("Your next goals")
                .font(.title3.bold())
                .padding(.horizontal, 4)
            ForEach(goals) { goal in
                Button {
                    open(goal.kind)
                } label: {
                    GoalCard(goal: goal)
                }
                .buttonStyle(.plain)
                .accessibilityHint(goal.kind.destination)
            }
        }
    }
}

/// One starter milestone: what to do, what it pays, and a Claim button once it's done.
private struct StarterMilestoneCard: View {
    let milestone: StarterMilestone
    let progress: Double
    /// What claiming it pays now, or what it paid (`nil` when claimed before that was recorded).
    let reward: StarterPayout?
    /// The most coins it can pay: the reward grows with the income until it's claimed.
    let largest: Double?
    let isReached: Bool
    let isClaimed: Bool
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var claims = 0

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: isClaimed ? "checkmark" : milestone.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background((isClaimed ? Color.green : Theme.accent).gradient, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(milestone.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                if let reward {
                    Label(text(for: reward), systemImage: symbol(for: reward))
                        .font(.subheadline)
                        .foregroundStyle(.subtext)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !isReached {
                    ProgressView(value: progress)
                        .tint(Theme.accent)
                }
            }
            Spacer(minLength: 8)
            if isClaimed {
                Text("Claimed")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
            } else if isReached {
                Button("Claim") {
                    store.claimStarterMilestone(milestone)
                    claims += 1
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .font(.subheadline.weight(.bold))
            }
        }
        .rowCard()
        .opacity(isClaimed ? 0.7 : 1)
        .sensoryFeedback(.success, trigger: claims) { _, _ in haptics }
    }

    /// "90 coins, up to 900" while it can still grow, else just the reward.
    private func text(for reward: StarterPayout) -> String {
        guard !isClaimed, case .coins(let amount) = reward, let largest, amount < largest else { return reward.text }
        return String(localized: "\(reward.text), up to \(CoinFormat.short(largest))")
    }

    private func symbol(for reward: StarterPayout) -> String {
        switch reward {
        case .coins: "bitcoinsign.circle.fill"
        case .bullRun: "flame.fill"
        }
    }
}

/// A goal: what to do, what it brings, the coins it pays, and how close it is. On the Goals page
/// and in the Mine tab's goals pop-up.
struct GoalCard: View {
    let goal: Goal

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: goal.kind.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(goal.kind.color.gradient, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text(goal.title)
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Text(goal.progress >= 1 ? "Ready" : CoinFormat.percent((goal.progress * 100).rounded(.down) / 100))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(goal.progress >= 1 ? Theme.gain : goal.kind.color)
                }
                Text(goal.detail)
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
                if let reward = goal.reward {
                    Label("+\(CoinFormat.short(reward)) coins", systemImage: "bitcoinsign.circle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.subtext)
                }
                ProgressView(value: goal.progress)
                    .tint(goal.kind.color)
            }
            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.subtext)
                .accessibilityHidden(true)
        }
        .rowCard()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension Goal.Kind {
    /// Where tapping the goal goes, for VoiceOver.
    var destination: String {
        switch self {
        case .miner, .milestone, .upgrade, .offline, .prestige: String(localized: "Opens the Shop")
        case .game, .arcadeRank, .tokenSwap: String(localized: "Opens the Arcade")
        case .achievement: String(localized: "Opens the achievements")
        }
    }

    var symbol: String {
        switch self {
        case .miner: "cpu.fill"
        case .milestone: "arrow.up.right.circle.fill"
        case .upgrade: "sparkles"
        case .offline: "moon.zzz.fill"
        case .game: "gamecontroller.fill"
        case .achievement: "trophy.fill"
        case .arcadeRank: "star.circle.fill"
        case .tokenSwap: "square.grid.3x3.fill"
        case .prestige: "rosette"
        }
    }

    var color: Color {
        switch self {
        case .miner: .blue
        case .milestone: .orange
        case .upgrade: .purple
        case .offline: Color(red: 0.36, green: 0.34, blue: 0.84)
        case .game: Theme.arcadeButton
        case .achievement: Color(red: 0.85, green: 0.6, blue: 0.0)
        case .arcadeRank: .pink
        case .tokenSwap: MiniGame.tokenSwap.color
        case .prestige: .indigo
        }
    }
}

// MARK: - Daily

/// The daily reward and its streak, the day's quests and the daily challenge.
private struct DailyPage: View {
    let openChallenge: () -> Void
    @Environment(GameStore.self) private var store

    var body: some View {
        let game = store.game
        let today = store.today
        let yesterday = store.yesterday
        let midnight = StepDay.calendar().startOfDay(for: .now).addingTimeInterval(86_400)
        let isFirstDay = game.isFirstDay(today)
        DailyRewardCard(streak: game.currentStreak(today: today, yesterday: yesterday),
                        nextStreak: game.streakIfClaimed(today: today, yesterday: yesterday),
                        isReady: game.isDailyRewardReady(today: today), isFirstDay: isFirstDay, resetsAt: midnight)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Label("Today's Quests", systemImage: "scroll.fill")
                    .font(.headline)
                Spacer()
                Text("New in \(Text(midnight, style: .relative))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            if game.daily.quests.isEmpty {
                Text(isFirstDay ? "Your first quests and daily challenge arrive tomorrow." : "New quests are on their way.")
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
            }
            ForEach(game.daily.quests) { quest in
                QuestRow(quest: quest, progress: game.progress(of: quest),
                         reward: quest.reward.text(in: game, income: game.rewardIncome(for: quest)))
                if quest.id != game.daily.quests.last?.id { Divider() }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rowCard()
        // Small ones after the day's three, for as long as the player keeps playing.
        if let extra = game.daily.extraQuest {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Label("Extra Quest", systemImage: "scroll")
                        .font(.headline)
                    Spacer()
                    if game.daily.extraQuestsDone > 0 {
                        Text("\(game.daily.extraQuestsDone) done today")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                }
                QuestRow(quest: extra, progress: game.progress(of: extra),
                         reward: extra.reward.text(in: game, income: game.rewardIncome(for: extra)), claimsItself: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rowCard()
        }
        if let challenge = game.dailyChallenge(today: today) {
            let canPlay = !challenge.isComplete && challenge.kind.game.map(game.isUnlocked) == true
            ChallengeCard(challenge: challenge, weekCount: game.challengesCompleted(inWeekOf: today),
                          reward: game.challengeReward, weeklyBonus: game.weeklyChallengeBonus,
                          play: canPlay ? openChallenge : nil)
        }
        Text(game.hasPerk(.luckyStreak)
             ? "Lucky Streak doubles every daily reward."
             : "Finished quests are paid at midnight if you don't claim them.")
            .font(.subheadline)
            .foregroundStyle(.subtext)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
    }
}

extension QuestReward {
    /// What the reward pays if claimed now: coins worth its seconds of `income` (the quest's or the
    /// daily reward's, capped for the day), and Lucky Streak doubles it.
    func text(in game: GameState, income: Double) -> String {
        switch game.payout(of: self, income: income) {
        case .coins(let amount): "\(CoinFormat.short(amount)) coins"
        case .tokens(let token, let count): "\(CoinFormat.grouped(count)) \(token.ticker)"
        case .bullRun(let multiplier, let duration): "Bull Run \(CoinFormat.multiplier(multiplier)) for \(CoinFormat.duration(duration))"
        }
    }

    var symbol: String {
        switch self {
        case .coins: "bitcoinsign.circle.fill"
        case .tokens: "circle.hexagongrid.fill"
        case .bullRun: "flame.fill"
        }
    }
}

/// The login streak: a week of rewards building to day 7, and today's to claim.
private struct DailyRewardCard: View {
    let streak: Int
    /// The streak that claiming today makes (or made).
    let nextStreak: Int
    let isReady: Bool
    /// The game's first day: rewards start tomorrow.
    var isFirstDay = false
    let resetsAt: Date
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var claims = 0

    var body: some View {
        let game = store.game
        let cycleDay = GameState.streakCycleDay(nextStreak)
        let reward = game.streakReward(day: nextStreak)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Label("Daily Reward", systemImage: "gift.fill")
                    .font(.title3.bold())
                Spacer()
                if streak > 0 {
                    Text("🔥 \(streak)-day streak")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.subtext)
                }
            }
            HStack(spacing: 6) {
                ForEach(1...Tuning.streakCycle, id: \.self) { day in
                    StreakDayChip(day: day, reward: game.streakReward(day: day),
                                  isClaimed: !isFirstDay && (day < cycleDay || (day == cycleDay && !isReady)),
                                  isToday: day == cycleDay)
                }
            }
            if isReady {
                Button {
                    store.claimDailyReward()
                    claims += 1
                } label: {
                    VStack(spacing: 2) {
                        Text("Claim Day \(nextStreak)")
                            .font(.headline)
                        Text(reward.text(in: game, income: game.streakRewardIncome))
                            .font(.subheadline.monospacedDigit())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 2)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
            } else {
                Label("\(isFirstDay ? "First" : "Next") reward in \(Text(resetsAt, style: .relative))", systemImage: "clock.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.subtext)
            }
            if !isReady || streak == 0 {
                Text(isFirstDay
                     ? "Daily rewards start tomorrow. Day 7 of a streak pays an hour of income."
                     : "Claim every day to keep your streak. Day 7 pays an hour of income.")
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .glassCard(tint: Theme.trophies)
        .sensoryFeedback(.success, trigger: claims) { _, _ in haptics }
    }
}

private struct StreakDayChip: View {
    let day: Int
    let reward: QuestReward
    let isClaimed: Bool
    let isToday: Bool

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: isClaimed ? "checkmark.circle.fill" : (day == Tuning.streakCycle ? "star.circle.fill" : reward.symbol))
                .font(.title3)
                .foregroundStyle(isClaimed ? Color.green : (isToday ? Theme.accent : Theme.subtext))
            Text("Day \(day)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(isToday ? Theme.accent : Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isToday ? Theme.accent.opacity(0.16) : Color.secondary.opacity(0.08))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Day \(day)\(isClaimed ? ", claimed" : "")\(isToday ? ", today" : "")")
    }
}

private struct QuestRow: View {
    let quest: Quest
    let progress: Double
    let reward: String
    /// Pays by itself when it's done, so there's nothing to press.
    var claimsItself = false
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var claims = 0

    private var progressText: some View {
        Text("\(CoinFormat.short(progress)) / \(CoinFormat.short(quest.target))")
            .monospacedDigit()
            .lineLimit(1)
    }

    private var rewardLabel: some View {
        Label(reward, systemImage: quest.reward.symbol)
            .foregroundStyle(Theme.accent)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }

    var body: some View {
        let isComplete = progress >= quest.target
        HStack(spacing: 12) {
            Image(systemName: quest.kind.symbol)
                .font(.headline)
                .foregroundStyle(isComplete ? .white : Theme.accent)
                .frame(width: 38, height: 38)
                .background(isComplete ? Theme.accent : Theme.accent.opacity(0.14), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(quest.title)
                    .font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                ProgressView(value: min(progress, quest.target), total: max(quest.target, 1))
                    .tint(Theme.accent)
                // Progress and reward side by side, or the reward under the progress when it's long.
                ViewThatFits(in: .horizontal) {
                    HStack {
                        progressText
                        Spacer(minLength: 8)
                        rewardLabel
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        progressText
                        rewardLabel
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.subtext)
            }
            if quest.isClaimed {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                    .accessibilityLabel("Claimed")
            } else if isComplete && !claimsItself {
                Button("Claim") {
                    store.claimQuest(quest)
                    claims += 1
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .font(.subheadline.weight(.bold))
            }
        }
        .opacity(quest.isClaimed ? 0.7 : 1)
        .sensoryFeedback(.success, trigger: claims) { _, _ in haptics }
    }
}

// MARK: - Achievements

private struct TrophySummary: View {
    let earned: Int
    let total: Int
    let bonus: Double

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 40))
                .foregroundStyle(Theme.trophies)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(earned) of \(total) stars")
                    .font(.title3.bold())
                Text("+\(CoinFormat.percent(bonus)) production from achievements")
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                ProgressView(value: Double(earned), total: Double(max(1, total)))
                    .tint(Theme.trophies)
                // The next look stars unlock for the Mine tab.
                if let next = MineLooks.nextStarUnlock(after: earned) {
                    Text("\(next.starsNeeded - earned) more for the \(next.title)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
        }
        .glassCard(tint: Theme.trophies)
        .accessibilityElement(children: .combine)
    }
}

/// One achievement: its stars, and progress toward the next tier. Unearned cards keep the plain
/// look; earned ones take on the metal of their highest tier, bronze, silver or gold, with a shine
/// sweeping across them. Mythic cards are iridescent.
private struct AchievementCard: View {
    let achievement: Achievement
    let tiers: Int
    let value: Double
    let next: Double?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if let emoji = achievement.emoji {
                    Text(emoji)
                        .font(.system(size: 28))
                } else if let imageName = achievement.imageName {
                    Image(imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 30, height: 30)
                }
                Spacer()
                TierStars(earned: tiers)
            }
            Text(achievement.name)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(achievement.detail)
                .font(.subheadline)
                .foregroundStyle(.subtext)
                .lineLimit(2, reservesSpace: true)
                .minimumScaleFactor(0.9)
            if let next {
                ProgressView(value: min(value, next), total: next)
                    .tint(Theme.tierColor(tiers))
                Text("\(CoinFormat.short(value)) / \(CoinFormat.short(next))")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                // Mythic: a full bar, and the amount it took stays on show.
                let needed = achievement.thresholds.last ?? value
                ProgressView(value: 1)
                    .tint(Theme.tierColor(3))
                Label {
                    Text("\(CoinFormat.short(value)) / \(CoinFormat.short(needed))")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                } icon: {
                    Image(systemName: "sparkles")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.tierColor(3))
                }
                .accessibilityLabel("Mythic, \(CoinFormat.short(needed)) needed")
            }
        }
        // As tall as the tallest card in its row, so the rows line up.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(14)
        .background { background }
        .opacity(tiers == 0 ? 0.75 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityValue(tiers == 0 ? "Not earned yet" : AchievementCatalog.tierNames[min(tiers, 4) - 1])
    }

    @ViewBuilder private var background: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        if tiers == 0 {
            CardSurface(cornerRadius: 20)
        } else {
            let tier = tiers - 1
            let isDark = colorScheme == .dark
            ZStack {
                CardSurface(cornerRadius: 20)
                Group {
                    if tier >= 3 {
                        MythicGradient()
                            .opacity(isDark ? 0.32 : 0.26)
                    } else {
                        LinearGradient(colors: TierStyle.metal(tier), startPoint: .topLeading, endPoint: .bottomTrailing)
                            .opacity(isDark ? 0.34 : 0.30)
                    }
                    MetalShine(period: TierStyle.shinePeriod(tier), delay: Self.delay(for: achievement.id),
                               intensity: TierStyle.shineIntensity(tier))
                }
                .clipShape(shape)
                Group {
                    if tier >= 3 {
                        MythicGradient()
                    } else {
                        LinearGradient(colors: TierStyle.metal(tier), startPoint: .topLeading, endPoint: .bottomTrailing)
                    }
                }
                .mask(shape.strokeBorder(lineWidth: tier >= 3 ? 3 : 2))
            }
            .shadow(color: (tier >= 3 ? Theme.tierColor(3) : TierStyle.metal(tier)[1]).opacity(isDark ? 0.45 : 0.35),
                    radius: tier >= 2 ? 10 : 6)
        }
    }

    /// A steady offset per achievement, so cards side by side shine at different moments.
    private static func delay(for id: String) -> Double {
        Double(id.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) % 997 } % 40) / 10
    }
}
