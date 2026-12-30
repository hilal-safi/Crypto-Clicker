import SwiftUI
import CryptoClickerKit

/// Where the coins come from, right now: the income with what it makes in a tap, an hour and a
/// day; every source's share (miners and automatic taps, biggest first); the multipliers on
/// production; what makes up a tap; and the other ways coins arrive. Opened from the balance bar at
/// the bottom of the screen and the rates on Mine. Its Numbers menu (short or every digit) is the
/// same switch as Settings' and tapping the balance on Mine.
struct IncomeBreakdownView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Preferences.exactNumbersKey) private var exactNumbers = false

    var body: some View {
        // Redrawn every second, so the figures stay live while the sheet is open.
        TimelineView(.periodic(from: .now, by: 1)) { context in
            content(game: store.game, now: context.date)
        }
    }

    private func content(game: GameState, now: Date) -> some View {
        let production = game.production(at: now)
        let idle = game.idleIncome(at: now)
        let autoTaps = max(0, idle - production)
        let boost = game.activeBoost(at: now)
        // What multiplies the miners only for now: a Bull Run and the active bonus.
        let passing = (boost?.multiplier ?? 1) * (1 + game.activeBonus(at: now))
        // The miners and the automatic taps, biggest share first.
        let sources = (MinerID.allCases.filter { game.owned($0) > 0 }
            .map { IncomeSource.miner($0, rate: game.rate(of: $0) * passing) }
            + (autoTaps > 0 ? [IncomeSource.autoTaps(rate: autoTaps)] : []))
            .sorted { $0.rate > $1.rate }
        return NavigationStack {
            List {
                Section {
                    IncomeHeader(rate: rate(idle),
                                 figures: [.init(title: String(localized: "Per tap"), value: amount(game.tapValue(at: now))),
                                           .init(title: String(localized: "An hour"), value: amount(idle * 3_600)),
                                           .init(title: String(localized: "A day"), value: amount(idle * 86_400))],
                                 bullRun: boost.map {
                                     String(localized: "Bull Run \(CoinFormat.multiplier($0.multiplier)) · \(CoinFormat.duration($0.endsAt.timeIntervalSince(now))) left")
                                 })
                        .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
                }

                Section {
                    if !sources.contains(where: \.isMiner) {
                        Text("Your miners show up here.")
                            .foregroundStyle(.subtext)
                    }
                    ForEach(sources) { source in
                        switch source {
                        case .miner(let miner, let minerRate):
                            IncomeSourceRow(title: miner.name, detail: boosts(of: miner, in: game),
                                            rate: rate(minerRate), share: idle > 0 ? minerRate / idle : 0) {
                                Text(miner.emoji)
                                    .font(.title3)
                            }
                        case .autoTaps(let tapsRate):
                            IncomeSourceRow(title: String(localized: "Automatic taps"),
                                            detail: String(localized: "\(CoinFormat.rate(game.autoTapsPerSecond)) a second · \(CoinFormat.percent(game.autoTapShare)) of a tap each"),
                                            rate: rate(tapsRate), share: idle > 0 ? tapsRate / idle : 0) {
                                Image(systemName: "hand.tap.fill")
                                    .font(.title3)
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                    }
                } header: {
                    Text("Where it comes from")
                } footer: {
                    SettingsNote("Milestones double a miner and Mk upgrades triple it.")
                }

                Section {
                    // What the miners make with their milestones, Mk upgrades and Legacy, before the
                    // multipliers below.
                    let global = game.globalMultiplier
                    row("Miners before these", "\(rate(global > 0 ? game.baseProduction / global : 0))/s")
                    row("Upgrades", CoinFormat.multiplier(game.upgradeProductionMultiplier))
                    row("Prestige (\(CoinFormat.grouped(game.prestigePoints)) points)", CoinFormat.multiplier(game.prestigeBonus))
                    row("Achievements (\(game.earnedAchievementTiers) stars)", CoinFormat.multiplier(game.achievementBonus))
                    row("Difficulty (\(game.difficulty.name))", CoinFormat.multiplier(game.difficulty.productionMultiplier))
                    if let boost {
                        row("Bull Run", CoinFormat.multiplier(boost.multiplier))
                    }
                    row("Active bonus", activeBonus(game, at: now))
                    row("All together", CoinFormat.multiplier(game.globalMultiplier * passing), bold: true)
                    row("Production", "\(rate(production))/s", bold: true)
                } header: {
                    Text("Production multipliers")
                } footer: {
                    SettingsNote("Automatic taps come on top.")
                }

                Section {
                    row("Flat part", amount(game.tapBase))
                    row("\(CoinFormat.percent(game.tapShare)) of production", amount(game.tapShare * production))
                    if game.tapPerkMultiplier != 1 {
                        row("Strong Fingers", CoinFormat.multiplier(game.tapPerkMultiplier))
                    }
                    if game.tapBoosterMultiplier != 1 {
                        row("Tap Booster", CoinFormat.multiplier(game.tapBoosterMultiplier))
                    }
                    row("Each tap", amount(game.tapValue(at: now)), bold: true)
                    row("With the biggest combo (\(CoinFormat.multiplier(game.comboMaxMultiplier)))",
                        amount((game.tapValue(at: now) * game.comboMaxMultiplier).rounded()))
                    row("Combo pace", "+0.1 every \(CoinFormat.compact(game.comboTapsPerStep)) quick taps")
                    if store.comboStreak > 1 {
                        row("Combo now", "\(CoinFormat.multiplier(store.comboMultiplier)) · \(store.comboStreak) taps")
                    }
                } header: {
                    Text("What a tap earns")
                } footer: {
                    SettingsNote("Upgrades raise the share, power-ups the rest.")
                }

                Section("Other ways coins arrive") {
                    row("While away", "Up to \(CoinFormat.timeLimit(game.timeAwayLimit)) at \(CoinFormat.percent(game.offlineEfficiency)) · \(amount(game.baseIdleIncome * game.paidAwaySeconds(game.timeAwayLimit)))")
                    if game.steps.isConnected {
                        row("Each step", game.stepsPaidNextDay(today: StepDay.key(for: now))
                            ? "\(amount(game.stepValue)), paid tomorrow" : "\(amount(game.stepValue)), paid as you walk")
                    }
                    row("Coin airdrop", "Up to \(amount(game.rewardIncome * Tuning.airdropIncomeSeconds * game.airdropPayMultiplier))")
                    row("Whale airdrop", amount(game.whaleAmount))
                    let questIncome = game.challengeRewardIncome * game.dailyRewardMultiplier
                    row("Daily quests", "\(amount(questIncome * 600)) to \(amount(questIncome * 1_800))")
                }
            }
            .monospacedDigit()
            .navigationTitle("Income")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Short or every digit: the same switch as Settings' and tapping the balance on Mine.
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        NumberFormatPicker()
                    } label: {
                        Label("Numbers", systemImage: "textformat.123")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
    }

    private func amount(_ value: Double) -> String {
        exactNumbers ? CoinFormat.exact(value) : CoinFormat.short(value)
    }

    private func rate(_ value: Double) -> String {
        exactNumbers ? CoinFormat.exactRate(value) : CoinFormat.rate(value)
    }

    private func row(_ title: String, _ value: String, bold: Bool = false) -> some View {
        ValueRow(title: title, value: value, bold: bold)
    }

    /// What staying in the app multiplies production by, and what's next: "×1.05 · ×1.2 in 8m 20s".
    private func activeBonus(_ game: GameState, at now: Date) -> String {
        let bonus = game.activeBonus(at: now)
        let next = game.nextActiveBonus(at: now).map { "\(CoinFormat.multiplier(1 + $0.bonus)) in \(CoinFormat.duration($0.wait))" }
        return [bonus > 0 ? CoinFormat.multiplier(1 + bonus) : nil, next].compactMap(\.self).joined(separator: " · ")
    }

    /// How many of a miner there are, and what multiplies it: its milestones, Mk upgrades and Legacy.
    private func boosts(of miner: MinerID, in game: GameState) -> String {
        var parts = [String(localized: "\(CoinFormat.grouped(game.owned(miner))) owned"),
                     "Milestones \(CoinFormat.multiplier(GameState.milestoneMultiplier(owned: game.owned(miner))))"]
        let mkLevel = game.minerUpgradeLevel(miner)
        if mkLevel > 0 {
            parts.append("Mk \(MinerID.markName(level: mkLevel - 1)) \(CoinFormat.multiplier(pow(Tuning.minerUpgradeMultiplier, Double(mkLevel))))")
        }
        let legacy = game.legacyMultiplier(miner)
        if legacy > 1 { parts.append("Legacy \(CoinFormat.multiplier(legacy))") }
        return parts.joined(separator: " · ")
    }
}

/// Something the income page lists under what's earned every second: a miner or the automatic
/// taps, with its coins per second (including any Bull Run), so they sort together by share.
private enum IncomeSource: Identifiable {
    case miner(MinerID, rate: Double)
    case autoTaps(rate: Double)

    var id: String {
        switch self {
        case .miner(let miner, _): miner.rawValue
        case .autoTaps: "autoTaps"
        }
    }

    var rate: Double {
        switch self {
        case .miner(_, let rate), .autoTaps(let rate): rate
        }
    }

    var isMiner: Bool {
        if case .miner = self { true } else { false }
    }
}

/// The top of the income page: coins per second, large, any Bull Run, and what that makes in a tap,
/// an hour and a day, in three tiles (or one under another once every digit won't fit).
private struct IncomeHeader: View {
    struct Figure: Identifiable {
        let title: String
        let value: String
        var id: String { title }
    }

    let rate: String
    let figures: [Figure]
    let bullRun: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Coins per second")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.subtext)
                Text(rate)
                    .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                    .monospacedDigit()
                    .foregroundStyle(Theme.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.35)
                    .contentTransition(.numericText())
                if let bullRun {
                    Label(bullRun, systemImage: "flame.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .padding(.top, 4)
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    ForEach(figures) { figure in
                        tile(figure.title, figure.value)
                    }
                }
                VStack(spacing: 8) {
                    ForEach(figures) { figure in
                        tile(figure.title, figure.value)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func tile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.subtext)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.primary.opacity(0.06), in: .rect(cornerRadius: 12))
    }
}

/// One source of the income, always laid out the same: its icon, its name with its share of the
/// income, its coins per second, what boosts it, and a bar for the share.
private struct IncomeSourceRow<Icon: View>: View {
    let title: String
    let detail: String
    /// The rate, formatted: "8,352,403".
    let rate: String
    let share: Double
    @ViewBuilder let icon: Icon

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            icon
                .frame(width: 38, height: 38)
                .background(Theme.accent.opacity(0.12), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 8)
                    Text(CoinFormat.percent(share))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(Theme.accent)
                        .fixedSize()
                }
                Text("\(rate)/s")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
                ShareBar(share: share)
                    .padding(.top, 5)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}

/// A source's share of the income as a slim bar.
private struct ShareBar: View {
    let share: Double

    var body: some View {
        let fraction = min(max(share, 0), 1)
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Theme.accent.opacity(0.15))
                Capsule()
                    .fill(Theme.accent.gradient)
                    .frame(width: fraction > 0 ? max(proxy.size.height, proxy.size.width * fraction) : 0)
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}
