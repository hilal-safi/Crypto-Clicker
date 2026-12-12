import SwiftUI
import CryptoClickerKit

/// Where the prestige box is on the Mine page, for its pop-up to point at.
struct PrestigeBadgeAnchor: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = nextValue() ?? value
    }
}

/// The prestige pop-up, drawn over the Mine page just above the prestige box and pointing down at
/// it, like the steps card's: a tap on it or anywhere else puts it away.
struct PrestigeInfoLayer: View {
    let anchor: Anchor<CGRect>?
    @Environment(GameStore.self) private var store

    var body: some View {
        GeometryReader { proxy in
            if store.showsPrestigeInfo, let anchor {
                let box = proxy[anchor]
                let width = min(360, proxy.size.width - 32)
                let left = min(max(16, box.midX - width / 2), max(16, proxy.size.width - width - 16))
                ZStack(alignment: .topLeading) {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture(perform: close)
                        .accessibilityHidden(true)
                    // Its bottom just above the box, however tall the text makes it.
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        PrestigeInfoBubble(arrowX: box.midX - left, close: close)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(width: width, height: max(0, box.minY - 4), alignment: .bottom)
                    .offset(x: left)
                    .transition(.scale(scale: 0.85, anchor: UnitPoint(x: (box.midX - left) / width, y: 1))
                        .combined(with: .opacity))
                }
            }
        }
    }

    private func close() {
        withAnimation(.snappy(duration: 0.2)) { store.showsPrestigeInfo = false }
    }
}

/// What the prestige points do: the production they add, what a prestige now would bring and when
/// the Shop suggests one, and the perks they buy.
private struct PrestigeInfoBubble: View {
    let arrowX: CGFloat
    let close: () -> Void
    @Environment(GameStore.self) private var store

    var body: some View {
        let game = store.game
        let points = game.prestigePoints
        let prestiges = game.stats.prestiges
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                Text("Prestige points")
                    .font(.headline)
                Spacer(minLength: 0)
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.subtext)
                    .accessibilityHidden(true)
            }
            Text("\(CoinFormat.grouped(points)) \(points == 1 ? "point" : "points"): production \(CoinFormat.multiplier(game.prestigeBonus))")
                .font(.title3.bold().monospacedDigit())
                .foregroundStyle(Theme.accent)
            Text("From \(CoinFormat.grouped(prestiges)) \(prestiges == 1 ? "prestige" : "prestiges"). Points add production for good: \(CoinFormat.percent(Tuning.productionPerPrestigePoint)) each for the first \(CoinFormat.grouped(Int(Tuning.prestigeFullPoints))), then more slowly, with their square root. Spending them on perks doesn't take any away.")
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
            Text(nextPrestige(game))
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if let run = game.runDifficulty, run != .normal {
                Label("\(run.name) run: points \(CoinFormat.multiplier(game.runPrestigeMultiplier))", systemImage: "gauge.with.dots.needle.50percent")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(run == .hard ? .red : .green)
            }
            Text(nextPerk(game))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.subtext)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 12 + Callout.arrow.height)
        .background {
            Callout(arrowX: arrowX, pointsDown: true)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
        }
        .overlay { Callout(arrowX: arrowX, pointsDown: true).stroke(.primary.opacity(0.12), lineWidth: 1) }
        .contentShape(Callout(arrowX: arrowX, pointsDown: true))
        .onTapGesture(perform: close)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(named: "Close", close)
    }

    /// What a prestige now would bring, and when the Shop suggests one.
    private func nextPrestige(_ game: GameState) -> String {
        let claimable = game.claimablePrestigePoints
        guard claimable > 0 else {
            return "Your next point comes at \(CoinFormat.short(game.nextPrestigePointAt)) coins mined in all."
        }
        let ready = "A prestige now earns +\(CoinFormat.grouped(claimable)) \(claimable == 1 ? "point" : "points"): your next run mines \(CoinFormat.multiplier(game.prestigeSpeedUp)) as fast."
        if game.isPrestigeRecommended {
            return ready + " The Shop suggests it now, on its Prestige card."
        }
        let wanted = game.prestigePointsToRecommend
        return ready + " The Shop suggests waiting for \(CoinFormat.multiplier(game.recommendedPrestigeSpeedUp)) (+\(CoinFormat.grouped(wanted)) points)."
    }

    /// The cheapest perk not owned yet, and whether the points to spend cover it.
    private func nextPerk(_ game: GameState) -> String {
        let available = game.availablePrestigePoints
        let next = PerkID.allCases.filter { !game.hasPerk($0) && game.isPerkAvailable($0) }.min { $0.cost < $1.cost }
        guard let next else {
            return game.perks.count == PerkID.allCases.count
                ? "Every perk is yours." : "\(CoinFormat.grouped(available)) points to spend on perks."
        }
        let cost = "\(CoinFormat.grouped(next.cost)) \(next.cost == 1 ? "point" : "points")"
        return available >= next.cost
            ? "\(CoinFormat.grouped(available)) points to spend: \(next.name) costs \(cost). Perks are on the Prestige card."
            : "Next perk: \(next.name), \(cost) (\(CoinFormat.grouped(available)) to spend)."
    }
}
