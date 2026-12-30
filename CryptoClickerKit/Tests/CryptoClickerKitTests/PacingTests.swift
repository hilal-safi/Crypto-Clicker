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
        // Servers cost less (`MinerID.openingPriceShares`), so the GPU Rig comes in seven or eight minutes
        // and a Server in about half an hour (it costs 10% more than the Shop's price, like every
        // miner after it), but the Data Center takes more than the first hour.
        #expect(player.firstBought[.chromebook].map { $0 < 60 } == true)
        #expect(player.firstBought[.desktop].map { (60...5 * 60).contains($0) } == true)
        #expect(player.firstBought[.gpuRig].map { $0 > 6 * 60 } == true)
        #expect(player.firstBought[.server].map { $0 > 18 * 60 } == true)
        #expect(player.firstBought[.dataCenter] == nil)
        // Hash Chain and Block Chain cost a few thousand coins: both arrive in the first 25 minutes
        // (airdrops, from 50,000 coins mined, don't help this early), before any game that takes tokens.
        #expect(player.gamesUnlockedAt[.snake].map { $0 < 15 * 60 } == true)
        #expect(player.gamesUnlockedAt[.tetris].map { $0 < 25 * 60 } == true)
        let casino = MiniGame.allCases.filter(\.isCasino).compactMap { player.gamesUnlockedAt[$0] }.min()
        #expect(casino.map { $0 > player.gamesUnlockedAt[.snake] ?? 0 } ?? true)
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
        // more than an hour, six or seven tiers in three hours, and a prestige point near the end of
        // them at the soonest (most of that time earns the active bonus, 35% more).
        #expect(player.firstBought[.dataCenter].map { $0 > 3_600 } == true)
        #expect((6...8).contains(player.firstBought.count))
        #expect(player.firstPointAt.map { $0 >= 1.5 * 3_600 } ?? true)
        #expect(player.prestigeTimes.isEmpty)
        // New games keep coming: most of them in three hours without a break, the dearest later.
        #expect((6...10).contains(player.gamesUnlockedAt.count))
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
        var player = PlayerProfile.casual.player()
        var early: Stats?
        player.play(.casual, days: 14) { player in
            if early == nil, player.elapsed >= 5 * 86_400 { early = player.game.stats }
        }
        let tiers = MinerID.allCases.map { "\($0.name) \(days(player.firstBought[$0]))" }
        let lastGame = player.gamesUnlockedAt.values.max()
        let milestones = OfflineMilestone.allCases.map { "\($0.name) \(days(player.milestonesAt[$0]))" }
        let earlyShare = early.map { $0.earnedOffline / $0.lifetimeCoins } ?? 1
        let starter = StarterMilestone.allCases.map { "\($0.rawValue) \(hours(player.starterClaimedAt[$0]))" }
        print("Casual 14 days:", tiers.joined(separator: ", "), "| first point", days(player.firstPointAt),
              "| prestiges", player.prestigeTimes.map(days), "| every game by", days(lastGame),
              "| points", player.game.prestigePoints, "| offline", CoinFormat.duration(player.game.offlineCap),
              "| efficiency", player.game.powerUpLevel(.offlineEfficiency), "of", PowerUpID.offlineEfficiency.maxLevel,
              "| Immersion Cooling", days(player.firstUpgrade[.immersionCooling]),
              "| offline milestones", milestones.joined(separator: ", "),
              "| time away's share of five days", CoinFormat.percent(earlyShare),
              "| starter", starter.joined(separator: ", "))
        // Without steps: the Data Center takes under two days (the Server and the Data Center cost
        // more, and the first production upgrades give less, though the first few Servers cost less,
        // the miners from the Server up mine 68% more than listed, and the arcade pays well: the Bonus
        // Rewards make it 5 times, then 15 times, its base). Mk upgrades triple a miner, so from the
        // Robot Assistant on the tiers come about every half day or so: the first prestige point (10
        // billion mined) in under four days, the ninth tier in about five, when the Shop suggests the
        // first prestige, and the tenth in under seven, with six more prestiges by the end of the
        // second week: past fifty points they add production with their square root, so each takes
        // more than a day.
        #expect(player.firstBought[.dataCenter].map { (1 * 86_400...3 * 86_400).contains($0) } == true)
        // Immersion Cooling (about 110 million) about the third day, before Fiber Uplink (660 million).
        #expect(player.firstUpgrade[.immersionCooling].map { (2 * 86_400...5.5 * 86_400).contains($0) } == true)
        #expect(player.firstPointAt.map { (2.5 * 86_400...5.5 * 86_400).contains($0) } == true)
        let tenthTier = player.firstBought[.spaceColony]
        #expect(tenthTier.map { (4 * 86_400...8 * 86_400).contains($0) } == true)
        #expect(player.firstPrestigeAt.map { (4 * 86_400...6.5 * 86_400).contains($0) } == true)
        #expect((5...9).contains(player.prestigeTimes.count))
        // Every game within about ten days, and nine tiers before the first prestige.
        #expect(player.gamesUnlockedAt.count == MiniGame.allCases.count)
        #expect(lastGame.map { $0 < 11 * 86_400 } == true)
        #expect(player.firstBought[.quantumComputer].map { $0 <= (player.firstPrestigeAt ?? 0) } == true)
        // The offline milestones come one at a time, bought rather than waited for: 30 minutes on
        // about the second day, 2 hours the fifth (a week at most) and 8 hours the twelfth. (At the
        // prices before them, the three came on days 2, 3 and 5.)
        let windows: [(milestone: OfflineMilestone, days: ClosedRange<Double>)] = [
            (.backgroundMiner, 1.5...3.5), (.autonomousOperation, 4.5...7.5), (.overnightEmpire, 10...14),
        ]
        for (milestone, window) in windows {
            let day = player.milestonesAt[milestone].map { $0 / 86_400 }
            #expect(day.map(window.contains) == true, "\(milestone.name) on \(days(player.milestonesAt[milestone]))")
            #expect(!player.milestonesGiven.contains(milestone))
        }
        // Until then the coins come from playing: time away pays about a sixth of the first five
        // days' (it paid 30% to 40%), and by the end it covers about all of the longest absence, ten
        // hours, at all of the income.
        #expect(earlyShare < 0.28)
        #expect(player.game.offlineCap >= 9 * 3_600)
        #expect(player.game.offlineEfficiency >= 0.5)
        // Every starter milestone is done and claimed on the first day.
        #expect(player.starterClaimedAt.count == StarterMilestone.allCases.count)
        #expect(player.starterClaimedAt.values.max().map { $0 < 86_400 } == true)
    }

    @Test func offlineMiningGrowsOverTheFirstWeekNotTheFirstDay() {
        let player = casualPlayer(days: 1)
        // The game starts with five minutes away and the first levels add a minute each, so the
        // first day ends short of the first milestone, 30 minutes.
        print("Casual 1 day: time away", CoinFormat.duration(player.game.timeAwayLimit), "| level",
              player.game.offlineMiningLevel, "| efficiency", player.game.powerUpLevel(.offlineEfficiency))
        #expect((5 * 60..<30 * 60).contains(player.game.timeAwayLimit))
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
        // Without steps, about eleven prestiges in three weeks, one every day and a half after the
        // first: past fifty points they add production with their square root, and later prestiges
        // wait until they would nearly double production. (When every point added 5%, Mk upgrades
        // tripling a miner made it about nineteen prestiges and six million points, nearly all in
        // the second week.)
        #expect((8...13).contains(player.prestigeTimes.count))
        // Each prestige about doubles the points, so the top leaves room for one more: the 12th comes
        // just before the end of the third week, with 4.8 million.
        #expect((8_000...8_000_000).contains(player.game.prestigePoints))
        // The cheap perks come with the first prestige, the dearest ones in the third week; the
        // Galactic Hashnet in the second, and the Star Forge after the fourth prestige.
        #expect(player.perksBoughtAt[.headStart].map { $0 < 11 * 86_400 } == true)
        #expect(player.firstBought[.lunarBase] != nil)
        #expect(player.firstBought[.galacticHashnet].map { $0 < 14 * 86_400 } == true)
        #expect(player.firstBought[.starForge] != nil)
        // The Black Hole Rig waits for the 7th prestige, about day 13, and the late perks for the 9th.
        #expect(player.firstBought[.blackHoleRig].map { $0 > 11.5 * 86_400 } ?? true)
        #expect(player.perksBoughtAt[.engineeringTeam].map { $0 > 10.5 * 86_400 } ?? true)
        #expect(player.perksBoughtAt[.compoundInterest].map { $0 > 12 * 86_400 } ?? true)
        #expect(player.perksBoughtAt[.openingBell] == nil)
        #expect(player.perksBoughtAt.count >= 12)
    }

    /// Ten and a half weeks of casual play, the whole late game (runs with the balance tests and takes
    /// a few minutes): the seven late miners arrive with their prestiges, from the Star Forge at about
    /// a week and a half to the Infinity Engine at five weeks, and the last perk soon after; runs stay
    /// under a week until then; and at the end the newest tier earns the most while Legacy still gives
    /// the oldest ten a share.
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
        // Each late miner in its window (in days): about 10, 13, 18, 20, 25, 32 and 35.
        let windows: [MinerID: ClosedRange<Double>] = [
            .starForge: 8.5...12, .blackHoleRig: 11.5...16, .multiverseMiner: 15.5...21, .darkMatterDrill: 17...23.5,
            .quasarEngine: 22...29, .timeCrystalArray: 28...36, .infinityEngine: 31...40,
        ]
        for miner in late {
            let day = player.firstBought[miner].map { $0 / 86_400 }
            #expect(day.map { windows[miner]!.contains($0) } == true, "\(miner.name) on \(days(player.firstBought[miner]))")
        }
        #expect(player.perksBoughtAt.count == PerkID.allCases.count)
        // Seventeen prestiges or more. While there's something new to reach, up to the Infinity Engine,
        // no run is longer than six days; after it they stretch.
        let times = player.prestigeTimes
        #expect(times.count >= 17)
        let runs = zip(times, times.dropFirst()).map { $1 - $0 }
        let longest = runs.prefix(16).max() ?? 0
        #expect(longest <= 6 * 86_400, "longest run \(days(longest))")
        // The newest tier owned earns the most, and the ten oldest still earn a share (Legacy).
        let newest = MinerID.allCases.last { game.owned($0) > 0 }
        #expect(newest.map { game.rate(of: $0) } == MinerID.allCases.map { game.rate(of: $0) }.max())
        #expect(shares.prefix(10).reduce(0, +) >= 0.005)
    }

    /// A light player for four weeks: two five-minute looks a day (away 10 and 14 hours between),
    /// a tap a second (too slow for combos), half the airdrops caught and no arcade, but the daily
    /// reward and quests claimed: ten minutes a day. The game should still move for them: the
    /// first four tiers in three days, the Data Center in about eight days, the Mine Center about a
    /// week later and most of the arcade unlocked. The offline milestones are out of their reach, so
    /// they come for free on days 5, 10 and 20, and with the night paid the first prestige comes
    /// within the four weeks. Runs with the balance tests.
    @Test func aLightPlayerKeepsProgressingForFourWeeks() {
        guard ProcessInfo.processInfo.environment["RUN_BALANCE_TESTS"] != nil else { return }
        var player = PlayerProfile.light.player(seed: 3)
        player.play(.light, days: 28)
        let tiers = MinerID.allCases.map { "\($0.name) \(days(player.firstBought[$0]))" }
        print("Light 28 days:", tiers.joined(separator: ", "), "| first point", days(player.firstPointAt),
              "| prestiges", player.prestigeTimes.map(days), "| games", player.gamesUnlockedAt.count,
              "| offline", CoinFormat.duration(player.game.timeAwayLimit), "| efficiency", player.game.powerUpLevel(.offlineEfficiency),
              "| income", CoinFormat.short(player.game.baseIdleIncome))
        #expect(player.firstBought[.server].map { $0 < 3.5 * 86_400 } == true)
        #expect(player.firstBought[.dataCenter].map { $0 < 10 * 86_400 } == true)
        #expect(player.firstBought.count >= 6)
        #expect(player.firstBought[.mineCenter].map { $0 < 18 * 86_400 } == true)
        #expect(player.gamesUnlockedAt.count >= 6)
        for (milestone, day) in zip(OfflineMilestone.allCases, Tuning.offlineMilestoneFreeDays) {
            #expect(player.milestonesAt[milestone].map { $0 / 86_400 < Double(day) + 1 } == true, "\(milestone.name)")
        }
        #expect(player.milestonesGiven.isSuperset(of: [.autonomousOperation, .overnightEmpire]))
        #expect(player.firstPrestigeAt != nil)
    }

    /// When each kind of player first prestiges, in days: sooner the more they play, but within
    /// about three weeks even at three one-minute looks a day. Runs with the balance tests.
    static let firstPrestigeDays: [PlayerProfile: ClosedRange<Double>] = [
        .glance: 16...28, .quick: 12...21, .light: 17...28, .short: 8...13, .casual: 4...6.5, .walker: 4...6.5,
        .fast: 1.5...3.5, .handsOff: 10...17, .random: 5...11, .sitter: 2.5...6.5, .active: 1...2.5,
    ]

    @Test(arguments: PlayerProfile.allCases) func everyKindOfPlayerGetsToAPrestige(profile: PlayerProfile) throws {
        guard ProcessInfo.processInfo.environment["RUN_BALANCE_TESTS"] != nil else { return }
        let window = try #require(Self.firstPrestigeDays[profile])
        var player = profile.player()
        player.play(profile, days: window.upperBound)
        print("First prestige:", profile.rawValue, days(player.firstPrestigeAt), "| played",
              hours(player.played), "| offline", CoinFormat.duration(player.game.timeAwayLimit))
        #expect(player.firstPrestigeAt.map { window.contains($0 / 86_400) } == true, "\(profile.rawValue) on \(days(player.firstPrestigeAt))")
    }

    /// The casual player again, walking 2,500, 5,000 or 10,000 steps a day. A step pays a twentieth
    /// of a second's income, the first three boosters only make that 4.16 times as much, and the
    /// first day's steps are paid the day after, so the first days' walks pay little and can't race
    /// the opening. The Giga and Mega Step Boosters (×3 each, from about the sixth day) are where
    /// walking starts to pay, and Proof of Stride (×5, once the second prestige opens it) makes it
    /// pay more: the first prestige comes after about five days either way, and steps pay 3% of three
    /// weeks' coins at 2,500 steps, 6% at 5,000 and 12% at 10,000, with about twelve prestiges (less
    /// just after a prestige, before the boosters are bought again). Runs with the balance tests.
    @Test(arguments: [2_500, 5_000, 10_000]) func walkingPaysLittleEarlyAndMoreLateInARun(steps: Int) {
        guard ProcessInfo.processInfo.environment["RUN_BALANCE_TESTS"] != nil else { return }
        // The first three days: steps are a few percent of the coins at most (2% at 10,000).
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
        let firstPrestige: ClosedRange<Double> = 4.5...6.75
        #expect(walker.firstPrestigeAt.map { firstPrestige.contains($0 / 86_400) } == true)
        #expect((7...14).contains(walker.prestigeTimes.count))
        // Steps pay a real share over three weeks, and never much more than half, even at 10,000. (It
        // swings with how long before the end the last prestige came: 4% to 10% at 5,000 steps.)
        #expect(share > Double(steps) / 200_000)
        #expect(share < 0.6)
        // The first two boosters in the first four days or so and the third about the fifth; the
        // Giga Step Booster about the sixth day; the Mega Step Booster, in the trillions, about the
        // end of the first run or early in the second, and Proof of Stride, the biggest, once the
        // second prestige opens it, about the eighth day. (Since the first tapping upgrades pay
        // less, the second day is slower, and the dearer boosters come a day or two later.)
        #expect([UpgradeID.stepBooster, .upgradedStepBooster].allSatisfy { walker.firstUpgrade[$0].map { $0 < 4.5 * 86_400 } == true })
        #expect(walker.firstUpgrade[.ultimateStepBooster].map { (3.5 * 86_400...5.5 * 86_400).contains($0) } == true)
        #expect(walker.firstUpgrade[.gigaStepBooster].map { (4 * 86_400...7 * 86_400).contains($0) } == true)
        #expect(walker.firstUpgrade[.megaStepBooster].map { (4 * 86_400...10 * 86_400).contains($0) } == true)
        #expect(walker.firstUpgrade[.proofOfStride].map { (6.5 * 86_400...12.5 * 86_400).contains($0) } == true)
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
