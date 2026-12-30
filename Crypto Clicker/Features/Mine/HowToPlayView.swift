import SwiftUI
import CryptoClickerKit

/// A guide to every system in the game, grouped by what it's for, then the full rules of each
/// mini-game. Each topic is one line saying what it is and a few short points, so the page reads
/// at a glance. Opened from Settings, so it's a page in Settings' navigation rather than a sheet.
struct HowToPlayView: View {
    @AppStorage(Preferences.howToPlaySeenKey) private var seen = false

    var body: some View {
        List {
            Section {
                Text("Mine coins and build a mining empire, even while you're away.")
                    .font(.headline)
            }
            ForEach(HowToChapter.all) { chapter in
                Section(chapter.title) {
                    ForEach(chapter.topics) { topic in
                        HowToTopicRow(topic: topic)
                    }
                }
            }
            Section {
                ForEach(MiniGame.byPrice) { game in
                    NavigationLink {
                        GameRulesPage(game: game)
                    } label: {
                        HStack(spacing: 12) {
                            Text(game.icon)
                                .font(.title3)
                                .frame(width: 30)
                                .accessibilityHidden(true)
                            Text(game.name)
                        }
                    }
                }
            } header: {
                Text("Game Rules")
            } footer: {
                SettingsNote("Every game, locked or not.")
            }
        }
        .navigationTitle("How to Play")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { seen = true }
    }
}

/// One topic: its name, a line saying what it is, and the details as short points.
private struct HowToTopic: Identifiable {
    let icon: String
    let title: String
    let summary: String
    let points: [String]
    var id: String { title }

    init(_ icon: String, _ title: String, _ summary: String, _ points: [String] = []) {
        self.icon = icon
        self.title = title
        self.summary = summary
        self.points = points
    }
}

/// Topics under one heading.
private struct HowToChapter: Identifiable {
    let title: String
    let topics: [HowToTopic]
    var id: String { title }

    static let all = [mining, rewards, games, progress, beyondTheApp]

    /// The days after which offline milestones come for free: "5, 10 and 20".
    private static let freeDays = Tuning.offlineMilestoneFreeDays.map { "\($0)" }.formatted(.list(type: .and))

    private static let mining = HowToChapter(title: "Mining", topics: [
        HowToTopic("hand.tap.fill", "Tap to mine", "Tap the coin to earn coins.", [
            "Or hold it to mine slowly, without a combo.",
            "Tap your balance to see every digit.",
            "Tap the rates under it to see where your coins come from.",
        ]),
        HowToTopic("flame.fill", "Combos", "Tap fast and each tap earns more.", [
            "About 45 quick taps make ×2. Pause and the combo starts over.",
            "Combo Booster makes the biggest combo bigger, up to ×15.",
            "Quick Combos builds it faster, and Combo Keeper gives you longer between taps.",
        ]),
        HowToTopic("cpu", "Miners", "They earn coins every second.", [
            "Each one costs 15% more than the last, so the next tier soon becomes the better buy.",
            "Best value in the Shop marks the best buy.",
        ]),
        HowToTopic("arrow.up.right.circle.fill", "Milestones and Mk upgrades", "Own more of a miner and each one mines more.", [
            "Every 25 owned doubles it (every 50 from 250, every 100 from 1,000).",
            "Each Mk upgrade triples it. The first comes at 20 owned.",
            "Legacy: own 100 of a miner and those four or more tiers older earn ×5.",
        ]),
        HowToTopic("sparkles", "Upgrades", "One-time boosts for production, taps, steps and games."),
        HowToTopic("moon.zzz.fill", "Offline Mining", "Your miners earn while the app is closed.", [
            "You start with \(CoinFormat.duration(Tuning.baseAwayTime)) at 5% of your income.",
            "Offline Mining adds time, up to three days. Offline Efficiency adds income.",
            "30 minutes, 2 hours and 8 hours each raise what it pays for good. They come free after \(freeDays) days.",
        ]),
    ])

    private static var rewards: HowToChapter { HowToChapter(title: "Rewards", topics: [
        HowToTopic("shippingbox.fill", "Airdrops", "Tap one as it falls to catch it.", [
            "They start at \(CoinFormat.grouped(Int(Tuning.airdropUnlockCoins))) coins mined, then come every few minutes.",
            "They hold coins, or a Bull Run: production ×7 for a minute.",
            "Coming back after \(CoinFormat.duration(Tuning.returnBullRuns[0].away)) or more starts a Bull Run too.",
            "A whale pays up to an hour of income.",
        ]),
        HowToTopic("timer", "Active bonus", "Stay in the app and mine faster.", [
            Tuning.activeBonuses.map { "+\(CoinFormat.percent($0.bonus)) after \(CoinFormat.duration($0.after))" }.joined(separator: ", ") + ".",
            "A break of up to \(CoinFormat.duration(Tuning.activePause)) doesn't end it.",
        ]),
        HowToTopic("gift.fill", "Daily rewards and quests", "From your second day, in Trophies › Daily.", [
            "Claim every day to build a streak. Day 7 pays an hour of income.",
            "Three new quests and a challenge arrive each day.",
        ]),
        HowToTopic("figure.walk", "Steps", "After \(CoinFormat.grouped(Tuning.stepsUnlockTaps)) taps and a \(Tuning.stepsUnlockMiner.name), your steps earn coins.", [
            "They pay as you walk. Your first day's are paid the next day.",
        ]),
        HowToTopic("trophy.fill", "Achievements", "Every star adds 1% to production.", [
            "Stars also unlock looks in Settings › Looks.",
        ]),
    ]) }

    private static var games: HowToChapter { HowToChapter(title: "Tokens and Games", topics: [
        HowToTopic("chart.line.uptrend.xyaxis", "Tokens", "Buy and sell them in Shop › Tokens.", [
            "Prices are simulated. No real money is involved.",
            "They move every five minutes. Selling costs a 10% fee, except Tether.",
            "Tokens reset when you prestige.",
        ]),
        HowToTopic("gamecontroller.fill", "Arcade", "Points pay coins, and more for a new best.", [
            "Playing raises your Arcade Rank, which unlocks looks for the games.",
            "Star a game to keep it at the top.",
            "Swipe in from the left edge to leave a game.",
        ]),
        HowToTopic("suit.spade.fill", "Casino", "Bet your tokens. Wins pay tokens and coins.", [
            "Most games have a Practice mode with free chips.",
        ]),
    ]) }

    private static let progress = HowToChapter(title: "Progress", topics: [
        HowToTopic("flag.fill", "Goals", "Trophies › Goals shows what to aim for next.", [
            "The flag on the Mine tab fills as the closest one nears.",
            "Small milestones pay \(Int(Tuning.smallGoalSeconds)) seconds of income, large ones \(Int(Tuning.largeGoalSeconds)).",
            "Starter milestones pay more, and wait there to be claimed.",
        ]),
        HowToTopic("rosette", "Prestige and perks", "After 10 billion coins mined in all, start over for prestige points.", [
            "Points add production for good and buy perks.",
            "The Shop shows when a prestige is worth it.",
            "Coins, tokens, miners and upgrades reset, and power-ups drop back. Some perks let you keep them.",
            "Later prestiges reveal new miners.",
            "Hard earns 50% more points, and Easy half.",
        ]),
        HowToTopic("chart.bar.xaxis", "Statistics", "Settings › Statistics keeps every record."),
    ])

    private static let beyondTheApp = HowToChapter(title: "Beyond the App", topics: [
        HowToTopic("applewatch", "Apple Watch", "Tap to mine from your wrist."),
        HowToTopic("rectangle.stack.fill", "Widgets and the Lock Screen", "Watch your balance grow without opening the game.", [
            "Add the Balance widget, or turn the Live Activity on or off in Settings.",
        ]),
        HowToTopic("mic.fill", "Siri", "Ask \u{201C}How many coins do I have in Crypto Clicker?\u{201D}"),
        HowToTopic("clock.arrow.circlepath", "Backup", "Your game is backed up every 10 minutes and when you leave.", [
            "To move to a new iPhone, pick a backup folder in Settings › Backup and Save Files.",
        ]),
    ])
}

/// A topic: its icon and name, the line saying what it is, then its points.
private struct HowToTopicRow: View {
    let topic: HowToTopic

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: topic.icon)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 28)
                .padding(.top, 1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(topic.title)
                        .font(.headline)
                    Text(topic.summary)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !topic.points.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(topic.points, id: \.self) { point in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("•")
                                    .font(.subheadline.weight(.heavy))
                                    .foregroundStyle(Theme.accent)
                                    .accessibilityHidden(true)
                                Text(point)
                                    .font(.subheadline)
                                    .foregroundStyle(.subtext)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
