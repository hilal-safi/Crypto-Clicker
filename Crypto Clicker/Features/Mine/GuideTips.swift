import SwiftUI
import CryptoClickerKit

/// Tips for a new player, one at a time, each shown when the game reaches the moment it's about.
/// A tip goes away once it no longer applies, or for good when the player closes it.
enum GuideTip: String, CaseIterable {
    case tapCoin, buyMiner, milestone, combo, offlineMining, nextTier, howToPlay, daily, tokens, firstPoint, prestige

    var icon: String {
        switch self {
        case .tapCoin: "👆"
        case .buyMiner: "💻"
        case .milestone: "🏁"
        case .combo: "🔥"
        case .offlineMining: "🌙"
        case .nextTier: "🚀"
        case .howToPlay: "📖"
        case .daily: "🎁"
        case .tokens: "🪙"
        case .firstPoint: "✨"
        case .prestige: "🌟"
        }
    }

    func text(in game: GameState) -> String {
        switch self {
        case .nextTier:
            let miner = Self.nextTier(in: game) ?? .desktop
            return "You can afford \(miner.article) \(miner.name), a big step up."
        case .milestone:
            return game.claimableStarterMilestones.count > 1
                ? "Milestones reached! Claim your rewards." : "Milestone reached! Claim your reward."
        case .firstPoint:
            let points = CoinFormat.grouped(game.prestigePointsToRecommend)
            return "Your first prestige point! Wait for \(points) before you prestige."
        default:
            return text
        }
    }

    private var text: String {
        switch self {
        case .nextTier, .milestone: ""
        case .tapCoin: "Tap the coin to mine."
        case .buyMiner: "Buy a Chromebook: it mines for you."
        case .combo: "Tap fast to build a combo, up to ×2."
        case .offlineMining: "Offline Mining keeps your miners earning after you leave."
        case .howToPlay: "How to Play is in Settings."
        case .daily: "Your daily reward is ready."
        case .tokens: "Casino games are played with tokens from the Shop."
        case .firstPoint: ""
        case .prestige: "A prestige now would speed you up a lot."
        }
    }

    /// The button that takes the player there, if the tip has one.
    var actionTitle: String? {
        switch self {
        case .tapCoin, .combo: nil
        case .buyMiner, .nextTier: "Shop"
        case .milestone: "Goals"
        case .offlineMining: "Get It"
        case .howToPlay: "Open"
        case .daily: "Daily"
        case .tokens: "Tokens"
        case .firstPoint: "Details"
        case .prestige: "Prestige"
        }
    }

    /// Whether the tip is about what's happening in the game right now.
    func applies(to game: GameState, dailyRewardReady: Bool) -> Bool {
        switch self {
        case .tapCoin:
            game.stats.taps < 15 && game.totalMiners == 0 && game.stats.prestiges == 0
        case .buyMiner:
            game.totalMiners == 0 && game.stats.prestiges == 0 && game.coins >= game.price(of: .chromebook, quantity: 1)
        case .milestone:
            !game.claimableStarterMilestones.isEmpty
        case .combo:
            game.stats.bestCombo < 10 && game.stats.taps >= 60
        case .offlineMining:
            game.offlineMiningLevel == 0 && game.totalMiners >= 3 && game.offlineMiningPrice.map { game.coins >= $0 } == true
        case .nextTier:
            game.stats.prestiges == 0 && Self.nextTier(in: game).map { game.coins >= game.price(of: $0, quantity: 1) } == true
        case .howToPlay:
            // Once the first miners are working, for the rest of the first run's opening.
            (2...15).contains(game.totalMiners) && game.stats.prestiges == 0
        case .daily:
            dailyRewardReady && game.stats.longestStreak == 0 && game.totalMiners > 0
        case .tokens:
            // Once a casino game is open, until the first token is bought.
            game.unlockedGames.contains { $0.isCasino } && game.stats.totalTokensBought == 0
        case .firstPoint:
            game.stats.prestiges == 0 && game.claimablePrestigePoints > 0 && !game.isPrestigeRecommended
        case .prestige:
            game.stats.prestiges == 0 && game.isPrestigeRecommended
        }
    }
}

extension GuideTip {
    /// What closing the tip records. Closing the milestone tip covers the ones ready now, so it's
    /// back for the next one; every other tip closes for good.
    func closingKeys(in game: GameState) -> [String] {
        guard self == .milestone else { return [rawValue] }
        return game.claimableStarterMilestones.map { "\(rawValue).\($0.rawValue)" }
    }

    /// The first of the early tiers (Desktop to Data Center) not owned yet, once it shows in the Shop.
    static func nextTier(in game: GameState) -> MinerID? {
        MinerID.allCases.prefix(5).dropFirst().first { game.isRevealed($0) && game.owned($0) == 0 }
    }
}

/// The first tip that applies and hasn't been closed, in a small card on the Mine tab.
struct GuideTipCard: View {
    let openShop: () -> Void
    let openPowerUps: () -> Void
    let openTokens: () -> Void
    let openDaily: () -> Void
    let openHowToPlay: () -> Void
    let openGoal: (Goal.Kind) -> Void
    /// Opens Trophies › Goals.
    let openGoalsPage: () -> Void
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.dismissedTipsKey) private var dismissed = ""
    @AppStorage(Preferences.howToPlaySeenKey) private var seenHowToPlay = false

    var body: some View {
        let game = store.game
        let closed = Set(dismissed.split(separator: ",").map(String.init) + (seenHowToPlay ? [GuideTip.howToPlay.rawValue] : []))
        let tip = GuideTip.allCases.first {
            $0.applies(to: game, dailyRewardReady: store.isDailyRewardReady)
                && !closed.isSuperset(of: $0.closingKeys(in: game))
        }
        Group {
            if let tip {
                HStack(spacing: 12) {
                    Text(tip.icon)
                        .font(.title2)
                        .accessibilityHidden(true)
                    Text(tip.text(in: store.game))
                        .font(.subheadline.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let title = tip.actionTitle {
                        Button(title) { act(on: tip) }
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.accent)
                            .font(.subheadline.weight(.bold))
                    }
                    Button("Close tip", systemImage: "xmark") { close(tip) }
                        .labelStyle(.iconOnly)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.subtext)
                        .frame(width: 30, height: 30)
                        .contentShape(.rect)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: .rect(cornerRadius: 20))
                .id(tip)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.smooth, value: tip)
    }

    private func act(on tip: GuideTip) {
        switch tip {
        case .buyMiner, .nextTier: openShop()
        case .prestige, .firstPoint: openGoal(.prestige)
        case .offlineMining: openPowerUps()
        case .tokens: openTokens()
        case .daily: openDaily()
        case .howToPlay: openHowToPlay()
        case .milestone: openGoalsPage()
        case .tapCoin, .combo: break
        }
    }

    private func close(_ tip: GuideTip) {
        var closed = dismissed.split(separator: ",").map(String.init)
        closed.append(contentsOf: tip.closingKeys(in: store.game))
        withAnimation(.smooth) { dismissed = closed.joined(separator: ",") }
    }
}
