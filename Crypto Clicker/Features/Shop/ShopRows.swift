import SwiftUI
import CryptoClickerKit

/// One miner tier, with its next Mk upgrade once enough are owned. Takes plain values, so SwiftUI
/// skips redrawing rows whose numbers did not change. Shows what one more unit adds, and marks the
/// miner whose next unit adds the most for its price ("Best value"); its share of the income and
/// how soon it pays for itself are in the pop-up from the icon, so late-game numbers don't crowd
/// the row.
struct MinerRow: View {
    let miner: MinerID
    let owned: Int
    let rate: Double
    /// Coins per second the next unit adds (a milestone doubles them all).
    let perUnit: Double
    let isBestValue: Bool
    let nextMilestone: Int?
    let buyCount: Int
    let price: Double
    let canAfford: Bool
    /// Mk upgrades bought this run.
    let mkLevel: Int
    /// What Legacy multiplies this miner by (1 until newer tiers reach 100 units).
    let legacy: Double
    /// The older miners this one lifts with Legacy once it reaches 100.
    let legacyBoosts: [MinerID]
    /// The Mk upgrade on offer, if one is.
    let upgradeLevel: Int?
    let upgradePrice: Double?
    let canAffordUpgrade: Bool
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var purchases = 0
    @State private var refusals = 0
    /// The icon column's width at least, so the rows' names and numbers mostly start at the same
    /// place, and a Legacy multiplier has room before it wraps.
    @ScaledMetric(relativeTo: .subheadline) private var iconColumnWidth: CGFloat = 64

    var body: some View {
        VStack(spacing: 12) {
            mainRow
            if let upgradeLevel, let upgradePrice {
                Divider()
                MinerUpgradeOffer(miner: miner, level: upgradeLevel, price: upgradePrice, canAfford: canAffordUpgrade)
            }
        }
        .rowCard()
    }

    private var mainRow: some View {
        HStack(spacing: 12) {
            // The icon carries the Mk badge above it and the Legacy badge below it. The column keeps
            // to the icon's and the badge's width, and a long Legacy multiplier wraps onto more
            // lines below the icon rather than squeezing the row's text.
            IconColumn(minWidth: iconColumnWidth) {
                if mkLevel > 0 {
                    Text("Mk \(MinerID.markName(level: mkLevel - 1))")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.accent)
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 1)
                        .background(Theme.accent.opacity(0.16), in: .capsule)
                        .fixedSize()
                }
                // Tapping the icon shows what the miner is, since the line under its name turns into
                // its income once one is owned.
                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        store.shopInfoMiner = store.shopInfoMiner == miner ? nil : miner
                    }
                } label: {
                    Text(miner.emoji)
                        .font(.system(size: 30))
                        .frame(width: 52, height: 52)
                        .background(Theme.shop.opacity(0.14), in: .circle)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                // Where the Shop points its info pop-up from.
                .anchorPreference(key: MinerIconAnchors.self, value: .bounds) { [miner: $0] }
                .accessibilityLabel("About \(miner.name)")
                if legacy > 1 {
                    LegacyBadge(legacy: legacy)
                        .layoutValue(key: WrapsToColumn.self, value: true)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                // The name has a line to itself, so it never breaks in two.
                Text(miner.name)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if isBestValue {
                    HStack(spacing: 6) {
                        if isBestValue {
                            Label("Best value", systemImage: "star.fill")
                                .font(.footnote.weight(.heavy))
                                .textCase(.uppercase)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color(red: 0.06, green: 0.46, blue: 0.22).gradient, in: .capsule)
                                .accessibilityLabel("Best value: the next one adds the most per coin")
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
                Text(owned > 0 ? "\(CoinFormat.rate(rate)) coins per second" : miner.blurb)
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
                // The rate never breaks inside ("+6.18Sx" and "/s" stay together), only before it.
                Label("Next one: +\(CoinFormat.rate(perUnit))\u{2060}/\u{2060}s", systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Theme.accent)
                // Each bar sits with its own caption, with clear space between the two.
                VStack(alignment: .leading, spacing: 12) {
                    if let nextMilestone, owned > 0 {
                        MilestoneProgress(owned: owned, next: nextMilestone)
                    }
                    // From the first milestone, so it doesn't crowd the opening.
                    if !legacyBoosts.isEmpty && owned >= 25 {
                        LegacyProgress(owned: owned, boosts: legacyBoosts)
                    }
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // How many are owned sits under the buy button.
            VStack(spacing: 6) {
                Button {
                    if store.buy(miner, quantity: buyCount) { purchases += 1 } else { refusals += 1 }
                } label: {
                    VStack(spacing: 2) {
                        Text("Buy \(CoinFormat.grouped(buyCount))")
                            .font(.footnote.weight(.bold))
                        Text(CoinFormat.cost(price))
                            .font(.subheadline.weight(.bold).monospacedDigit())
                    }
                    .frame(minWidth: 72)
                }
                .priceButtonStyle(canAfford: canAfford, tint: Theme.accent)
                .sensoryFeedback(.success, trigger: purchases) { _, _ in haptics }
                .sensoryFeedback(.warning, trigger: refusals) { _, _ in haptics }
                .accessibilityLabel("Buy \(buyCount) \(miner.name) for \(CoinFormat.cost(price)) coins")
                if owned > 0 {
                    Text("Owned \(CoinFormat.grouped(owned))")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.subtext)
                        .lineLimit(1)
                }
            }
            .fixedSize()
        }
    }
}

/// What Legacy multiplies a miner by: the symbol and the multiplier on one line while they fit, the
/// multiplier under the symbol when they don't, breaking after its commas ("×244," "140,625") when
/// even that is too wide.
private struct LegacyBadge: View {
    let legacy: Double

    var body: some View {
        let text = CoinFormat.multiplier(legacy)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) {
                Image(systemName: "clock.arrow.circlepath")
                Text(text)
            }
            .lineLimit(1)
            .fixedSize()
            VStack(spacing: 1) {
                Image(systemName: "clock.arrow.circlepath")
                Text(text.replacingOccurrences(of: ",", with: ",\u{200B}"))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.subheadline.weight(.bold).monospacedDigit())
        .foregroundStyle(Theme.legacy)
        .padding(.horizontal, 7)
        .padding(.vertical, 2)
        .background(Theme.legacy.opacity(0.16), in: .rect(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Legacy: earns \(text) from newer miners")
    }
}

/// Marks the view in an `IconColumn` that wraps to the column's width instead of widening it.
private struct WrapsToColumn: LayoutValueKey {
    static let defaultValue = false
}

/// A column centered on its widest view, at least `minWidth` wide, with `spacing` between its
/// views: those marked `WrapsToColumn` are offered that width and grow down instead of across.
private struct IconColumn: Layout {
    var minWidth: CGFloat = 0
    var spacing: CGFloat = 6

    private func width(_ subviews: Subviews) -> CGFloat {
        subviews.filter { !$0[WrapsToColumn.self] }
            .map { $0.sizeThatFits(.unspecified).width }
            .reduce(minWidth, max)
    }

    private func sizes(_ subviews: Subviews) -> [CGSize] {
        let width = width(subviews)
        return subviews.map { subview in
            guard subview[WrapsToColumn.self] else { return subview.sizeThatFits(.unspecified) }
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            return CGSize(width: min(size.width, width), height: size.height)
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = sizes(subviews)
        let height = sizes.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, sizes.count - 1))
        return CGSize(width: width(subviews), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = sizes(subviews)
        let height = sizes.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, sizes.count - 1))
        var y = bounds.midY - height / 2
        for (subview, size) in zip(subviews, sizes) {
            subview.place(at: CGPoint(x: bounds.midX, y: y), anchor: .top, proposal: ProposedViewSize(size))
            y += size.height + spacing
        }
    }
}

/// A purchase's share of the income, as the Shop writes it.
enum PaybackLine {
    /// "+2.1%", or "+<0.1%" for a sliver.
    static func shareText(_ share: Double) -> String {
        share > 0 && share < 0.001 ? "+<0.1%" : "+\(CoinFormat.percent(share))"
    }
}

/// Where each miner's icon is in the Shop, for the info pop-up to point at.
struct MinerIconAnchors: PreferenceKey {
    static let defaultValue: [MinerID: Anchor<CGRect>] = [:]

    static func reduce(value: inout [MinerID: Anchor<CGRect>], nextValue: () -> [MinerID: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

/// The miner info pop-up, drawn over the whole Shop list rather than inside a row: the rows redraw
/// as the numbers change, which can stop a system popover attached to one from appearing, so this
/// works the same way for every miner. It points at the tapped icon from just below it; a tap on
/// it, the icon or anywhere else puts it away.
struct MinerInfoLayer: View {
    let anchors: [MinerID: Anchor<CGRect>]
    @Environment(GameStore.self) private var store

    var body: some View {
        GeometryReader { proxy in
            if let miner = store.shopInfoMiner, let anchor = anchors[miner] {
                let icon = proxy[anchor]
                let width = min(320, proxy.size.width)
                let left = min(max(0, icon.minX - 6), max(0, proxy.size.width - width))
                ZStack(alignment: .topLeading) {
                    // A tap anywhere else closes it, like a popover.
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture(perform: close)
                        .accessibilityHidden(true)
                    MinerInfoBubble(miner: miner, arrowX: icon.midX - left, close: close)
                        .frame(width: width)
                        .offset(x: left, y: icon.maxY + 2)
                        .transition(.scale(scale: 0.85, anchor: UnitPoint(x: (icon.midX - left) / width, y: 0))
                            .combined(with: .opacity))
                        .id(miner)
                }
            }
        }
    }

    private func close() {
        withAnimation(.snappy(duration: 0.2)) { store.shopInfoMiner = nil }
    }
}

/// What a miner is: the description that gives way to its income once one is owned, and what the
/// ones owned earn.
private struct MinerInfoBubble: View {
    let miner: MinerID
    /// Where the arrow points, from the bubble's left edge.
    let arrowX: CGFloat
    let close: () -> Void
    @Environment(GameStore.self) private var store

    var body: some View {
        let game = store.game
        let owned = game.owned(miner)
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(miner.emoji)
                    .font(.title3)
                    .accessibilityHidden(true)
                Text(miner.name)
                    .font(.headline)
                Spacer(minLength: 0)
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.subtext)
                    .accessibilityHidden(true)
            }
            Text(miner.blurb)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            if owned > 0 {
                Text("Owned \(CoinFormat.grouped(owned)) · \(CoinFormat.rate(game.rate(of: miner))) coins per second")
                    .font(.footnote.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // What one more adds against the income, and how soon it repays its price.
            let gain = game.nextUnitGain(miner)
            let income = game.baseIdleIncome
            if gain > 0, income > 0, let payback = GameState.payback(price: game.price(of: miner, quantity: 1), gain: gain) {
                Text("One more: +\(CoinFormat.rate(gain))/s (\(PaybackLine.shareText(gain / income))), pays for itself in \(CoinFormat.duration(payback))")
                    .font(.footnote.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Theme.accent)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // What lifts it: the next milestone, and Legacy from the newer tiers.
            if let milestone = game.nextMilestone(for: miner) {
                Text("At \(CoinFormat.grouped(milestone)) owned: \(CoinFormat.multiplier(Tuning.milestoneMultiplier)) output")
                    .font(.footnote)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
            }
            let legacy = game.legacyTiers(for: miner)
            if legacy > 0 {
                Text("Legacy \(CoinFormat.multiplier(game.legacyMultiplier(miner))), from \(legacy) newer \(legacy == 1 ? "tier" : "tiers")")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.legacy)
                    .fixedSize(horizontal: false, vertical: true)
            } else if miner.tier + Tuning.legacyTierGap < MinerID.allCases.count {
                let first = MinerID.allCases[miner.tier + Tuning.legacyTierGap]
                Text("Legacy: \(CoinFormat.multiplier(Tuning.legacyMultiplier)) for each tier from \(first.name) up with \(CoinFormat.grouped(Tuning.legacyUnits)) owned")
                    .font(.footnote)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
        .padding(.top, 12 + Callout.arrow.height)
        .background {
            Callout(arrowX: arrowX)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
        }
        .overlay { Callout(arrowX: arrowX).stroke(.primary.opacity(0.12), lineWidth: 1) }
        .contentShape(Callout(arrowX: arrowX))
        .onTapGesture(perform: close)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(named: "Close", close)
        .onAppear {
            AccessibilityNotification.Announcement("\(miner.name). \(miner.blurb)").post()
        }
    }
}

/// A rounded box with an arrow pointing at `arrowX`: up from the top for the Shop's pop-ups, or
/// down from the bottom (`pointsDown`) for one above what it explains.
struct Callout: Shape {
    static let arrow = CGSize(width: 18, height: 9)
    var arrowX: CGFloat
    var radius: CGFloat = 16
    var pointsDown = false

    func path(in rect: CGRect) -> Path {
        let box = CGRect(x: rect.minX, y: rect.minY + (pointsDown ? 0 : Self.arrow.height),
                         width: rect.width, height: rect.height - Self.arrow.height)
        let half = Self.arrow.width / 2
        let x = min(max(rect.minX + arrowX, box.minX + radius + half), box.maxX - radius - half)
        let base = pointsDown ? box.maxY - 1 : box.minY + 1
        var tip = Path()
        tip.move(to: CGPoint(x: x - half, y: base))
        tip.addLine(to: CGPoint(x: x, y: pointsDown ? rect.maxY : rect.minY))
        tip.addLine(to: CGPoint(x: x + half, y: base))
        tip.closeSubpath()
        return Path(roundedRect: box, cornerRadius: radius, style: .continuous).union(tip)
    }
}

/// A miner's next Mk upgrade: triples that miner's output for the rest of the run.
struct MinerUpgradeOffer: View {
    let miner: MinerID
    let level: Int
    let price: Double
    let canAfford: Bool
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var purchases = 0
    @State private var refusals = 0

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "arrow.up.forward.circle.fill")
                .font(.title2)
                .foregroundStyle(Theme.accent)
                .frame(width: 52)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(miner.upgradeName(level: level))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text("Triples what your \(miner.pluralName) mine")
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                if store.buyMinerUpgrade(miner) { purchases += 1 } else { refusals += 1 }
            } label: {
                Text(CoinFormat.cost(price))
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .frame(minWidth: 72)
            }
            .priceButtonStyle(canAfford: canAfford, tint: Theme.accent)
            .fixedSize()
            .sensoryFeedback(.success, trigger: purchases) { _, _ in haptics }
            .sensoryFeedback(.warning, trigger: refusals) { _, _ in haptics }
            .accessibilityLabel("Buy \(miner.upgradeName(level: level)) for \(CoinFormat.cost(price)) coins")
        }
    }
}

/// Progress from the last milestone to the next one, which doubles this miner's output.
struct MilestoneProgress: View {
    let owned: Int
    let next: Int

    var body: some View {
        let previous = Tuning.milestones.last { $0 <= owned } ?? 0
        let fraction = Double(owned - previous) / Double(max(1, next - previous))
        VStack(alignment: .leading, spacing: 3) {
            ProgressView(value: fraction)
                .tint(Theme.bitcoin)
            Text("\(CoinFormat.grouped(next - owned)) more for \(CoinFormat.multiplier(Tuning.milestoneMultiplier)) output")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.subtext)
        }
        .frame(maxWidth: 180, alignment: .leading)
    }
}

/// Progress toward the 100 units that lift older miners with Legacy, in Legacy's blue:
/// "10 more to boost Chromebook ×5".
struct LegacyProgress: View {
    let owned: Int
    let boosts: [MinerID]

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            ProgressView(value: Double(owned) / Double(Tuning.legacyUnits))
                .tint(Theme.legacy)
            Text("\(CoinFormat.grouped(Tuning.legacyUnits - owned)) more to boost \(names) \(CoinFormat.multiplier(Tuning.legacyMultiplier))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.subtext)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 180, alignment: .leading)
    }

    private var names: String {
        switch boosts.count {
        case 1: boosts[0].name
        case 2: String(localized: "\(boosts[0].name) and \(boosts[1].name)")
        default: String(localized: "\(boosts.count) older miners")
        }
    }
}

/// The next tier, hidden until the one before it is owned. The last tiers also wait for prestiges.
struct LockedMinerRow: View {
    let miner: MinerID
    /// Prestiges still needed before it appears (0 once only the tier before it is missing).
    let prestigesLeft: Int
    /// Whether the game has prestiged yet.
    let hasPrestiged: Bool

    private var needsPrestige: Bool { prestigesLeft > 0 }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: needsPrestige ? "sparkles" : "lock.fill")
                .font(.title3)
                .foregroundStyle(needsPrestige ? Theme.accent : Theme.subtext)
                .frame(width: 52, height: 52)
                .background((needsPrestige ? Theme.accent : Color.secondary).opacity(0.14), in: .circle)
            VStack(alignment: .leading, spacing: 4) {
                Text("???")
                    .font(.headline)
                if needsPrestige {
                    Group {
                        if !hasPrestiged {
                            Text("Prestige to discover new miners.")
                        } else if prestigesLeft == 1 {
                            Text("One more prestige to discover a new miner.")
                        } else {
                            Text("\(prestigesLeft) more prestiges to discover a new miner.")
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                } else if let previous = miner.previous {
                    Text("Buy a \(previous.name) to reveal")
                        .font(.subheadline)
                        .foregroundStyle(.subtext)
                }
            }
            Spacer(minLength: 0)
        }
        .rowCard()
    }
}

struct UpgradeRow: View {
    let upgrade: UpgradeID
    /// What it costs in this game.
    let price: Double
    let canAfford: Bool
    /// What it adds, worked out for this game: "+12% income · pays for itself in 4m".
    var gain: String? = nil
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var purchases = 0
    @State private var refusals = 0

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: upgrade.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(upgrade.category.color)
                .frame(width: 52, height: 52)
                .background(upgrade.category.color.opacity(0.15), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(upgrade.name)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(upgrade.summary)
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                    .fixedSize(horizontal: false, vertical: true)
                if let gain {
                    Text(gain)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.accent)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                if store.buy(upgrade) { purchases += 1 } else { refusals += 1 }
            } label: {
                Text(CoinFormat.cost(price))
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .frame(minWidth: 72)
            }
            .priceButtonStyle(canAfford: canAfford, tint: Theme.accent)
            .fixedSize()
            .sensoryFeedback(.success, trigger: purchases) { _, _ in haptics }
            .sensoryFeedback(.warning, trigger: refusals) { _, _ in haptics }
            .accessibilityLabel("Buy \(upgrade.name) for \(CoinFormat.cost(price)) coins")
        }
        .rowCard()
    }
}

/// What a power-up's button buys: how many levels, their price in all, and whether there are coins
/// for them.
struct LevelOffer: Equatable {
    let count: Int
    let price: Double
    let canAfford: Bool
}

/// The Offline Mining power-up, laid out like the combo power-ups: a header with its level and
/// price, what it does, the milestones from 30 minutes to three days, then the time away it pays
/// for now and after the levels on offer.
struct OfflineMiningRow: View {
    let level: Int
    let offer: LevelOffer?
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var purchases = 0
    @State private var refusals = 0

    var body: some View {
        let cap = GameState.offlineCap(level: level)
        let nextCap = GameState.offlineCap(level: level + (offer?.count ?? 1))
        VStack(alignment: .leading, spacing: 10) {
            PowerUpHeader(title: "Offline Mining", subtitle: "Level \(level) of \(Tuning.offlineMiningMaxLevel)") {
                Image(systemName: "moon.zzz.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.indigo)
                    .frame(width: 46, height: 46)
                    .background(Color.indigo.opacity(0.15), in: .circle)
            } action: {
                if let offer {
                    PowerUpPriceButton(offer: offer, name: String(localized: "Offline Mining")) {
                        if store.buyOfflineMining(levels: offer.count) { purchases += 1 } else { refusals += 1 }
                    }
                } else {
                    MaxedBadge()
                }
            }
            Text("Your miners earn for longer while the app is closed.")
                .font(.subheadline)
                .foregroundStyle(.subtext)
                .fixedSize(horizontal: false, vertical: true)
            OfflineMilestoneTrack(level: level)
            NowAndNext(title: "Time away paid", now: CoinFormat.timeLimit(max(cap, Tuning.baseAwayTime)),
                       next: offer != nil ? CoinFormat.timeLimit(nextCap) : nil, color: .indigo)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rowCard()
        .sensoryFeedback(.success, trigger: purchases) { _, _ in haptics }
        .sensoryFeedback(.warning, trigger: refusals) { _, _ in haptics }
    }
}

/// The offline milestones as stops on a line that fills as levels are bought, each with the time it
/// covers and what it multiplies, then a line on the next one: what it brings, and when it comes for
/// free.
private struct OfflineMilestoneTrack: View {
    let level: Int
    @Environment(GameStore.self) private var store

    var body: some View {
        let game = store.game
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(OfflineMilestone.allCases) { milestone in
                    stop(milestone, in: game)
                }
            }
            if let next = game.nextOfflineMilestone {
                Text(caption(next, in: game))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.indigo)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// One stop: the line up to it, its marker, and what it stands for.
    private func stop(_ milestone: OfflineMilestone, in game: GameState) -> some View {
        let isReached = game.isReached(milestone)
        return VStack(spacing: 4) {
            ZStack {
                Capsule()
                    .fill(Color.indigo.opacity(0.2))
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule()
                                .fill(Color.indigo.gradient)
                                .frame(width: proxy.size.width * progress(to: milestone))
                        }
                    }
                    .frame(height: 6)
                Image(systemName: isReached ? "checkmark" : "moon.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isReached ? Color.white : Color.indigo)
                    .frame(width: 24, height: 24)
                    .background(isReached ? AnyShapeStyle(Color.indigo.gradient) : AnyShapeStyle(.background), in: .circle)
                    .overlay { Circle().strokeBorder(.indigo, lineWidth: 1.5) }
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            VStack(spacing: 0) {
                Text(CoinFormat.timeLimit(milestone.limit))
                    .font(.footnote.weight(.bold).monospacedDigit())
                Text(CoinFormat.multiplier(milestone.bonus))
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.subtext)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(milestone.name), \(CoinFormat.timeLimit(milestone.limit)): time away pays \(CoinFormat.multiplier(milestone.bonus))")
        .accessibilityValue(isReached ? "Reached" : "Not reached yet")
    }

    /// How far the levels bought have come from the milestone before to this one.
    private func progress(to milestone: OfflineMilestone) -> CGFloat {
        let end = GameState.offlineLevel(of: milestone)
        let start = milestone.index > 0 ? GameState.offlineLevel(of: OfflineMilestone.allCases[milestone.index - 1]) : 0
        return CGFloat(min(max(Double(level - start) / Double(max(1, end - start)), 0), 1))
    }

    /// "2h: time away pays ×2, free in 4 days".
    private func caption(_ next: OfflineMilestone, in game: GameState) -> String {
        let bonus = "\(CoinFormat.timeLimit(next.limit)): time away pays \(CoinFormat.multiplier(next.bonus))"
        guard let date = game.freeDate(of: next) else { return bonus }
        let days = Int((date.timeIntervalSince(game.lastUpdate) / 86_400).rounded(.up))
        return days <= 1 ? "\(bonus), free within a day" : "\(bonus), free in \(days) days"
    }
}

/// A power-up: a header with its name, level and price, what it does, one bar from its first value
/// to its last ("×2 ... ×13", "5% ... 100%"), then what it gives now and at the next level. A
/// prestige takes it part of the way back, unless HODL keeps it.
struct PowerUpRow: View {
    let powerUp: PowerUpID
    let level: Int
    let offer: LevelOffer?
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var purchases = 0
    @State private var refusals = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PowerUpHeader(title: powerUp.name, subtitle: "Level \(level) of \(powerUp.maxLevel)") {
                Image(systemName: powerUp.symbol)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(powerUp.color.gradient, in: .circle)
            } action: {
                if let offer {
                    PowerUpPriceButton(offer: offer, name: powerUp.name) {
                        if store.buyPowerUp(powerUp, levels: offer.count) { purchases += 1 } else { refusals += 1 }
                    }
                } else {
                    MaxedBadge()
                }
            }
            Text(powerUp.summary)
                .font(.subheadline)
                .foregroundStyle(.subtext)
                .fixedSize(horizontal: false, vertical: true)
            // One bar from the first value to the last, filled in proportion to the value now.
            RangeBar(title: powerUp.valueName, value: powerUp.amount(atLevel: level),
                     range: powerUp.amount(atLevel: 0)...powerUp.amount(atLevel: powerUp.maxLevel),
                     format: powerUp.valueText, color: powerUp.color)
            NowAndNext(title: powerUp.valueName, now: powerUp.value(atLevel: level),
                       next: offer.map { powerUp.value(atLevel: level + $0.count) }, color: powerUp.color)
            // What the offline milestone reached makes of it.
            if powerUp == .offlineEfficiency, store.game.offlineBonus > 1 {
                Text("\(CoinFormat.multiplier(store.game.offlineBonus)) from Offline Mining: \(CoinFormat.percent(store.game.awayShare)) paid")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(powerUp.color)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rowCard()
        .sensoryFeedback(.success, trigger: purchases) { _, _ in haptics }
        .sensoryFeedback(.warning, trigger: refusals) { _, _ in haptics }
        .accessibilityElement(children: .contain)
    }
}

/// The top line of a power-up card: its icon, its name with a line under it, and the buy button (or
/// Max) at the far end, so the details below get the card's whole width.
private struct PowerUpHeader<Icon: View, Action: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let icon: Icon
    @ViewBuilder let action: Action

    var body: some View {
        HStack(spacing: 12) {
            icon
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(subtitle)
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.subtext)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            action
        }
    }
}

/// The price of a power-up's next level, or levels, as a button: filled when it's affordable.
private struct PowerUpPriceButton: View {
    let offer: LevelOffer
    /// The power-up's name, for VoiceOver.
    let name: String
    let buy: () -> Void

    var body: some View {
        Button(action: buy) {
            VStack(spacing: 0) {
                if offer.count > 1 {
                    Text("+\(offer.count) levels")
                        .font(.caption.weight(.semibold).monospacedDigit())
                }
                Text(CoinFormat.cost(offer.price))
                    .font(.subheadline.weight(.bold).monospacedDigit())
            }
            .frame(minWidth: 64)
        }
        .priceButtonStyle(canAfford: offer.canAfford, tint: Theme.accent)
        .fixedSize()
        .accessibilityLabel("Buy \(offer.count) \(offer.count == 1 ? "level" : "levels") of \(name) for \(CoinFormat.cost(offer.price)) coins")
    }
}

/// What a power-up gives now and at its next level, side by side under what it measures:
/// "BIGGEST COMBO  Now ×3.5 → Next ×4". Without a next level, only now.
private struct NowAndNext: View {
    let title: String
    let now: String
    let next: String?
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.subtext)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                value("Now", now, color: .primary)
                if let next {
                    Image(systemName: "arrow.right")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.subtext)
                        .accessibilityHidden(true)
                    value("Next", next, color: color)
                }
                Spacer(minLength: 0)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.08), in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private func value(_ label: LocalizedStringKey, _ text: String, color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.subtext)
            Text(text)
                .font(.headline.monospacedDigit())
                .foregroundStyle(color)
        }
    }
}

/// Shown instead of a price once a power-up is at its last level.
private struct MaxedBadge: View {
    var body: some View {
        Label("Max", systemImage: "checkmark.circle.fill")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.green)
    }
}

/// How far a power-up has come as one bar across the card, filled in proportion from its lowest
/// value to its highest, with both written under its ends: "6m ... 3d", "5% ... 100%".
struct RangeBar: View {
    let title: String
    let value: Double
    let range: ClosedRange<Double>
    let format: (Double) -> String
    let color: Color

    var body: some View {
        let span = range.upperBound - range.lowerBound
        let fraction = span > 0 ? min(max((value - range.lowerBound) / span, 0), 1) : 1
        VStack(spacing: 5) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(color.opacity(0.2))
                    // Never thinner than its height once it has started, so the first step shows.
                    Capsule()
                        .fill(color.gradient)
                        .frame(width: fraction > 0 ? max(proxy.size.height, proxy.size.width * fraction) : 0)
                }
            }
            .frame(height: 8)
            HStack {
                Text(format(range.lowerBound))
                Spacer(minLength: 8)
                Text(format(range.upperBound))
            }
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(.subtext)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(format(value)), from \(format(range.lowerBound)) up to \(format(range.upperBound))")
    }
}

extension PowerUpID {
    var color: Color {
        switch self {
        case .comboBooster: Color(red: 0.95, green: 0.30, blue: 0.10)
        case .quickCombos: Color(red: 0.05, green: 0.62, blue: 0.62)
        case .comboKeeper: Color(red: 0.18, green: 0.48, blue: 0.95)
        case .offlineEfficiency: Color(red: 0.36, green: 0.34, blue: 0.84)
        case .tapBooster: Color(red: 0.78, green: 0.46, blue: 0.02)
        case .airdropMagnet: Color(red: 0.80, green: 0.22, blue: 0.62)
        case .bullRunBooster: Color(red: 0.10, green: 0.62, blue: 0.30)
        }
    }
}

extension UpgradeCategory {
    var color: Color {
        switch self {
        case .tapping: Theme.bitcoin
        case .production: .blue
        case .steps: .green
        case .miniGames: .purple
        }
    }
}
