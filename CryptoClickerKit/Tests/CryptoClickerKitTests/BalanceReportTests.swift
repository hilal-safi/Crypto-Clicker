import Foundation
import Testing
@testable import CryptoClickerKit

/// Not a test but a report: how one kind of player gets on over weeks, for judging a change to the
/// prices or rewards. `scripts/test.sh report casual 60` prints it, or, by hand:
/// `BALANCE_REPORT=casual REPORT_DAYS=60 swift test --filter BalanceReportTests`.
/// `REPORT_DIFFICULTY` (easy, normal, hard) and `REPORT_SEED` change the game played.
@Suite("Balance report", .enabled(if: ProcessInfo.processInfo.environment["BALANCE_REPORT"] != nil))
struct BalanceReportTests {
    private let environment = ProcessInfo.processInfo.environment

    /// The times away and shares of the income worth timing.
    private static let awayMinutes = [10.0, 20, 30, 60, 120, 240, 480, 720, 1_440, 2_880, 4_320]
    private static let shares = [10, 20, 30, 50, 75, 100]

    @Test func report() throws {
        let profile = try #require(PlayerProfile(rawValue: environment["BALANCE_REPORT"] ?? ""),
                                   "BALANCE_REPORT is one of \(PlayerProfile.allCases.map(\.rawValue))")
        let days = Double(environment["REPORT_DAYS"] ?? "") ?? 21
        let difficulty = Difficulty(rawValue: environment["REPORT_DIFFICULTY"] ?? "") ?? .normal
        var player = profile.player(seed: UInt64(environment["REPORT_SEED"] ?? "") ?? 1, difficulty: difficulty)

        print("\n## \(profile.rawValue), \(difficulty.rawValue), \(Int(days)) days\n")
        print("| Day | Mined | Income/s | Time away | Efficiency | Miners | Prestiges | Points | Bought | Taps | Miners' | Away | Steps | Games | Airdrops | Daily | Goals |")
        print("|" + String(repeating: "--:|", count: 17))
        var awayAt: [Double: Double] = [:], shareAt: [Int: Double] = [:]
        var day = 0, before = player.game.stats, boughtBefore = 0
        player.play(profile, days: days) { player in
            let game = player.game, now = player.elapsed / 86_400
            for minutes in Self.awayMinutes where awayAt[minutes] == nil && game.timeAwayLimit >= minutes * 60 { awayAt[minutes] = now }
            for share in Self.shares where shareAt[share] == nil && game.offlineEfficiency * 100 >= Double(share) - 0.01 { shareAt[share] = now }
            guard Int(now) > day else { return }
            day = Int(now)
            // Where the coins since the last line came from.
            let mined = max(1, game.stats.lifetimeCoins - before.lifetimeCoins)
            let sources = [\Stats.earnedFromTaps, \.earnedFromIdle, \.earnedOffline, \.earnedFromSteps, \.earnedFromGames,
                           \.earnedFromAirdrops, \.earnedFromDaily, \.earnedFromGoals]
                .map { String(format: "%.1f%%", (game.stats[keyPath: $0] - before[keyPath: $0]) / mined * 100) }
            let line = ["\(day)", CoinFormat.short(game.stats.lifetimeCoins), CoinFormat.short(game.baseIdleIncome),
                        CoinFormat.duration(game.timeAwayLimit), CoinFormat.percent(game.offlineEfficiency), "\(game.totalMiners)",
                        "\(player.prestigeTimes.count)", "\(game.prestigePoints)", "\(player.purchases - boughtBefore)"] + sources
            print("| " + line.joined(separator: " | ") + " |")
            before = game.stats
            boughtBefore = player.purchases
        }

        let game = player.game, stats = game.stats
        func timed<Key>(_ keys: [Key], _ name: (Key) -> String, _ at: (Key) -> TimeInterval?) -> String {
            keys.compactMap { key in at(key).map { "\(name(key)) \(String(format: "%.2f", $0 / 86_400))" } }.joined(separator: ", ")
        }
        print("\nDays each came, from the start:\n")
        print("- Prestiges:", player.prestigeTimes.map { String(format: "%.2f", $0 / 86_400) }.joined(separator: ", "))
        print("- Miners:", timed(MinerID.allCases, \.name) { player.firstBought[$0] })
        print("- Games:", timed(MiniGame.allCases.sorted { $0.unlockCost < $1.unlockCost }, \.name) { player.gamesUnlockedAt[$0] })
        print("- Upgrades:", timed(UpgradeID.allCases, \.name) { player.firstUpgrade[$0] })
        print("- Perks:", timed(PerkID.allCases.sorted { $0.cost < $1.cost }, \.name) { player.perksBoughtAt[$0] })
        print("- Time away:", timed(Self.awayMinutes, { CoinFormat.duration($0 * 60) }, { awayAt[$0].map { $0 * 86_400 } }))
        print("- Efficiency:", timed(Self.shares, { "\($0)%" }, { shareAt[$0].map { $0 * 86_400 } }))
        print("- Offline milestones:", timed(OfflineMilestone.allCases, {
            "\($0.name) (\(CoinFormat.timeLimit($0.limit))\(player.milestonesGiven.contains($0) ? ", free" : ""))"
        }) { player.milestonesAt[$0] })
        print("\nRewards (each one's coins, as a share of everything mined):\n")
        for kind in RewardKind.allCases where game.rewardCount(kind) > 0 {
            print("- \(kind.name): \(game.rewardCount(kind)),", CoinFormat.short(stats.rewardCoins[kind, default: 0]),
                  String(format: "(%.2f%%)", stats.rewardCoins[kind, default: 0] / stats.lifetimeCoins * 100))
        }
        print("\nPlayed \(Int(player.played / 3_600)) h, bought \(player.purchases) things, at most",
              "\(Int(player.longestWait / 60)) min of play (to day \(Int(player.longestWaitAt / 86_400))) without buying any.")
        #expect(stats.lifetimeCoins.isFinite)
    }
}
