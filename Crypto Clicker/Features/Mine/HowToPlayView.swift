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
                Text("Mine coins, build a mining empire and keep it growing, even while you're away.")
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
                SettingsNote("The full rules for every game, locked or not. Each game also has a How to Play button of its own.")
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

    private static let mining = HowToChapter(title: "Mining", topics: [
        HowToTopic("hand.tap.fill", "Tap to mine", "Tap the coin to earn coins.", [
            "Tapping upgrades add a share of a second's production to every tap, up to a whole second's worth.",
            "Tap your balance to switch between 12.3K and 12,345 (Settings and the Income page have the same switch).",
            "Tap the rates under it, or the balance bar on the other tabs, to see where every coin comes from.",
        ]),
        HowToTopic("flame.fill", "Combos", "Tap quickly and each tap earns more.", [
            "Every four or five quick taps add ×0.1, so about 45 make ×2.",
            "Pause for more than about half a second (longer with Combo Keeper) and the combo starts over.",
            "The flame under the coin shows your biggest combo.",
        ]),
        HowToTopic("bolt.fill", "Combo power-ups", "Bought in levels in Shop › Power-ups. A prestige halves them, unless you have the HODL perk.", [
            "Combo Booster: the biggest combo grows ×0.5 a level up to ×5, then ×1 a level up to ×15 (16 levels).",
            "Quick Combos: each ×0.1 comes 50% faster a level, up to 6 times as fast (10 levels).",
            "Combo Keeper: a combo waits 0.2 seconds longer for your next tap a level, from 0.6 up to 3 seconds (12 levels).",
            "The Combo Master perk doubles that speed and lifts the biggest combo to at least ×3.",
        ]),
        HowToTopic("cpu", "Miners", "Miners earn coins every second while the app is open.", [
            "A Chromebook mines a coin every four seconds, and each tier after mines several times more.",
            "Each unit costs 15% more than the last, so the next tier soon becomes the better buy. The first three GPU Rigs and Servers cost less, to bring them sooner.",
            "In the Shop, each miner shows what one more adds, and Best value marks the best buy. Tap a miner's icon for its share of your income and how soon one more pays for itself.",
            "Your first of each tier, and every milestone, gets a celebration that shows how much faster you now mine.",
            "Once the list is long, the shortcuts at the top of the Shop jump to Miners, Power-ups, Upgrades and Prestige.",
        ]),
        HowToTopic("arrow.up.right.circle.fill", "Milestones and Mk upgrades", "The more of a miner you own, the more each one mines.", [
            "Owning every 25 of a miner up to 250, every 50 up to 1,000 and every 100 after that doubles its output each time.",
            "At 20, 50, 80, 100, 150, 200, 300, 400 and 500 owned, a Mk upgrade (Mk II to Mk X) appears in the Shop.",
            "Each Mk upgrade triples that miner for the rest of the run.",
            "Legacy, late in the game: each miner you own 100 of makes every miner four or more tiers older earn ×5, up to ×5 nine times.",
        ]),
        HowToTopic("sparkles", "Upgrades", "One-time purchases in the Shop.", [
            "Multiply production and power up taps.",
            "Add automatic taps, each worth 7% of a tap (14% with the Auto Clicker Pro perk).",
            "Boost steps and mini-games.",
            "Each shows what it adds to your income, and how soon it pays for itself, or to each tap.",
        ]),
        HowToTopic("moon.zzz.fill", "Offline Mining", "Keeps your miners earning while the app is closed.", [
            "Without it, miners stop a minute after you leave.",
            "You start with five minutes of time away. Each level adds a minute up to 10 minutes, 2 minutes up to 20, 5 minutes up to 6 hours, 15 minutes up to a day, then half an hour, and the last an hour, up to three days. Every level costs more than the last.",
            "Time away pays 5% of your income. Offline Efficiency, also in Power-ups, adds 1% for each of its 95 levels, up to all of it.",
            "A prestige takes Offline Mining back to 20 minutes and Offline Efficiency to 20%, unless you have the HODL perk.",
        ]),
    ])

    private static var rewards: HowToChapter { HowToChapter(title: "Rewards", topics: [
        HowToTopic("shippingbox.fill", "Airdrops", "Once you've mined \(CoinFormat.grouped(Int(Tuning.airdropUnlockCoins))) coins, an airdrop falls every few minutes: tap it to catch it.", [
            "It holds a pile of coins, or a Bull Run that multiplies production by 7 for a minute.",
            "Late in the game, Airdrop Magnet (Shop › Power-ups) makes coin and whale airdrops pay up to twice as much, and Bull Run Booster raises a Bull Run up to ×12.",
            "Now and then a whale swims by instead: up to an hour of income at once.",
            "Early in a run, a whale pays at most what the run has mined so far.",
        ]),
        HowToTopic("gift.fill", "Daily rewards and quests", "From your second day, in Trophies › Daily.", [
            "Claim a reward every day to build a streak: day 7 pays an hour of income.",
            "Three new quests arrive each day.",
            "Coin rewards grow with your income: up to three times over the day, and up to twice once a quest is finished but not yet claimed.",
        ]),
        HowToTopic("target", "Daily challenge", "From your second day, a challenge a day in one of your games.", [
            "A \(MiniGame.tetris.name) score, a \(MiniGame.merge2048.name) miner, a Pump and Dump run, a Token Swap score, invaders shot, good casino hands, or points in three arcade games.",
            "Each pays 15 minutes of income, and five in a week (Monday to Sunday) pay two hours more.",
            "On Block Day, \(MiniGame.tetris.name) deals everyone the same pieces.",
        ]),
        HowToTopic("figure.walk", "Steps", "After \(CoinFormat.grouped(Tuning.stepsUnlockTaps)) taps, your steps turn into coins.", [
            "Steps are paid as you walk, and count toward quests and achievements.",
            "Your first day's steps are paid the next day, a coin each, so walking can't skip the opening.",
            "Every step, on iPhone or Apple Watch, is paid once, and steps grow more valuable as your income grows. The step boosters in the Shop multiply them, the biggest late in a run.",
        ]),
        HowToTopic("trophy.fill", "Achievements", "Bronze, silver, gold and mythic stars, in Trophies.", [
            "Every star adds 1% to production for good.",
            "They're in collections (Mining, Fleet, Arcade, Casino, Market, Daily and Prestige), each showing how many of its stars you have.",
            "Hard Hat and Scam Buster are badges for clearing levels of Hash Smash and waves of Scam Invaders in one game on Hard.",
            "Stars unlock looks in Settings › Looks: coin finishes and rims, tap effects, tap numbers and rain for the Mine tab, and backgrounds, which Mine, Shop, Arcade, Trophies and Settings each pick for themselves.",
        ]),
    ]) }

    private static var games: HowToChapter { HowToChapter(title: "Tokens and Games", topics: [
        HowToTopic("chart.line.uptrend.xyaxis", "Tokens", "Buy and sell crypto in Shop › Tokens.", [
            "The tokens and their prices are simulated by the game: they aren't real cryptocurrency prices, and no real money is involved.",
            "Prices drift every five minutes, usually a few percent a day, and news nudges them.",
            "Tether is a stablecoin: it barely moves, so it's a calm place to keep tokens.",
            "Bet tokens at the casino, or sell them later: selling costs a 10% fee. Before you sell, each token shows the fee, the coins you'd get, and how that compares with what you paid for the ones you hold.",
            "The wallet shows what your tokens cost against what they're worth now, and Recent Trades lists your latest 50 trades. Selling for more than you paid earns Buy Low, Sell High.",
            "Pick ×1, ×10, ×100 or Max to buy and sell in bulk.",
            "What you paid follows the tokens you bought. They're sold first, each with its share of what they cost; tokens lost in the casino come out of the ones you won first; and tokens you won or were given cost nothing, so selling them is never a profit or a loss.",
            "Settings › Statistics shows what each token you hold cost, and how it's done since.",
            "Tokens reset when you prestige.",
        ]),
        HowToTopic("gamecontroller.fill", "Arcade", "Games unlock one at a time, from a few thousand coins up to about one and a half trillion.", [
            "Arcade games pay coins for every point, and half as much again for a new best.",
            "A minute of good play pays about four minutes of income in the arcade, and three to four at the casino's tables.",
            "Playing earns XP for your Arcade Rank: each game shows what it earned, with more for a new best, the first game of each kind each day and the daily challenge. Casino rounds earn a little, up to a daily limit. Six different games in a week pay half an hour of income.",
            "Arcade Rank unlocks looks for every game in Style, on the Arcade's rank card. Some also come sooner with a game's achievement.",
            "Stats under a game's Play button shows its records before you start.",
            "Star a game to pin it to the top of the Arcade under Favorites. Your last games are under Jump back in, and new games are marked until you play them.",
            "Every game has a How to Play button with its full rules.",
        ]),
        HowToTopic("suit.spade.fill", "Casino", "\(MiniGame.blackjack.name), Crypto Slots, \(MiniGame.videoPoker.name) and To the Moon: bet your tokens.", [
            "Wins pay tokens, plus a coin bonus.",
            "Diamond Hands: HODL the cards you believe in and draw once. Hint HODLs what a strong player would.",
            "To the Moon: cash out before the market crashes, or set an automatic cash-out.",
        ]),
        HowToTopic("square.grid.3x3.fill", "More ways to play", "Every action game opens on a start screen of its ways to play and its settings.", [
            "\(MiniGame.tetris.name): Endless, Block Rush and today's pieces. \(MiniGame.snake.name): Classic in four arenas, and Coin Rush.",
            "\(MiniGame.merge2048.name): Classic and the Daily Puzzle. Building the Lunar Base pays twenty minutes of income on top.",
            "Token Swap has 30 levels in two chapters, whose stars each pay once, a daily puzzle and random levels.",
            "\(MiniGame.brickBreaker.name) and Scam Invaders have their levels or waves, random ones, and speed. Start at any level or wave you've reached; a later start pays a smaller share of its points.",
            "Pump and Dump plays on a 3×3, 4×4 or 5×5 board, at the speed you pick. Each board keeps its own best.",
            "\(MiniGame.bubbleBlaster.name): Waves, a two-minute Flash Market and today's market, with the shots' speed and a shorter aiming guide to pick.",
            "Swipe in from the left edge to leave a game.",
        ]),
    ]) }

    private static let progress = HowToChapter(title: "Progress", topics: [
        HowToTopic("flag.fill", "Goals", "Trophies › Goals shows what to aim for next.", [
            "The next miner, milestone, upgrade and game, the closest achievement star, and more.",
            "Each goal shows how close you are: tap one to go where it's done.",
            "On the Mine tab, the flag beside your tokens fills as the closest goal nears: tap it for your next goals.",
        ]),
        HowToTopic("chart.bar.xaxis", "Statistics", "Settings › Statistics keeps every record.", [
            "Chart your income over the last day, week or month, or all time, on a logarithmic or linear scale.",
            "This run against your best run and your best income, and your steps this week against your best week.",
            "Your Journey lists when each first happened, and how long after you started.",
        ]),
        HowToTopic("rosette", "Prestige and perks", "After 15 billion coins mined in all, start a new run for prestige points.", [
            "Points add production for good: 5% each for the first 50, then more slowly (200 points add 500%, 5,000 add 2,500%). Points also buy permanent perks.",
            "Tap the prestige box on the Mine tab to see what your points do, what a prestige now would bring and the next perk.",
            "The Shop suggests your first prestige once it would make you half as fast again, the next seven at nearly twice as fast, then a little less each time, down to 25% faster from the 14th.",
            "Your first prestige reveals three new miners, and seven more wait for your 4th, 7th, 10th, 11th, 13th, 15th and 17th.",
            "A few late upgrades and power-ups also wait for a prestige or more.",
            "A prestige resets coins, miners and upgrades. Power-ups drop back: Offline Mining to 20 minutes, Offline Efficiency to 20% and the others to half their levels. Perks can keep things: Blueprints and Muscle Memory keep upgrades, Engineering Team keeps Mk upgrades, HODL keeps every power-up, and Head Start, Bigger Head Start and Flying Start give each run miners to start with.",
            "Hard earns half as many points again, and Easy half as many: pick in Settings. Everything costs 40% more on Hard and 40% less on Easy.",
        ]),
        HowToTopic("clock.arrow.circlepath", "Run History", "History on the Prestige card compares every run.", [
            "How long each run took, what it mined, the points it earned, and your records: the fastest, the most points, the most coins and the highest income.",
            "Milestones from 1 to 30 prestiges unlock looks for the Mine tab, from coin finishes to backgrounds. The prestiges that reveal the Lunar Base, the Star Forge, the Black Hole Rig and the Multiverse Miner unlock a background of where they mine.",
        ]),
    ])

    private static let beyondTheApp = HowToChapter(title: "Beyond the App", topics: [
        HowToTopic("applewatch", "Apple Watch", "Tap to mine from your wrist and keep an eye on your balance.", [
            "Taps reach your iPhone and count exactly once.",
        ]),
        HowToTopic("rectangle.stack.fill", "Widgets and the Lock Screen", "Watch your balance grow without opening the game.", [
            "Add the Balance widget to your Home Screen or Lock Screen: its number grows as your miners earn.",
            "A Live Activity on the Lock Screen, in the Dynamic Island and in CarPlay shows your balance when you left and when your miners stop, with a bar that fills and a countdown as they earn.",
            "Turn the Live Activity off in Settings › Lock Screen and Widgets.",
        ]),
        HowToTopic("mic.fill", "Siri and Shortcuts", "Hear your balance without opening the game.", [
            "Ask Siri \u{201C}How many coins do I have in Crypto Clicker?\u{201D}",
            "Or add Check My Coins in the Shortcuts app.",
        ]),
        HowToTopic("clock.arrow.circlepath", "Backup", "Settings › Backup and Save Files keeps your game safe.", [
            "Your game is backed up every 10 minutes and when you leave. This iPhone keeps 3 daily, 3 weekly, 3 monthly and 3 yearly copies, in Files › On My iPhone › Crypto Clicker.",
            "Pick a folder in Files, such as one in iCloud Drive, and your game is backed up there too. A new iPhone can pick the same folder and carry on from it.",
            "Where iCloud is available, your game also backs up to iCloud as you play.",
            "A backup in a folder or iCloud only replaces an earlier copy of the same game. If one is further on (played on another device) or of another game (from before a reset, say), it stays, and the Backup page lets you restore it or replace it.",
            "Before a restore or a reset, your game is kept as a snapshot you can restore.",
            "Restore any backup, or export a save file to keep or move your game yourself and import one to carry on from it.",
            "Steps from Apple Health stay on your iPhone.",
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
