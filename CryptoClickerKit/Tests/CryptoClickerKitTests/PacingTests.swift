import Foundation
import Testing
@testable import CryptoClickerKit

/// Simulated players guard the balance: if a tuning change makes the game race ahead or stall,
/// these tests fail. `BalanceReportTests` prints how they get on.
@Suite("Pacing")
struct PacingTests {
    func hours(_ seconds: TimeInterval?) -> String {
        seconds.map { String(format: "%.1fh", $0 / 3_600) } ?? "-"
    }

    func days(_ seconds: TimeInterval?) -> String {
        seconds.map { String(format: "day %.1f", $0 / 86_400) } ?? "-"
    }

    /// The casual player (`PlayerProfile.casual`) after `days` days, walking `stepsPerDay` steps a day.
    func casualPlayer(days: Int, stepsPerDay: Int = 0) -> SimulatedPlayer {
        var player = PlayerProfile.casual.player()
        player.stepsPerDay = stepsPerDay
        player.play(.casual, days: Double(days))
        return player
    }

    @Test func theOpeningTakesMinutesNotSeconds() {
        var player = SimulatedPlayer(tapsPerSecond: 3)
        player.play(seconds: 60 * 60)
        let first = MinerID.allCases.prefix(6).map { "\($0.name) \(Int(player.firstBought[$0] ?? -60) / 60)m" }
        print("Opening:", first.joined(separator: ", "))
        // A Chromebook in the first minute and a Desktop a minute or two later; the first GPU Rigs and
        // Servers cost less (`MinerID.openingPriceShares`), so the GPU Rig comes in about ten minutes
        // and a Server in about half an hour (it costs 10% more than the Shop's price, like every
        // miner after it), but the Data Center takes more than the first hour.
        #expect(player.firstBought[.chromebook].map { $0 < 60 } == true)
        #expect(player.firstBought[.desktop].map { (60...5 * 60).contains($0) } == true)
        #expect(player.firstBought[.gpuRig].map { $0 > 8 * 60 } == true)
        #expect(player.firstBought[.server].map { $0 > 18 * 60 } == true)
        #expect(player.firstBought[.dataCenter] == nil)
        // Blackjack and Tetris cost a few thousand coins: both arrive in the first 25 minutes (airdrops,
        // from 50,000 coins mined, don't help this early).
        #expect(player.gamesUnlockedAt[.blackjack].map { $0 < 15 * 60 } == true)
        #expect(player.gamesUnlockedAt[.tetris].map { $0 < 25 * 60 } == true)
        // No daily reward or quests on the first day.
        #expect(player.game.stats.earnedFromDaily == 0)
        #expect(player.game.daily.streak == 0)
    }

    @Test func anActivePlayerUnlocksSeveralTiersAndGamesInTheFirstSession() {
        var player = SimulatedPlayer(tapsPerSecond: 3)
        player.play(seconds: 3 * 3_600)
        let tiers = MinerID.allCases.map { "\($0.name) \(hours(player.firstBought[$0]))" }
        let games = MiniGame.allCases.sorted { $0.unlockCost < $1.unlockCost }.map { "\($0.name) \(hours(player.gamesUnlockedAt[$0]))" }
        print("Active 3h:", tiers.joined(separator: ", "), "| first point", hours(player.firstPointAt),
              "| income", CoinFormat.short(player.game.baseIdleIncome))
        print("Active 3h games:", games.joined(separator: ", "))
        // A first session should feel rewarding but leave most of the game ahead: a Data Center after
        // more than an hour, six or seven tiers in three hours, and no prestige points yet.
        #expect(player.firstBought[.dataCenter].map { $0 > 3_600 } == true)
        #expect((6...8).contains(player.firstBought.count))
        #expect(player.firstPointAt.map { $0 >= 1.5 * 3_600 } ?? true)
        #expect(player.prestigeTimes.isEmpty)
        // New games keep coming: about half of them in the first three hours, the rest later.
        #expect((5...8).contains(player.gamesUnlockedAt.count))
        // Nobody who stays in the app needs Offline Mining.
        #expect(player.game.offlineMiningLevel == 0)
    }

    @Test func aRelaxedTapperIsNotReadyToPrestigeAfterTheFirstSession() {
        var player = SimulatedPlayer(tapsPerSecond: 1) // Too slow for combos.
        player.catchRate = 0.5
        player.play(seconds: 3 * 3_600)
        print("Relaxed 3h: tiers", player.firstBought.count, "| first point", hours(player.firstPointAt),
              "| games", player.gamesUnlockedAt.count, "| income", CoinFormat.short(player.game.baseIdleIncome))
        #expect((4...7).contains(player.firstBought.count))
        #expect(player.prestigeTimes.isEmpty)
    }

    /// A few short looks over half a day: tapping twice a second, catching half the airdrops and
    /// never playing the arcade.
    @Test func aLightPlayerEarnsTensOfThousandsNotMillionsInTheFirstHalfDay() {
        var player = SimulatedPlayer(tapsPerSecond: 2, awayHours: [2, 3, 3, 3])
        player.catchRate = 0.5
        player.arcadeSecondsPerTen = 0
        for gap in [2.0, 3, 3, 3, 1] {
            player.play(seconds: 240)
            player.leave(for: gap * 3_600 - 240)
        }
        let lifetime = player.game.stats.lifetimeCoins
        print("Light 12h:", CoinFormat.short(lifetime), "mined | tiers", player.firstBought.count,
              "| offline", CoinFormat.duration(player.game.offlineCap))
        // Twenty minutes of play spread over twelve hours: a few miner tiers and some tens of
        // thousands of coins, not millions. The game starts with five minutes away at 5% of the
        // income, so time away pays little in the first half day: a few minutes more at most.
        #expect((15_000...150_000).contains(lifetime))
        #expect((2...4).contains(player.firstBought.count))
        #expect(player.game.timeAwayLimit <= 10 * 60)
    }

    @Test func aCasualPlayerReachesTheTenthTierAndAPrestigeInAboutTenDays() {
        let player = casualPlayer(days: 14)
        let tiers = MinerID.allCases.map { "\($0.name) \(days(player.firstBought[$0]))" }
        let lastGame = player.gamesUnlockedAt.values.max()
        let starter = StarterMilestone.allCases.map { "\($0.rawValue) \(hours(player.starterClaimedAt[$0]))" }
        print("Casual 14 days:", tiers.joined(separator: ", "), "| first point", days(player.firstPointAt),
              "| prestiges", player.prestigeTimes.map(days), "| every game by", days(lastGame),
              "| points", player.game.prestigePoints, "| offline", CoinFormat.duration(player.game.offlineCap),
              "| efficiency", player.game.powerUpLevel(.offlineEfficiency), "of", PowerUpID.offlineEfficiency.maxLevel,
              "| Immersion Cooling", days(player.firstUpgrade[.immersionCooling]),
              "| starter", starter.joined(separator: ", "))
        // Without steps: the Data Center takes about a day and a half (the Server and the Data
        // Center cost more, and the first production upgrades give less, though the first few
        // Servers cost less, the miners from the Server up mine 68% more than listed, and the arcade
        // pays well:
        // the Bonus Rewards make it 5 times, then 15 times, its base). Time away pays a share of the income (5% to begin with, 1% more a
        // level). Mk upgrades triple a miner, so from the Robot Assistant on the tiers come about
        // every half day or so: the first prestige point (15 billion mined) in about four days, the
        // tenth tier in about six, and the Shop suggests the first prestige at about six and a half
        // (miners from the Server up cost 10% more and upgrades 25% more), with three more by the
        // end of the second week: past fifty points they add production with their square root, so
        // each takes about two days.
        #expect(player.firstBought[.dataCenter].map { (1 * 86_400...3 * 86_400).contains($0) } == true)
        // Immersion Cooling (about 110 million) about the third day, before Fiber Uplink (660 million).
        #expect(player.firstUpgrade[.immersionCooling].map { (2 * 86_400...5.5 * 86_400).contains($0) } == true)
        #expect(player.firstPointAt.map { (3 * 86_400...6.5 * 86_400).contains($0) } == true)
        let tenthTier = player.firstBought[.spaceColony]
        #expect(tenthTier.map { (4 * 86_400...7 * 86_400).contains($0) } == true)
        #expect(player.firstPrestigeAt.map { (4.5 * 86_400...7 * 86_400).contains($0) } == true)
        #expect((3...6).contains(player.prestigeTimes.count))
        // Every game within about ten days, and the whole first ladder before the first prestige
        // (which opens the three tiers beyond it).
        #expect(player.gamesUnlockedAt.count == MiniGame.allCases.count)
        #expect(lastGame.map { $0 < 11 * 86_400 } == true)
        #expect(tenthTier.map { $0 <= (player.firstPrestigeAt ?? 0) } == true)
        // Offline Mining covers the longest absence (ten hours) by about the twelfth day, and
        // Offline Efficiency, bought from the first day, is past half of the income by the end.
        #expect(player.game.offlineCap >= 10 * 3_600)
        #expect(player.game.offlineEfficiency >= 0.13)
        // Every starter milestone is done and claimed on the first day.
        #expect(player.starterClaimedAt.count == StarterMilestone.allCases.count)
        #expect(player.starterClaimedAt.values.max().map { $0 < 86_400 } == true)
    }

    @Test func offlineMiningGrowsOverTheFirstWeekNotTheFirstDay() {
        let player = casualPlayer(days: 1)
        // The game starts with five minutes away and the first levels add a minute each, so the
        // first day ends within two hours, with a dozen or two levels of Offline Efficiency.
        print("Casual 1 day: time away", CoinFormat.duration(player.game.timeAwayLimit), "| level",
              player.game.offlineMiningLevel, "| efficiency", player.game.powerUpLevel(.offlineEfficiency))
        #expect((5 * 60...2 * 3_600).contains(player.game.timeAwayLimit))
    }

    /// Three weeks of casual play take a while to simulate, so this runs with the balance tests:
    /// `RUN_BALANCE_TESTS=1 swift test --filter PacingTests`.
    @Test func perksKeepComingForThreeWeeks() {
        guard ProcessInfo.processInfo.environment["RUN_BALANCE_TESTS"] != nil else { return }
        let player = casualPlayer(days: 21)
        let perks = PerkID.allCases.sorted { $0.cost < $1.cost }.map { "\($0.name) \(days(player.perksBoughtAt[$0]))" }
        print("Casual 21 days: prestiges", player.prestigeTimes.map(days), "| points", player.game.prestigePoints,
              "| Lunar Base", days(player.firstBought[.lunarBase]), "| Galactic Hashnet", days(player.firstBought[.galacticHashnet]),
              "| Star Forge", days(player.firstBought[.starForge]), "| perks", perks.joined(separator: ", "))
        // Without steps, about eight prestiges in three weeks, one every two or three days after
        // the first: past fifty points they add production with their square
        // root, and later prestiges wait until they would nearly double production. (When every
        // point added 5%, Mk upgrades tripling a miner made it about nineteen prestiges and six
        // million points, nearly all in the second week.)
        #expect((5...9).contains(player.prestigeTimes.count))
        #expect((8_000...200_000).contains(player.game.prestigePoints))
        // The cheap perks come with the first prestige, the dearest ones in the third week; the
        // Galactic Hashnet in the second, and the Star Forge after the fourth prestige.
        #expect(player.perksBoughtAt[.headStart].map { $0 < 11 * 86_400 } == true)
        #expect(player.firstBought[.lunarBase] != nil)
        #expect(player.firstBought[.galacticHashnet].map { $0 < 14 * 86_400 } == true)
        #expect(player.firstBought[.starForge] != nil)
        // The Black Hole Rig waits for the 7th prestige, about day 18, and the late perks for the 9th.
        #expect(player.firstBought[.blackHoleRig].map { $0 > 15 * 86_400 } ?? true)
        #expect(player.perksBoughtAt[.engineeringTeam].map { $0 > 12 * 86_400 } ?? true)
        #expect(player.perksBoughtAt[.compoundInterest].map { $0 > 15 * 86_400 } ?? true)
        #expect(player.perksBoughtAt[.grandStart] == nil)
        #expect(player.perksBoughtAt.count >= 12)
    }

    /// Ten and a half weeks of casual play, the whole late game (runs with the balance tests and takes
    /// a few minutes): the seven late miners arrive with their prestiges, from the Star Forge at about
    /// two weeks to the Infinity Engine at about seven, and the last perk by then too; runs stay under a week until then; and at the
    /// end the newest tier earns the most while Legacy still gives the oldest ten a share.
    @Test func theLateGameUnfoldsOverTenWeeks() {
        guard ProcessInfo.processInfo.environment["RUN_BALANCE_TESTS"] != nil else { return }
        let player = casualPlayer(days: 74)
        let game = player.game
        let late: [MinerID] = [.starForge, .blackHoleRig, .multiverseMiner, .darkMatterDrill, .quasarEngine, .timeCrystalArray, .infinityEngine]
        let total = game.baseProduction
        let shares = MinerID.allCases.map { game.rate(of: $0) / total }
        print("Casual 74 days: prestiges", player.prestigeTimes.map(days),
              "| late miners", late.map { "\($0.name) \(days(player.firstBought[$0]))" }.joined(separator: ", "),
              "| shares", zip(MinerID.allCases, shares).filter { $1 >= 0.005 }.map { "\($0.name) \(CoinFormat.percent($1))" }.joined(separator: ", "))
        // Each late miner in its window (in days): about 12, 18, 24, 27, 35, 43 and 47.
        let windows: [MinerID: ClosedRange<Double>] = [
            .starForge: 10.5...14, .blackHoleRig: 15.5...21, .multiverseMiner: 21...28, .darkMatterDrill: 23...31,
            .quasarEngine: 30...40, .timeCrystalArray: 38...48, .infinityEngine: 42...53,
        ]
        for miner in late {
            let day = player.firstBought[miner].map { $0 / 86_400 }
            #expect(day.map { windows[miner]!.contains($0) } == true, "\(miner.name) on \(days(player.firstBought[miner]))")
        }
        #expect(player.perksBoughtAt.count == PerkID.allCases.count)
        // Seventeen prestiges or more. While there's something new to reach, up to the Infinity Engine,
        // no run is longer than a week; after it they stretch.
        let times = player.prestigeTimes
        #expect(times.count >= 17)
        let runs = zip(times, times.dropFirst()).map { $1 - $0 }
        let longest = runs.prefix(16).max() ?? 0
        #expect(longest <= 7 * 86_400, "longest run \(days(longest))")
        #expect(runs.max().map { $0 <= 12 * 86_400 } == true)
        // The newest tier owned earns the most, and the ten oldest still earn a share (Legacy).
        let newest = MinerID.allCases.last { game.owned($0) > 0 }
        #expect(newest.map { game.rate(of: $0) } == MinerID.allCases.map { game.rate(of: $0) }.max())
        #expect(shares.prefix(10).reduce(0, +) >= 0.01)
    }

    /// A light player for three weeks: two five-minute looks a day (away 10 and 14 hours between),
    /// a tap a second (too slow for combos), half the airdrops caught and no arcade, but the daily
    /// reward and quests claimed: ten minutes a day. The game should still move for them: the
    /// first four tiers in three days (the first two days of dailies pay 60% and 80%), the Data
    /// Center in about eight days, the Mine Center about a week later and most of the arcade
    /// unlocked; the first prestige point comes after the three weeks. Runs with the
    /// balance tests.
    @Test func aLightPlayerKeepsProgressingForThreeWeeks() {
        guard ProcessInfo.processInfo.environment["RUN_BALANCE_TESTS"] != nil else { return }
        var player = PlayerProfile.light.player(seed: 3)
        player.play(.light, days: 21)
        let tiers = MinerID.allCases.map { "\($0.name) \(days(player.firstBought[$0]))" }
        print("Light 21 days:", tiers.joined(separator: ", "), "| first point", days(player.firstPointAt),
              "| prestiges", player.prestigeTimes.map(days), "| games", player.gamesUnlockedAt.count,
              "| offline", CoinFormat.duration(player.game.timeAwayLimit), "| efficiency", player.game.powerUpLevel(.offlineEfficiency),
              "| income", CoinFormat.short(player.game.baseIdleIncome))
        #expect(player.firstBought[.server].map { $0 < 3.5 * 86_400 } == true)
        #expect(player.firstBought[.dataCenter].map { $0 < 10 * 86_400 } == true)
        #expect(player.firstBought.count >= 6)
        #expect(player.firstBought[.mineCenter].map { $0 < 18 * 86_400 } == true)
        #expect(player.gamesUnlockedAt.count >= 6)
    }

    /// The casual player again, walking 2,500, 5,000 or 10,000 steps a day. A step pays a twentieth
    /// of a second's income, the first three boosters only make that 4.16 times as much, and the
    /// first day's steps pay a coin each, so the first days' walks pay little and can't race the
    /// opening. The Giga and Mega Step Boosters (×3 each, from about the sixth day) are where
    /// walking starts to pay, and Proof of Stride (×5, once the second prestige opens it) makes it
    /// pay a lot: the first prestige comes after five to six days either way, and steps pay about
    /// a twentieth of three weeks' coins at 2,500 and 5,000 steps and a sixth at 10,000, with nine or
    /// ten prestiges (less just after a prestige, before the boosters are bought again). Runs
    /// with the balance tests.
    @Test(arguments: [2_500, 5_000, 10_000]) func walkingPaysLittleEarlyAndMoreLateInARun(steps: Int) {
        guard ProcessInfo.processInfo.environment["RUN_BALANCE_TESTS"] != nil else { return }
        // The first three days: steps are a few percent of the coins at most.
        let opening = casualPlayer(days: 3, stepsPerDay: steps).game.stats
        #expect(opening.earnedFromSteps / opening.lifetimeCoins < 0.03)
        let walker = casualPlayer(days: 21, stepsPerDay: steps)
        let stats = walker.game.stats
        let share = stats.earnedFromSteps / stats.lifetimeCoins
        print("Walker \(steps) steps: Data Center", days(walker.firstBought[.dataCenter]), "| first point", days(walker.firstPointAt),
              "| first prestige", days(walker.firstPrestigeAt), "| prestiges", walker.prestigeTimes.count,
              "| points", walker.game.prestigePoints, "| steps paid", String(format: "%.1f%%", share * 100),
              "| first three days", String(format: "%.1f%%", opening.earnedFromSteps / opening.lifetimeCoins * 100),
              "| boosters", UpgradeID.allCases.filter { $0.category == .steps }.map { days(walker.firstUpgrade[$0]) })
        // Between five and six days, walking or not (see the casual player): close enough.
        let firstPrestige: ClosedRange<Double> = 4.75...6.75
        #expect(walker.firstPrestigeAt.map { firstPrestige.contains($0 / 86_400) } == true)
        #expect((6...11).contains(walker.prestigeTimes.count))
        // Steps pay a real share over three weeks, and never much more than half, even at 10,000. (It
        // swings with how long before the end the last prestige came: 4% to 10% at 5,000 steps.)
        #expect(share > Double(steps) / 200_000)
        #expect(share < 0.6)
        // The first two boosters in the first four days or so and the third about the fifth; the
        // Giga Step Booster about the sixth day; the Mega Step Booster, in the trillions, about the
        // end of the first run or early in the second, and Proof of Stride, the biggest, once the
        // second prestige opens it, about the eleventh day. (Since the first tapping upgrades pay
        // less, the second day is slower, and the dearer boosters come a day or two later.)
        #expect([UpgradeID.stepBooster, .upgradedStepBooster].allSatisfy { walker.firstUpgrade[$0].map { $0 < 4.5 * 86_400 } == true })
        #expect(walker.firstUpgrade[.ultimateStepBooster].map { (3.5 * 86_400...5.5 * 86_400).contains($0) } == true)
        #expect(walker.firstUpgrade[.gigaStepBooster].map { (4.5 * 86_400...7 * 86_400).contains($0) } == true)
        #expect(walker.firstUpgrade[.megaStepBooster].map { (4.5 * 86_400...10 * 86_400).contains($0) } == true)
        #expect(walker.firstUpgrade[.proofOfStride].map { (8 * 86_400...12.5 * 86_400).contains($0) } == true)
    }

    @Test func offlineUpgradesAreEarnedOverTheFirstDaysNotTheFirstHalfHour() {
        var player = SimulatedPlayer(tapsPerSecond: 3, awayHours: [3, 4, 5, 10])
        player.play(seconds: 60)
        #expect(player.game.offlineMiningLevel == 0) // Not affordable in the first minute.
        #expect(player.game.powerUpLevel(.offlineEfficiency) == 0)
        player.play(seconds: 29 * 60)
        // Five minutes away at 5% of the income pay so little that a miner pays back far
        // sooner: Offline Mining and Offline Efficiency wait for the first days (see the casual
        // player), though either can be bought from the first minute.
        #expect(player.game.offlineMiningLevel == 0)
        #expect(player.game.powerUpLevel(.offlineEfficiency) == 0)
        // The starter milestones are another matter: the Chromebook, three miners and the first
        // game unlocked are done and claimed in the first minutes.
        #expect(player.starterClaimedAt[.firstChromebook].map { $0 < 5 * 60 } == true)
        #expect(player.starterClaimedAt[.threeMiners].map { $0 < 15 * 60 } == true)
        #expect(player.starterClaimedAt[.firstGameUnlocked].map { $0 < 30 * 60 } == true)
    }

    @Test func tapsStayWorthHavingAllGameLong() {
        // An hour in, three taps a second add a fifth or more to idle income (the Mechanical
        // Keyboard, which makes taps count for more, comes a little later now)...
        var early = SimulatedPlayer(tapsPerSecond: 3)
        early.play(seconds: 60 * 60)
        let earlyGame = early.game
        #expect(3 * earlyGame.tapValue(at: early.now) >= 0.2 * earlyGame.baseIdleIncome)
        // ...and days in, a single tap is worth a good part of a second of production.
        var late = SimulatedPlayer(tapsPerSecond: 3, awayHours: [3, 4, 5, 10])
        late.prestigesWhenSuggested = false
        for _ in 0..<5 {
            for gap in [3.0, 4, 5, 10] {
                late.play(seconds: 600)
                late.leave(for: gap * 3_600 - 600)
            }
        }
        // (Three of the five tapping upgrades by then, 40%: the Haptic Engine and Satoshi's Touch
        // come later. Automatic taps, worth 7% of a tap, are part of idle income, so three taps a
        // second still add most of it again.)
        #expect(late.game.tapValue(at: late.now) >= 0.35 * late.game.baseProduction)
        #expect(3 * late.game.tapValue(at: late.now) >= 0.75 * late.game.baseIdleIncome)
    }
}
