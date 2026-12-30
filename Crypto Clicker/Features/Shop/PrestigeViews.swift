import SwiftUI
import CryptoClickerKit

/// Prestige: points earned so far, what prestiging now would bring, and the ways into the perks
/// and the run history.
struct PrestigeCard: View {
    @Environment(GameStore.self) private var store
    @State private var confirming = false
    @State private var showingPerks = false
    @State private var showingHistory = false

    var body: some View {
        let game = store.game
        let claimable = game.claimablePrestigePoints
        let next = game.nextPrestigePointAt
        let fraction = game.nextPrestigePointProgress
        let recommended = game.isPrestigeRecommended
        let affordablePerks = PerkID.allCases.filter(game.canBuy).count
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("Prestige", systemImage: "sparkles")
                    .font(.title3.bold())
                Spacer()
                if game.prestigePoints > 0 {
                    Text("\(CoinFormat.grouped(game.prestigePoints)) points · +\(CoinFormat.percent(game.prestigeGain(game.prestigePoints)))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.subtext)
                }
            }
            Text(message(claimable: claimable, recommended: recommended, speedUp: game.prestigeSpeedUp, next: next))
                .font(.subheadline)
                .foregroundStyle(recommended ? Color.primary : Theme.subtext)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 4) {
                ProgressView(value: fraction)
                    .tint(Theme.arcadeButton)
                Text("\(CoinFormat.percent(fraction)) of the way to the next point")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.subtext)
            }
            // Prestige, Perks and History side by side when they fit; Prestige above the other two
            // when they don't, and all three stacked at the largest text sizes.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    prestigeButton(claimable: claimable, recommended: recommended)
                    otherButtons(perks: affordablePerks)
                }
                VStack(spacing: 10) {
                    prestigeButton(claimable: claimable, recommended: recommended)
                    HStack(spacing: 10) { otherButtons(perks: affordablePerks) }
                }
                VStack(spacing: 10) {
                    prestigeButton(claimable: claimable, recommended: recommended)
                    otherButtons(perks: affordablePerks)
                }
            }
        }
        .glassCard(tint: Theme.arcade)
        .sheet(isPresented: $confirming) { PrestigeSheet() }
        .sheet(isPresented: $showingPerks) { PerkTreeView() }
        .sheet(isPresented: $showingHistory) {
            NavigationStack { RunHistoryView(showsDone: true) }
        }
    }

    @ViewBuilder
    private func prestigeButton(claimable: Int, recommended: Bool) -> some View {
        if claimable > 0 {
            Button {
                confirming = true
            } label: {
                Text("Prestige for +\(CoinFormat.grouped(claimable))")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(recommended ? Theme.arcadeButton : Theme.arcadeButton.opacity(0.75))
        }
    }

    /// Perks, and the run history with the prestige milestones.
    @ViewBuilder
    private func otherButtons(perks: Int) -> some View {
        Button {
            showingPerks = true
        } label: {
            Label(perks > 0 ? "Perks (\(perks) ready)" : "Perks", systemImage: "rosette")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .tint(Theme.arcadeButton)
        Button {
            showingHistory = true
        } label: {
            Label("History", systemImage: "clock.arrow.circlepath")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .tint(Theme.arcadeButton)
    }

    private func message(claimable: Int, recommended: Bool, speedUp: Double, next: Double) -> String {
        if claimable == 0 {
            return "Next point at \(CoinFormat.cost(next)) coins mined in all. Points add production for good."
        }
        let points = "\(CoinFormat.grouped(claimable)) point\(claimable == 1 ? "" : "s")"
        if recommended {
            return "Prestige now for \(points): your next run mines \(CoinFormat.multiplier(speedUp)) as fast."
        }
        return "\(points) ready: your next run mines \(CoinFormat.multiplier(speedUp)) as fast. Better to wait for \(CoinFormat.multiplier(store.game.recommendedPrestigeSpeedUp))."
    }
}

/// Confirms a prestige: what it gains, what resets and what stays. Before the Shop would suggest one,
/// it says so, and waiting is the main button.
struct PrestigeSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let game = store.game
        let claimable = game.claimablePrestigePoints
        let isEarly = claimable > 0 && !game.isPrestigeRecommended
        NavigationStack {
            List {
                if isEarly {
                    Section {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Too early")
                                    .font(.headline)
                                Text("Wait for +\(CoinFormat.grouped(game.prestigePointsToRecommend)) points: \(CoinFormat.multiplier(game.recommendedPrestigeSpeedUp)) as fast.")
                                    .font(.subheadline)
                                    .foregroundStyle(.subtext)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        } icon: {
                            Image(systemName: "hourglass")
                                .foregroundStyle(Theme.accent)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                Section {
                    LabeledContent("Points gained", value: "+\(CoinFormat.grouped(claimable))")
                    LabeledContent("Production bonus after",
                                   value: "+\(CoinFormat.percent(game.prestigeGain(game.prestigePoints + claimable)))")
                    LabeledContent("Next run speed", value: CoinFormat.multiplier(game.prestigeSpeedUp))
                    if let run = game.runDifficulty, run != .normal {
                        LabeledContent("\(run.name) points", value: CoinFormat.multiplier(game.runPrestigeMultiplier))
                    }
                }
                Section("Resets") {
                    Label("Coins, tokens and miners", systemImage: "arrow.counterclockwise")
                    if !game.hasPerk(.engineeringTeam) {
                        Label("Miner Mk upgrades", systemImage: "arrow.up.forward.circle")
                    }
                    if let upgrades = resetUpgradesText(game) {
                        Label(upgrades, systemImage: "sparkles")
                    }
                    if !game.hasPerk(.hodl) {
                        Label("Power-ups: Offline Mining to \(offlineMiningKept(game)), Offline Efficiency to 20%, the rest to half",
                              systemImage: "bolt")
                    }
                }
                Section("Keeps") {
                    Label("Prestige points, their bonus and your perks", systemImage: "rosette")
                    Label("Achievements and statistics", systemImage: "trophy")
                    if game.hasPerk(.hodl) {
                        Label("Every power-up (HODL)", systemImage: "bolt.fill")
                    }
                    Label("Unlocked mini-games", systemImage: "gamecontroller")
                    Label("Your daily streak and quests", systemImage: "calendar")
                    Label("Steps already rewarded", systemImage: "figure.walk")
                    if let start = [PerkID.grandStart, .flyingStart, .biggerHeadStart, .headStart].first(where: game.hasPerk) {
                        let miners = start == .grandStart ? "100 of each miner up to the AI Miner" : Self.minersText(game.startingMiners)
                        Label("\(start.name): \(miners)", systemImage: start.symbol)
                    }
                    if game.hasPerk(.openingBell) {
                        Label("\(PerkID.openingBell.name): a \(Int(Tuning.openingBellDuration / 60))-minute Bull Run", systemImage: PerkID.openingBell.symbol)
                    }
                }
                if game.stats.prestiges == 0 {
                    Section {
                        Label("Your first prestige reveals three new miners.",
                              systemImage: "sparkles")
                    }
                }
                let looks = MineLooks.unlocked(atPrestige: game.stats.prestiges + 1)
                if !looks.isEmpty {
                    Section {
                        ForEach(looks) { look in
                            Label {
                                Text("This prestige unlocks the \(look.title).")
                            } icon: {
                                LookIcon(look: look, size: 26)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Prestige")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    if isEarly {
                        Button {
                            dismiss()
                        } label: {
                            Text("Keep Mining")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Theme.arcadeButton)
                        Button("Prestige Anyway", role: .destructive, action: startOver)
                            .font(.subheadline.weight(.semibold))
                            .buttonStyle(.borderless)
                    } else {
                        Button(role: .destructive, action: startOver) {
                            Text("Prestige and Start Over")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(.red)
                        .disabled(claimable == 0)
                    }
                }
                .padding()
            }
        }
        .presentationDetents([.medium, .large])
        // Opaque at every height: at half height the sheet's glass let the Shop behind show through
        // and made the numbers hard to read.
        .presentationBackground { AppBackground(tint: Theme.arcade) }
    }

    private func startOver() {
        store.prestige()
        dismiss()
    }

    /// The time away a prestige leaves: the last offline milestone reached, or 20 minutes before one.
    private func offlineMiningKept(_ game: GameState) -> String {
        let kept = max(game.offlineMilestone?.limit ?? 0, Tuning.prestigeOfflineMining)
        return CoinFormat.timeLimit(min(kept, game.timeAwayLimit))
    }

    /// "10 Chromebooks, 10 Desktops and 5 GPU Rigs", cheapest tier first.
    static func minersText(_ miners: [MinerID: Int]) -> String {
        let parts = miners.sorted { $0.key.tier < $1.key.tier }
            .map { "\(CoinFormat.grouped($0.value)) \($0.value == 1 ? $0.key.name : $0.key.pluralName)" }
        guard let last = parts.last, parts.count > 1 else { return parts.last ?? "" }
        return parts.dropLast().joined(separator: ", ") + " and " + last
    }

    /// The upgrades no perk keeps: "Step and mini-game upgrades". Nil when perks keep them all.
    private func resetUpgradesText(_ game: GameState) -> String? {
        var kinds: [String] = []
        if !game.hasPerk(.muscleMemory) { kinds.append("tapping") }
        if !game.hasPerk(.blueprints) { kinds.append("production") }
        if !game.hasPerk(.seasonPass) { kinds += ["step", "mini-game"] }
        guard let last = kinds.last else { return nil }
        guard kinds.count < 4 else { return "Upgrades" }
        let list = kinds.count > 1 ? kinds.dropLast().joined(separator: ", ") + " and " + last : last
        return list.prefix(1).uppercased() + list.dropFirst() + " upgrades"
    }
}

extension PerkBranch {
    var color: Color {
        switch self {
        case .mining: .blue
        case .tapping: Theme.accent
        case .fortune: Theme.arcadeButton
        }
    }

    var symbol: String {
        switch self {
        case .mining: "cpu"
        case .tapping: "hand.tap.fill"
        case .fortune: "dice.fill"
        }
    }
}

/// The perk tree: three branches of permanent perks bought with prestige points. Spending points
/// never lowers their production bonus.
struct PerkTreeView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let game = store.game
        NavigationStack {
            List {
                Section {
                    LabeledContent("Points to spend", value: CoinFormat.grouped(game.availablePrestigePoints))
                    LabeledContent("Earned in all", value: CoinFormat.grouped(game.prestigePoints))
                } footer: {
                    SettingsNote("Perks last forever, and spending points keeps their bonus.")
                }
                ForEach(PerkBranch.allCases) { branch in
                    Section {
                        ForEach(Self.perks(in: branch)) { perk in
                            PerkRow(perk: perk, isOwned: game.hasPerk(perk), isAvailable: game.isPerkAvailable(perk),
                                    canBuy: game.canBuy(perk), color: branch.color)
                        }
                    } header: {
                        Label(branch.name, systemImage: branch.symbol)
                    }
                }
            }
            .navigationTitle("Perks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
    }

    /// A branch's perks in tree order: each perk followed by the ones it opens up.
    static func perks(in branch: PerkBranch) -> [PerkID] {
        let all = PerkID.allCases.filter { $0.branch == branch }.sorted { $0.cost < $1.cost }
        func children(of parent: PerkID?) -> [PerkID] {
            all.filter { $0.requires == parent }.flatMap { [$0] + children(of: $0) }
        }
        return children(of: nil)
    }
}

private struct PerkRow: View {
    let perk: PerkID
    let isOwned: Bool
    let isAvailable: Bool
    let canBuy: Bool
    let color: Color
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var purchases = 0
    @State private var refusals = 0

    /// Width of the icon column, so the lines under the name line up with it.
    private static let iconSize: CGFloat = 38
    private static let gap: CGFloat = 12

    var body: some View {
        // The name and price share the top line; the summary and what the perk needs run under the
        // name across the rest of the row, so neither wraps a word to a line.
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: Self.gap) {
                Image(systemName: perk.symbol)
                    .font(.headline)
                    .foregroundStyle(isOwned ? .white : color)
                    .frame(width: Self.iconSize, height: Self.iconSize)
                    .background(isOwned ? color : color.opacity(0.15), in: .circle)
                    .accessibilityHidden(true)
                Text(perk.name)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 8)
                trailing
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(perk.summary)
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
                if !isOwned, let required = perk.requires {
                    Label(isAvailable ? "After \(required.name)" : "Needs \(required.name) first",
                          systemImage: isAvailable ? "arrow.turn.down.right" : "lock.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isAvailable ? Theme.subtext : Theme.accent)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.leading, Self.iconSize + Self.gap)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private var trailing: some View {
        if isOwned {
            Label("Owned", systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.green)
        } else {
            Button {
                if store.buyPerk(perk) { purchases += 1 } else { refusals += 1 }
            } label: {
                Text("\(perk.cost < 100_000 ? CoinFormat.grouped(perk.cost) : CoinFormat.short(Double(perk.cost))) \(perk.cost == 1 ? "pt" : "pts")")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .frame(minWidth: 64)
            }
            .priceButtonStyle(canAfford: canBuy, tint: Theme.arcadeButton)
            .fixedSize()
            .sensoryFeedback(.success, trigger: purchases) { _, _ in haptics }
            .sensoryFeedback(.warning, trigger: refusals) { _, _ in haptics }
            .accessibilityLabel("Buy \(perk.name) for \(perk.cost) points")
        }
    }
}
