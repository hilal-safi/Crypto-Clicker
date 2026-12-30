import SwiftUI
import CryptoClickerKit

// Progress and its announcements: dailies, quests, challenges, achievements, Arcade Rank, and
// the income chart's samples.
extension GameStore {
    // MARK: Dailies

    /// Issues the day's quests and challenge once the day changes (or the first game is unlocked),
    /// paying any finished quests left from before. Checked every few seconds, since midnight can
    /// pass while the app is open.
    func refreshDaily(at now: Date, force: Bool = false) {
        guard !isSaveLocked, force || now.timeIntervalSince(lastDayCheck) >= 5 else { return }
        lastDayCheck = now
        let today = StepDay.key(for: now)
        refreshDailyStatus(at: now) // The badge also changes at midnight and as quests finish.
        guard game.needsDailyRefresh(today: today) else { return }
        let canWalk = canTrackSteps
        let paid = perform { game, now in game.refreshDaily(today: today, canWalk: canWalk, at: now) }
        for payout in paid {
            show(toast(for: payout, title: "Yesterday's quest paid"))
        }
        save()
    }

    func claimQuest(_ quest: Quest) {
        guard let payout = perform({ game, now in game.claimQuest(quest.id, at: now) }) else { return }
        show(toast(for: payout, title: "Quest complete"))
        save()
    }

    /// Pays a starter milestone from the Goals page.
    func claimStarterMilestone(_ milestone: StarterMilestone) {
        guard let payout = perform({ game, now in game.claim(milestone, at: now) }) else { return }
        switch payout {
        case .coins(let amount):
            show(Toast(icon: "🎁", title: milestone.title, message: "+\(CoinFormat.short(amount)) coins"))
        case .bullRun(let seconds):
            show(Toast(icon: "🐂", title: milestone.title,
                       message: "Bull Run: production \(CoinFormat.multiplier(game.bullRunMultiplier)) for \(CoinFormat.duration(seconds))"))
        }
        save()
    }

    func claimDailyReward() {
        let today = today, yesterday = yesterday
        guard let payout = perform({ game, now in game.claimDailyReward(today: today, yesterday: yesterday, at: now) })
        else { return }
        show(toast(for: payout, title: "Day \(game.daily.streak) reward"))
        save()
    }

    func toast(for payout: RewardPayout, title: String) -> Toast {
        switch payout {
        case .coins(let amount):
            Toast(icon: "🎁", title: title, message: "+\(CoinFormat.short(amount)) coins")
        case .tokens(let token, let count):
            Toast(icon: "🎁", title: title, message: "+\(CoinFormat.grouped(count)) \(token.name)")
        case .bullRun(let multiplier, let duration):
            Toast(icon: "🐂", title: title,
                  message: "Bull Run: production \(CoinFormat.multiplier(multiplier)) for \(CoinFormat.duration(duration))")
        }
    }

    /// Says so when staying in the app has raised the active bonus.
    func announceActiveBonus(at now: Date) {
        let bonus = state.activeBonus(at: now)
        defer { activeBonusSeen = bonus }
        guard bonus > activeBonusSeen else { return }
        let next = state.nextActiveBonus(at: now)
        show(Toast(icon: "⏱️", title: "+\(CoinFormat.percent(bonus)) income",
                   message: next.map { "+\(CoinFormat.percent($0.bonus)) in \(CoinFormat.duration($0.wait))" } ?? "For as long as you stay"))
    }

    /// Samples idle income for the Statistics chart every minute while the app is open.
    func recordIncomeIfDue(at now: Date) {
        let last = game.incomeHistory.last?.date ?? .distantPast
        guard now.timeIntervalSince(last) >= Tuning.incomeSampleInterval || last > now else { return }
        state.recordIncomeSample(at: now)
        publish(at: now, ticking: true)
        hasUnsavedChanges = true
    }

    /// Updates the daily badge, assigning only real changes so views don't redraw for nothing.
    func refreshDailyStatus(at now: Date) {
        let ready = game.isDailyRewardReady(today: StepDay.key(for: now))
        let count = game.claimableQuestCount + (ready ? 1 : 0)
        if ready != isDailyRewardReady { isDailyRewardReady = ready }
        if count != dailyBadgeCount { dailyBadgeCount = count }
    }

    /// Celebrates a completed daily challenge (and the week's bonus when it came with it).
    func announceChallenge() {
        let week = game.daily.challengesThisWeek
        let bonus = week == Tuning.weeklyChallengeGoal
            ? " · weekly bonus +\(CoinFormat.short(game.weeklyChallengeBonus))" : ""
        show(Toast(icon: "🎯", title: "Daily challenge complete!",
                   message: "+\(CoinFormat.short(game.challengeReward)) coins\(bonus)"))
    }

    // MARK: Announcements

    /// Celebrates the weekly variety goal and a new Arcade Rank, with the coins it paid and what it
    /// unlocked.
    func announceArcade(_ award: ArcadeAward?, rankBefore: Int, reward rankReward: Double) {
        if let reward = award?.weeklyReward, reward > 0 {
            show(Toast(icon: "🎲", title: "Weekly variety goal!",
                       message: "\(Tuning.weeklyVarietyGames) different games this week · +\(CoinFormat.short(reward)) coins"))
        }
        let rank = game.arcadeRank
        guard rank > rankBefore else { return }
        let unlocked = game.cosmeticsUnlocked(sinceRank: rankBefore)
        var message = rankReward > 0 ? ["+\(CoinFormat.short(rankReward)) coins"] : []
        if !unlocked.isEmpty { message.append("New look: " + unlocked.map(\.name).joined(separator: ", ")) }
        show(Toast(icon: "🕹️", title: "Arcade Rank \(rank) · \(game.arcadeTitle)",
                   message: message.joined(separator: " · ")))
    }

    /// Records new achievement stars and celebrates each. Returns the coins paid for any Arcade
    /// Rank their XP reached, for its own banner.
    @discardableResult
    func announceAchievements() -> Double {
        let before = (income: state.baseIdleIncome, tap: state.baseTapValue, step: state.stepValue)
        let goalsBefore = state.stats.earnedFromGoals
        let starReward = state.goalReward(.achievement)
        let tiers = state.refreshAchievements()
        // After the achievements' own banners (and for stars earned anywhere else, like the
        // welcome-back screen's), the looks their stars unlocked.
        defer { announceStarLooks() }
        guard !tiers.isEmpty else { return 0 }
        publish()
        // The banner shows the numbers with the stars' boost in (the last one carries them, so
        // several at once don't repeat them).
        let gains = productionGains(since: before)
        for (index, earned) in tiers.enumerated() {
            let xp = AchievementCatalog.arcadeIDs.contains(earned.achievement.id)
                ? " · +\(Tuning.arcadeXPPerAchievementTier) Arcade XP" : ""
            show(Toast(icon: earned.achievement.emoji ?? "🏆",
                       title: "\(earned.achievement.name) · \(earned.tierName)",
                       message: "+\(CoinFormat.short(starReward)) coins · +\(CoinFormat.percent(game.productionPerAchievementTier)) production\(xp)",
                       gains: index == tiers.count - 1 ? gains : [], lifetime: Toast.achievementLifetime))
        }
        return max(0, state.stats.earnedFromGoals - goalsBefore - starReward * Double(tiers.count))
    }

    /// The furthest offline milestone reached since the last look, or nil when there's none.
    func newOfflineMilestone() -> OfflineMilestone? {
        let reached = state.offlineMilestonesReached
        guard let seen = milestonesSeen, reached != seen else {
            if milestonesSeen == nil { milestonesSeen = reached }
            return nil
        }
        milestonesSeen = reached
        return OfflineMilestone.allCases.last { reached.contains($0) && !seen.contains($0) }
    }

    /// Celebrates a new offline milestone, bought or come for free: the time it covers, the Bull Run it
    /// starts and the look it unlocks.
    func announceOfflineMilestone(isGift: Bool = true) {
        guard let milestone = newOfflineMilestone() else { return }
        let look = MineLooks.unlocked(by: milestone).first.map { " · new \($0.title)" } ?? ""
        show(Toast(icon: isGift ? "🎁" : milestone.icon,
                   title: "\(milestone.name): \(CoinFormat.timeLimit(milestone.limit)) offline",
                   message: "Bull Run for \(CoinFormat.duration(state.bullRun(for: milestone)))\(look)", lifetime: Toast.achievementLifetime))
    }

    /// Announces the Mine looks new achievement stars unlocked, once each.
    private func announceStarLooks() {
        let stars = state.earnedAchievementTiers
        guard let seen = lookStarsSeen, stars >= seen else {
            lookStarsSeen = stars
            return
        }
        guard stars > seen else { return }
        lookStarsSeen = stars
        announceLooks(MineLooks.unlocked(starsFrom: seen, to: stars))
    }

    /// A banner for looks just unlocked, saying where they're picked.
    func announceLooks(_ looks: [LookEntry]) {
        guard !looks.isEmpty else { return }
        let names = looks.prefix(3).map(\.title).joined(separator: ", ")
        let more = looks.count > 3 ? " and \(looks.count - 3) more" : ""
        show(Toast(icon: "🎨", title: looks.count == 1 ? "New look unlocked" : "New looks unlocked",
                   message: "\(names)\(more) · Settings › Looks"))
    }

    /// Per second, per tap and per step as they are now, each with what it gained since `before`.
    private func productionGains(since before: (income: Double, tap: Double, step: Double)) -> [Toast.Gain] {
        func gain(_ title: String, was: Double, now: Double, format: (Double) -> String) -> Toast.Gain {
            let added = format(max(0, now - was))
            return Toast.Gain(title: title, added: now > was && added != "0" ? added : nil, total: format(now))
        }
        var gains = [
            gain("Per second", was: before.income, now: state.baseIdleIncome) { CoinFormat.rate($0) },
            gain("Per tap", was: before.tap, now: state.baseTapValue) { CoinFormat.short($0) },
        ]
        if state.steps.isConnected {
            gains.append(gain("Per step", was: before.step, now: state.stepValue) { CoinFormat.short($0) })
        }
        return gains
    }
}
