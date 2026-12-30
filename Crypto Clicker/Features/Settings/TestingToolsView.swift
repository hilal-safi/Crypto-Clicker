#if DEBUG
import SwiftUI
import CryptoClickerKit

/// Shortcuts for testing the economy, the mini-games and the rest of the game without hours of
/// play. Only in builds run from Xcode (the Debug configuration): App Store builds leave this
/// screen and its buttons out entirely. Open it from Settings.
struct TestingToolsView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Preferences.stepsInviteDismissedKey) private var stepsInviteDismissed = false

    /// From a million to a decillion, so every price in the game (the dearest power-up levels are
    /// 13 quintillion, Offline Mining's 330 sextillion) and every coin achievement can be reached.
    private static let coinAmounts: [Double] = [1e6, 1e9, 1e12, 1e15, 1e18, 1e21, 1e24, 1e27, 1e30, 1e33]
    /// The rank that carries the last title, past every look a rank unlocks.
    /// The rank that unlocks the last look (48).
    private static let legendRank = Cosmetic.highestRank

    var body: some View {
        let game = store.game
        let now = Date.now
        let income = game.idleIncome(at: now)
        NavigationStack {
            Form {
                stateSections(game, income: income, now: now)
                worldSections(game)
            }
            .navigationTitle("Testing Tools")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    /// The balance right now, then coins, the Shop, prestige and the day's quests.
    @ViewBuilder
    private func stateSections(_ game: GameState, income: Double, now: Date) -> some View {
        Section {
            LabeledContent("Balance") {
                CoinAmount(amount: store.coins, font: .body.weight(.semibold))
            }
            LabeledContent("Income", value: "\(CoinFormat.rate(income)) per second")
            LabeledContent("Each tap", value: CoinFormat.short(game.tapValue(at: now)))
            LabeledContent("Lifetime coins", value: CoinFormat.short(game.stats.lifetimeCoins))
            LabeledContent("Prestige", value: game.claimablePrestigePoints > 0
                           ? "+\(CoinFormat.grouped(game.claimablePrestigePoints)) points ready" : "Not yet")
        } header: {
            Text("Right now")
        } footer: {
            SettingsNote("Only in builds run from Xcode.")
        }

        Section {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
                ForEach(Self.coinAmounts, id: \.self) { amount in
                    Button("+\(CoinFormat.short(amount))") { store.debugAddCoins(amount) }
                        .accessibilityLabel("Add \(CoinFormat.short(amount)) coins")
                }
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .font(.subheadline.weight(.semibold).monospacedDigit())
            .padding(.vertical, 4)
            Button("Add 1 Hour of Income (+\(CoinFormat.short(income * 3_600)))") {
                store.debugAddIncome(seconds: 3_600)
            }
            .disabled(income <= 0)
            Button("Add 1 Day of Income (+\(CoinFormat.short(income * 86_400)))") {
                store.debugAddIncome(seconds: 86_400)
            }
            .disabled(income <= 0)
            Button("Add 1 Week of Income (+\(CoinFormat.short(income * 7 * 86_400)))") {
                store.debugAddIncome(seconds: 7 * 86_400)
            }
            .disabled(income <= 0)
        } header: {
            Text("Coins")
        } footer: {
            SettingsNote("Added coins count as mined.")
        }

        Section {
            Button("Add 10 of Every Miner") { store.debugAddMiners(10) }
            Button("Add 100 of Every Miner") { store.debugAddMiners(100) }
            Button("Add 500 of Every Miner") { store.debugAddMiners(500) }
            Button("Give Every Upgrade") { store.debugGiveAllUpgrades() }
                .disabled(game.upgrades.count == UpgradeID.allCases.count)
            Button("Max Every Power-up") { store.debugMaxPowerUps() }
                .disabled(PowerUpID.allCases.allSatisfy { game.powerUpLevel($0) == $0.maxLevel })
        } header: {
            Text("Shop")
        } footer: {
            SettingsNote("Includes the three that wait for the first prestige.")
        }

        Section {
            LabeledContent("Points", value: "\(CoinFormat.grouped(game.availablePrestigePoints)) to spend · \(CoinFormat.grouped(game.prestigePoints)) earned")
            Button("Add 10 Prestige Points") { store.debugAddPrestigePoints(10) }
            Button("Add 1,000 Prestige Points") { store.debugAddPrestigePoints(1_000) }
            Button("Add 10,000 Prestige Points") { store.debugAddPrestigePoints(10_000) }
            Button("Add 1,000,000 Prestige Points") { store.debugAddPrestigePoints(1_000_000) }
            Button("Count 5 More Prestiges") { store.debugCountPrestiges(5) }
        } header: {
            Text("Prestige")
        } footer: {
            SettingsNote("Adds points without starting over. Counted prestiges don't appear in the run history.")
        }

        Section {
            Button("Complete Today's Quests") { store.debugCompleteQuests() }
                .disabled(game.daily.quests.allSatisfy { $0.isClaimed || game.isComplete($0) })
            Button("New Day: Reward, Quests and Challenge") { store.debugResetDaily() }
        } header: {
            Text("Daily")
        } footer: {
            SettingsNote("A new day brings a new reward, quests and challenge, and keeps the streak.")
        }
    }

    /// Offline Mining, the arcade, steps and events.
    @ViewBuilder
    private func worldSections(_ game: GameState) -> some View {
        Section {
            LabeledContent("Level \(game.offlineMiningLevel)",
                           value: game.offlineCap > 0 ? CoinFormat.timeLimit(game.offlineCap) : "Off")
            Button("Reach the Next Milestone") { store.debugReachNextMilestone() }
                .disabled(game.nextOfflineMilestone == nil)
            Button("Add 4 Hours") { store.debugAddOfflineMining(hours: 4) }
                .disabled(game.offlineMiningLevel >= Tuning.offlineMiningMaxLevel)
            Button("Max It Out (\(CoinFormat.duration(GameState.offlineCap(level: Tuning.offlineMiningMaxLevel))))") {
                store.debugAddOfflineMining(hours: 72)
            }
            .disabled(game.offlineMiningLevel >= Tuning.offlineMiningMaxLevel)
            Button("Turn It Off", role: .destructive) {
                store.debugAddOfflineMining(hours: -72)
            }
            .disabled(game.offlineMiningLevel == 0)
        } header: {
            Text("Offline Mining")
        } footer: {
            SettingsNote("Without it, miners stop after \(CoinFormat.duration(Tuning.baseAwayTime)) away.")
        }

        Section {
            Button("Unlock Every Look") {
                store.debugReachArcadeRank(Self.legendRank)
                store.debugEarnAllAchievements()
                store.debugCountPrestiges(max(0, MineLooks.lastPrestigeMilestone - game.stats.prestiges))
            }
            .disabled(Cosmetic.allCases.allSatisfy(game.isUnlocked) && game.hasEveryLook
                      && game.earnedAchievementTiers >= AchievementCatalog.tierCount)
            Button("Arcade Rank \(Self.legendRank) (\(ArcadeRank.title(forRank: Self.legendRank)))") {
                store.debugReachArcadeRank(Self.legendRank)
            }
            .disabled(game.arcadeRank >= Self.legendRank)
            Button("Earn Every Achievement Star") { store.debugEarnAllAchievements() }
                .disabled(game.earnedAchievementTiers >= AchievementCatalog.tierCount)
        } header: {
            Text("Looks")
        } footer: {
            SettingsNote("Stars add their production bonus. Unlock Every Look also counts \(MineLooks.lastPrestigeMilestone) prestiges.")
        }

        Section("Arcade") {
            Button("Unlock Every Mini-Game") { store.debugUnlockAllGames() }
                .disabled(MiniGame.allCases.allSatisfy(game.isUnlocked))
            Button("Add 100 of Every Token") { store.debugAddTokens(100) }
            Button("Add 10,000 of Every Token") { store.debugAddTokens(10_000) }
            Button("Show Each Game's How to Play Again") {
                for game in MiniGame.allCases {
                    UserDefaults.standard.removeObject(forKey: Preferences.helpSeenKey(game))
                }
            }
        }

        Section {
            LabeledContent("Taps", value: CoinFormat.grouped(game.stats.taps))
            Button("Unlock Steps Now") { store.debugUnlockSteps() }
                .disabled(game.areStepsUnlocked)
            Button("Show the Steps Invitation Again") { stepsInviteDismissed = false }
                .disabled(!stepsInviteDismissed)
        } header: {
            Text("Steps")
        } footer: {
            SettingsNote("Steps unlock after \(CoinFormat.grouped(Tuning.stepsUnlockTaps)) taps and a \(Tuning.stepsUnlockMiner.name). In the Simulator, add steps in the Health app, then sync.")
        }

        Section {
            Button("Start a Bull Run") { store.debugStartBullRun() }
            Button("Count 10 More Minutes in the App") { store.debugStay() }
            Button("Drop an Airdrop") {
                closeThen { store.debugDropAirdrop() }
            }
            Button("Drop a Whale Airdrop") {
                closeThen { store.debugDropAirdrop(.whale) }
            }
            Button("Pretend I Was Away for 1 Hour") {
                closeThen { store.debugPretendAway(3_600) }
            }
            Button("Pretend I Was Away for 8 Hours") {
                closeThen { store.debugPretendAway(8 * 3_600) }
            }
        } header: {
            Text("Events")
        } footer: {
            SettingsNote("Time away pays for up to \(CoinFormat.timeLimit(game.timeAwayLimit)) now.")
        }
    }

    /// Closes this screen, then runs `action` once the sheet is out of the way.
    private func closeThen(_ action: @escaping @MainActor () -> Void) {
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.6))
            action()
        }
    }
}
#endif
