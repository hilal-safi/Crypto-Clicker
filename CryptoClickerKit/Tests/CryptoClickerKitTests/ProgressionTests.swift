import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Prestige")
struct PrestigeTests {
    func state(lifetime: Double) -> GameState {
        var state = GameState.make(coins: 5e9, miners: [.server: 40], upgrades: [.coinClicker, .overclocking])
        state.stats.lifetimeCoins = lifetime
        state.stats.runCoins = lifetime
        return state
    }

    /// Lifetime coins worth `points`³ of potential: the first point needs 15 billion coins.
    func cubed(_ points: Double) -> Double { points * points * points * Tuning.prestigeScale }

    @Test func nothingBetWithTheOldRunsTokensSurvivesAPrestige() throws {
        var game = state(lifetime: cubed(10))
        game.tokens = [.bitcoin: 40]
        game.slotsFreeSpins = SlotsFreeSpins(token: .bitcoin, bet: 10, left: 3)
        game.moonRound = MoonRound(token: .bitcoin, bet: 10, crashPoint: 50, autoCashOut: nil)
        let points = game.prestige(at: t0)
        #expect(points == 10)
        #expect(game.tokens.isEmpty)
        #expect(game.slotsFreeSpins == nil)
        #expect(game.moonRound == nil)
        // The free spins can't pay the old run's tokens into the new one: with no tokens, the
        // slots refuse the spin.
        var rng = SeededGenerator(seed: 7)
        let spin = game.spinSlots(.bitcoin, bet: 10, using: &rng)
        #expect(spin == nil)
        #expect(game.tokenCount(.bitcoin) == 0)
        // And it all survives a save: nothing comes back on loading.
        let loaded = try GameCoding.decoder().decode(GameState.self, from: try GameCoding.encoder().encode(game))
        #expect(loaded.slotsFreeSpins == nil && loaded.moonRound == nil && loaded.tokens.isEmpty)
    }

    @Test func potentialGrowsWithTheCubeRootOfLifetimeCoins() {
        #expect(Tuning.prestigeScale == 1e10)
        #expect(state(lifetime: 0).prestigePotential == 0)
        #expect(state(lifetime: cubed(1) - 1).prestigePotential == 0)
        #expect(state(lifetime: cubed(1)).prestigePotential == 1)
        #expect(state(lifetime: cubed(2)).prestigePotential == 2)
        #expect(state(lifetime: cubed(3)).prestigePotential == 3)
        #expect(state(lifetime: cubed(10)).prestigePotential == 10)
        #expect(state(lifetime: Tuning.prestigeScale * 0x1p60).prestigePotential == 1_048_576) // Exactly (2^20)^3 points' worth.
        #expect(state(lifetime: 1e40).prestigePotential == Tuning.maxPrestigePoints)
        #expect(state(lifetime: .infinity).prestigePotential == 0)
        #expect(state(lifetime: 1e300).prestigePotential == Tuning.maxPrestigePoints)
        #expect(state(lifetime: -5).prestigePotential == 0)
    }

    @Test func nextPrestigePoint() {
        // Easy pays half the points, rounded down, so its next point takes two more of potential.
        var easy = state(lifetime: cubed(1))
        easy.runPrestigeMultiplier = Difficulty.easy.prestigeMultiplier
        #expect(easy.claimablePrestigePoints == 0 && easy.nextPrestigePointAt == cubed(2))
        easy.stats.lifetimeCoins = cubed(2)
        #expect(easy.claimablePrestigePoints == 1 && easy.nextPrestigePointAt == cubed(4) && easy.nextPrestigePointProgress == 0)
        easy.stats.lifetimeCoins = (cubed(2) + cubed(4)) / 2
        #expect(approx(easy.nextPrestigePointProgress, 0.5))
        // Whatever the difficulty and what was claimed before, a point comes exactly there.
        for multiplier in Difficulty.allCases.map(\.prestigeMultiplier) {
            for (claimed, lifetime) in [(0, 0.0), (0, cubed(5)), (7, cubed(7)), (7, cubed(9) + 1), (40, cubed(61))] {
                var game = state(lifetime: lifetime)
                game.runPrestigeMultiplier = multiplier
                game.prestigePotentialClaimed = claimed
                let points = game.claimablePrestigePoints, next = game.nextPrestigePointAt
                #expect(next > lifetime)
                game.stats.lifetimeCoins = next * (1 - 1e-9)
                #expect(game.claimablePrestigePoints == points)
                game.stats.lifetimeCoins = next
                #expect(game.claimablePrestigePoints > points)
            }
        }
        #expect(state(lifetime: 0).nextPrestigePointAt == cubed(1))
        #expect(state(lifetime: cubed(2) + 1).nextPrestigePointAt == cubed(3))
    }

    @Test func difficultyChangesThePointsEarned() {
        var normal = state(lifetime: cubed(2))
        #expect(normal.claimablePrestigePoints == 2)
        normal.runPrestigeMultiplier = Difficulty.hard.prestigeMultiplier
        #expect(normal.claimablePrestigePoints == 3)
        normal.runPrestigeMultiplier = Difficulty.easy.prestigeMultiplier
        #expect(normal.claimablePrestigePoints == 1)
    }

    @Test func prestigingResetsTheRunAndKeepsTheRest() {
        var game = state(lifetime: cubed(2))
        game.tokens = [.dogecoin: 3]
        game.blackjackStake = BlackjackStake(token: .dogecoin, amount: 1)
        game.minerUpgrades = [.server: 2]
        game.unlockedGames = [.blackjack]
        game.achievementTiers = ["miner": 3]
        game.offlineMiningLevel = 2
        game.powerUps[.offlineEfficiency] = 2
        game.boost = Boost(multiplier: 7, endsAt: at(60))
        game.difficulty = .hard
        let gained = game.prestige(at: at(100))
        #expect(gained == 2)
        #expect(game.prestigePoints == 2)
        #expect(game.availablePrestigePoints == 2)
        #expect(game.prestigePotentialClaimed == 2)
        #expect(game.coins == 0)
        #expect(game.tokens.isEmpty)
        #expect(game.blackjackStake == nil)
        #expect(game.miners.isEmpty)
        #expect(game.minerUpgrades.isEmpty)
        #expect(game.upgrades.isEmpty)
        #expect(game.boost == nil)
        #expect(game.stats.runCoins == 0)
        #expect(game.stats.lifetimeCoins == cubed(2))
        #expect(game.stats.prestiges == 1)
        #expect(game.unlockedGames == [.blackjack])
        #expect(game.achievementTiers == ["miner": 3])
        #expect(game.offlineMiningLevel == 2) // 7 minutes, under what a prestige leaves: kept.
        #expect(game.powerUpLevel(.offlineEfficiency) == 2) // Power-ups are kept.
        #expect(game.runPrestigeMultiplier == 1.5)
        #expect(game.runStart == at(100))
        #expect(game.lastUpdate == at(100))
        #expect(approx(game.prestigeBonus, 1.1))
        // Nothing new to claim straight away.
        #expect(game.claimablePrestigePoints == 0)
        #expect(game.prestige(at: at(200)) == 0)
        #expect(game.prestigePoints == 2)
    }

    @Test func prestigingWithNothingToClaimChangesNothing() {
        var game = state(lifetime: cubed(1) / 2)
        let before = game
        #expect(game.prestige(at: at(10)) == 0)
        #expect(game == before)
    }

    @Test func onlyNewPotentialCountsAfterAPrestige() {
        var game = state(lifetime: cubed(1))
        #expect(game.prestige(at: t0) == 1)
        game.stats.lifetimeCoins = cubed(2)
        #expect(game.claimablePrestigePoints == 1)
        game.stats.lifetimeCoins = cubed(3)
        #expect(game.claimablePrestigePoints == 2)
    }

    @Test func theEstimateSuggestsAPrestigeOnceItSpeedsThingsUpByHalf() {
        var game = state(lifetime: 0)
        #expect(!game.isPrestigeRecommended)
        game.stats.lifetimeCoins = cubed(11) // 11 points: +55% production.
        #expect(approx(game.prestigeSpeedUp, 1.55))
        #expect(game.isPrestigeRecommended)
        game.prestigePoints = 30 // Production is already ×2.5; 11 more points add only 22%.
        #expect(approx(game.prestigeSpeedUp, 3.05 / 2.5))
        #expect(!game.isPrestigeRecommended)
    }

    @Test func theLastTiersWaitForTheFirstPrestige() {
        var game = GameState.make(miners: [.spaceColony: 1])
        #expect(!game.isRevealed(.lunarBase))
        game.stats.prestiges = 1
        #expect(game.isRevealed(.lunarBase))
        #expect(!game.isRevealed(.asteroidHarvester))
        #expect(MinerID.allCases.filter { $0.prestigesNeeded == 1 } == [.lunarBase, .asteroidHarvester, .galacticHashnet])
        // The last seven wait for the 4th, 7th, 10th, 11th, 13th, 15th and 17th prestiges.
        let last: [MinerID] = [.starForge, .blackHoleRig, .multiverseMiner, .darkMatterDrill, .quasarEngine, .timeCrystalArray, .infinityEngine]
        #expect(last.map(\.prestigesNeeded) == [4, 7, 10, 11, 13, 15, 17])
        #expect(Array(MinerID.allCases.suffix(7)) == last)
        var late = GameState.make(miners: [.galacticHashnet: 1])
        late.stats.prestiges = 3
        #expect(!late.isRevealed(.starForge))
        late.stats.prestiges = 4
        #expect(late.isRevealed(.starForge) && !late.isRevealed(.blackHoleRig))
        late.miners[.starForge] = 1
        #expect(!late.isRevealed(.blackHoleRig))
        late.stats.prestiges = 7
        #expect(late.isRevealed(.blackHoleRig))
        // Each of the last four is a dozen times the one before, for about twelve times the income
        // (from the Star Forge, twice the step of the tiers below), so the newest carry the late game.
        for (cheaper, dearer) in zip(last.dropFirst(2), last.dropFirst(3)) {
            #expect((11.5...12.5).contains(dearer.baseCost / cheaper.baseCost), "\(dearer)")
            #expect(approx(dearer.baseRate / cheaper.baseRate, 12, tolerance: 0.05), "\(dearer)")
        }
        #expect(approx(MinerID.starForge.baseRate / MinerID.galacticHashnet.baseRate, 12, tolerance: 0.5))
        // The Infinity Engine waits for the 17th prestige and a Time Crystal Array.
        late.miners[.timeCrystalArray] = 1
        late.stats.prestiges = 16
        #expect(!late.isRevealed(.infinityEngine))
        late.stats.prestiges = 17
        #expect(late.isRevealed(.infinityEngine))
        late.miners[.timeCrystalArray] = nil
        #expect(!late.isRevealed(.infinityEngine))
    }

    @Test func savesFromTheHardForkVersionKeepTheirPoints() throws {
        // Versions 1 and 2 counted potential against 10 billion coins, version 3 against 11 billion and
        // version 4 against 12.65 billion, versions 5 to 18 against 15 billion; it now takes 10 billion
        // again. What was claimed becomes what the same lifetime coins are worth now, so a save
        // neither gains nor loses points.
        let json = #"{"forks": 4, "forkPointsClaimed": 5, "runForkMultiplier": 1.5, "stats": {"forksPerformed": 2}}"#
        let state = try GameCoding.decoder().decode(GameState.self, from: Data(json.utf8))
        #expect(state.prestigePoints == 4)
        #expect(state.prestigePotentialClaimed == 5)
        #expect(state.runPrestigeMultiplier == 1.5)
        #expect(state.stats.prestiges == 2)
        #expect(state.prestigePointsSpent == 0)
        let version2 = #"{"version": 2, "forkPointsClaimed": 5}"#
        #expect(try GameCoding.decoder().decode(GameState.self, from: Data(version2.utf8)).prestigePotentialClaimed == 5)
        let version3 = #"{"version": 3, "forkPointsClaimed": 5}"#
        #expect(try GameCoding.decoder().decode(GameState.self, from: Data(version3.utf8)).prestigePotentialClaimed == 5)
        let version3Big = #"{"version": 3, "forkPointsClaimed": 100}"#
        #expect(try GameCoding.decoder().decode(GameState.self, from: Data(version3Big.utf8)).prestigePotentialClaimed == 103)
        let version4 = #"{"version": 4, "forkPointsClaimed": 5}"#
        #expect(try GameCoding.decoder().decode(GameState.self, from: Data(version4.utf8)).prestigePotentialClaimed == 5)
        let version4Big = #"{"version": 4, "forkPointsClaimed": 100}"#
        #expect(try GameCoding.decoder().decode(GameState.self, from: Data(version4Big.utf8)).prestigePotentialClaimed == 108)
        for version in [5, 18] {
            let json = #"{"version": \#(version), "forkPointsClaimed": 100}"#
            #expect(try GameCoding.decoder().decode(GameState.self, from: Data(json.utf8)).prestigePotentialClaimed == 114)
        }
        let current = #"{"version": 19, "forkPointsClaimed": 5}"#
        #expect(try GameCoding.decoder().decode(GameState.self, from: Data(current.utf8)).prestigePotentialClaimed == 5)
    }
}

extension PrestigeTests {
    @Test func pointsAddFivePercentEachToFiftyThenWithTheirSquareRoot() {
        #expect(Tuning.prestigeFullPoints == 50)
        #expect(approx(Tuning.prestigeGain(points: 0), 0))
        #expect(approx(Tuning.prestigeGain(points: 10), 0.5))
        #expect(approx(Tuning.prestigeGain(points: 50), 2.5))
        #expect(approx(Tuning.prestigeGain(points: 200), 5))
        #expect(approx(Tuning.prestigeGain(points: 5_000), 25))
        #expect(approx(Tuning.prestigeGain(points: -3), 0))
        // No step at fifty, and always more for more points.
        #expect(abs(Tuning.prestigeGain(points: 50.0001) - Tuning.prestigeGain(points: 50)) < 1e-4)
        #expect((1...1_000).allSatisfy { Tuning.prestigeGain(points: Double($0)) > Tuning.prestigeGain(points: Double($0 - 1)) })
        var game = GameState.make()
        game.prestigePoints = 200
        #expect(approx(game.prestigeBonus, 6))
        #expect(approx(game.prestigeGain(200), 5))
        // A prestige is suggested once its points would make production 1.85 times as fast: from
        // 200 points (×6) to ×11.1, which takes 817 points in all.
        game.stats.prestiges = 1
        #expect(game.prestigePointsToRecommend == 617)
        #expect(Tuning.prestigeGain(points: 817) >= 10.1 && Tuning.prestigeGain(points: 816) < 10.1)
        // The same up to the 8th; then a little less each time, so the gaps stay even: 1.7 times as
        // fast after nine (×6 to ×10.2, 678 points in all), and from the 15th on 1.25 times (×6 to
        // ×7.5, 338 points in all).
        game.stats.prestiges = 7
        #expect(game.prestigePointsToRecommend == 617)
        #expect(zip(Tuning.prestigeSpeedUps.dropFirst(), Tuning.prestigeSpeedUps.dropFirst(2)).allSatisfy { $0 >= $1 })
        game.stats.prestiges = 9
        #expect(game.prestigePointsToRecommend == 478)
        #expect(Tuning.prestigeGain(points: 678) >= 9.2 && Tuning.prestigeGain(points: 677) < 9.2)
        game.stats.prestiges = 14
        #expect(game.prestigePointsToRecommend == 138)
        #expect(Tuning.prestigeGain(points: 338) >= 6.5 - 1e-9 && Tuning.prestigeGain(points: 337) < 6.5)
        game.stats.prestiges = 40
        #expect(game.prestigePointsToRecommend == 138)
        // Watch-safe at the most points there can be.
        game.prestigePoints = Tuning.maxPrestigePoints
        #expect(game.prestigeBonus.isFinite && game.prestigePointsToRecommend >= 1)
    }
}

@Suite("Perks")
struct PerkTests {
    func rich(points: Int) -> GameState {
        var game = GameState.make()
        game.prestigePoints = points
        return game
    }

    @Test func perksCostPointsAndNeedTheirPrerequisite() {
        var game = rich(points: 30)
        #expect(!game.canBuy(.blueprints)) // Needs Head Start first.
        #expect(game.buyPerk(.blueprints) == false)
        #expect(game.buyPerk(.headStart) == true)
        #expect(game.buyPerk(.headStart) == false) // Owned already.
        #expect(game.buyPerk(.blueprints) == true)
        #expect(game.availablePrestigePoints == 30 - 1 - 25)
        #expect(game.buyPerk(.marketInsider) == false) // 4 points left, it costs 8.
        #expect(game.perks == [.headStart, .blueprints])
    }

    @Test func spendingPointsNeverLowersTheProductionBonus() {
        var game = rich(points: 40)
        let bonus = game.prestigeBonus
        #expect(approx(bonus, 3))
        #expect(game.buyPerk(.headStart) == true)
        #expect(game.buyPerk(.blueprints) == true)
        #expect(game.prestigeBonus == bonus)
    }

    @Test func everyPerkIsReachableAndPricedInOrder() {
        for perk in PerkID.allCases {
            #expect(perk.cost > 0)
            if let required = perk.requires {
                #expect(required.cost < perk.cost)
                #expect(required.branch == perk.branch)
            }
        }
        #expect(PerkID.allCases.reduce(0) { $0 + $1.cost } == 65_748_805)
        // Each perk costs no more than twice the one before it, up to the six for the late game, which
        // follow the points: they grow two or three times with each prestige there.
        let costs = PerkID.allCases.map(\.cost).sorted()
        for (cheaper, dearer) in zip(costs, costs.dropFirst()) where dearer <= 24_000 { #expect(dearer <= cheaper * 2) }
        #expect(costs.suffix(6) == [200_000, 1_000_000, 2_500_000, 7_000_000, 15_000_000, 40_000_000])
    }

    @Test func seasonPassKeepsStepAndMiniGameUpgrades() {
        var game = rich(points: 10_000)
        game.perks = [.seasonPass]
        game.upgrades = [.coinClicker, .overclocking, .stepBooster, .bonusReward1, .bonusReward4]
        game.stats.lifetimeCoins = 1e18
        #expect(game.prestige(at: t0) > 0)
        #expect(game.upgrades == [.stepBooster, .bonusReward1, .bonusReward4])
    }

    @Test func grandStartGivesAHundredOfTheFirstEightMiners() {
        var game = rich(points: 10_000)
        game.perks = [.headStart, .biggerHeadStart, .flyingStart, .grandStart]
        game.stats.lifetimeCoins = 1e18
        #expect(game.prestige(at: t0) > 0)
        #expect(MinerID.allCases.filter { game.owned($0) == 100 } == Array(MinerID.allCases.prefix(8)))
        #expect(game.totalMiners == 800)
    }

    @Test func openingBellStartsEveryRunWithABullRun() {
        var game = rich(points: 10_000)
        game.perks = [.bullMarket, .openingBell]
        game.powerUps[.bullRunBooster] = 4
        game.stats.lifetimeCoins = 1e18
        #expect(game.boost == nil)
        #expect(game.prestige(at: t0) > 0)
        #expect(game.activeBoost(at: at(599))?.multiplier == 9) // Bull Run Booster kept half its levels.
        #expect(game.activeBoost(at: at(601)) == nil)
    }

    @Test func veteranAddsProductionForEveryPrestigeUpToFifty() {
        var game = GameState.make(miners: [.server: 10])
        let plain = game.baseProduction
        game.perks = [.veteran]
        #expect(game.baseProduction == plain)
        for (prestiges, factor) in [(1, 1.03), (20, 1.6), (50, 2.5), (5_000, 2.5)] {
            game.stats.prestiges = prestiges
            #expect(approx(game.baseProduction, plain * factor), "\(prestiges) prestiges")
        }
        // The Shop counts the next prestige's share in the speed it promises.
        game.stats.prestiges = 10
        game.stats.lifetimeCoins = 1e15
        let promised = game.prestigeSpeedUp, before = game.prestigeBonus
        #expect(game.prestige(at: t0) > 0)
        #expect(approx(game.prestigeBonus / before, promised))
    }

    @Test func unbrokenHalvesACombosTapsInsteadOfEndingIt() {
        var game = GameState.make()
        game.powerUps = [.comboBooster: 16, .comboKeeper: 2] // ×15, with a second between taps.
        let top = game.comboTapsToMax
        #expect(game.comboStreak(top, after: 0.9) == top && game.comboStreak(top, after: 1.1) == 0)
        game.perks = [.unbroken]
        #expect(game.comboStreak(top, after: 0.9) == top)
        #expect(game.comboStreak(top, after: 1.1) == top / 2)
        #expect((7.5...8.5).contains(game.comboMultiplier(streak: top / 2)))
        #expect(game.comboStreak(top, after: 2.1) == top / 4) // Another missed beat, half again.
        #expect(game.comboStreak(top * 10, after: 1.1) == top / 2) // Taps past the top don't pile up.
        #expect(game.comboStreak(top, after: 3_600) == 0 && game.comboStreak(1, after: 1.1) == 0)
        #expect(game.comboStreak(40, after: -5) == 40) // The clock moved back.
    }

    @Test func oneTapInFiftyIsGolden() {
        var game = GameState.make(miners: [.server: 10], upgrades: [.neuralInterface])
        #expect(!(1...1_000).contains { game.isGoldenTap($0) })
        game.perks = [.goldenTouch]
        let golden = (1...100_000).filter { game.isGoldenTap($0) }
        #expect((1_850...2_150).contains(golden.count))
        let first = golden[0], value = game.tapValue(at: t0)
        game.stats.taps = first - 1
        #expect(game.tap(at: t0) == value * 25)
        #expect(game.stats.bestTap == value * 25)
        #expect(game.tap(at: t0) == (golden[1] == first + 1 ? value * 25 : value))
        // Many at once (from the watch, say) pay the same as one by one.
        var one = game, many = game
        for _ in 0..<500 { one.tap(at: t0) }
        many.tap(count: 500, at: t0)
        #expect(approx(one.coins, many.coins) && one.stats.taps == many.stats.taps)
    }

    @Test func keepPerksSurviveAPrestige() {
        var game = rich(points: 10_000)
        for perk in [PerkID.headStart, .blueprints, .engineeringTeam, .strongFingers, .muscleMemory] {
            #expect(game.buyPerk(perk) == true)
        }
        game.upgrades = [.coinClicker, .overclocking, .stepBooster, .bonusReward1]
        game.minerUpgrades = [.desktop: 3]
        game.stats.lifetimeCoins = 1e13
        #expect(game.prestige(at: t0) > 0)
        #expect(game.upgrades == [.coinClicker, .overclocking]) // Tapping and production kept.
        #expect(game.minerUpgrades == [.desktop: 3])
        #expect(game.miners == [.chromebook: 10, .desktop: 10, .gpuRig: 5]) // Head Start.
        #expect(game.stats.maxOwned[.chromebook] == 10)
    }

    @Test func startPerksGiveEachRunMoreMiners() {
        var game = rich(points: 100_000)
        #expect(game.startingMiners.isEmpty)
        #expect(game.buyPerk(.biggerHeadStart) == false) // Head Start comes first.
        #expect(game.buyPerk(.headStart) == true)
        #expect(game.startingMiners == [.chromebook: 10, .desktop: 10, .gpuRig: 5])
        #expect(game.buyPerk(.flyingStart) == false) // And Bigger Head Start before Flying Start.
        #expect(game.buyPerk(.biggerHeadStart) == true)
        #expect(game.startingMiners == [.chromebook: 25, .desktop: 25, .gpuRig: 20, .server: 10, .dataCenter: 5])
        #expect(game.buyPerk(.flyingStart) == true)
        let flying: [MinerID: Int] = [.chromebook: 50, .desktop: 50, .gpuRig: 50, .server: 50, .dataCenter: 50,
                                      .mineCenter: 25, .robotAssistant: 25]
        #expect(game.startingMiners == flying)
        game.miners = [.aiMiner: 3]
        game.stats.lifetimeCoins = 1e13
        #expect(game.prestige(at: t0) > 0)
        #expect(game.miners == flying)
        #expect(game.stats.maxOwned[.robotAssistant] == 25)
        // HODL waits for Engineering Team.
        #expect(game.buyPerk(.hodl) == false)
        #expect(game.buyPerk(.blueprints) && game.buyPerk(.engineeringTeam) && game.buyPerk(.hodl))
    }

    @Test func miningPerks() {
        var game = rich(points: 25_000)
        // The Data Center: no opening discount to keep out of the sums.
        #expect(game.price(of: .dataCenter, quantity: 3) == GameState.wholePrice(MinerID.dataCenter.baseCost * (pow(1.15, 3) - 1) / 0.15))
        #expect(game.buyPerk(.headStart) == true)
        #expect(game.buyPerk(.bulkDiscount) == true)
        #expect(game.price(of: .dataCenter, quantity: 3) == GameState.wholePrice(MinerID.dataCenter.baseCost * 0.9 * (pow(1.15, 3) - 1) / 0.15))
        game.achievementTiers = ["miner": 3]
        #expect(approx(game.achievementBonus, 1.03))
        #expect(game.buyPerk(.compoundInterest) == true)
        #expect(approx(game.achievementBonus, 1.06))
    }

    @Test func tappingPerks() {
        var game = rich(points: 10_000)
        game.upgrades = [.automatedClicker]
        let tap = game.tapValue(at: t0)
        let strength = game.autoTapStrength
        #expect(game.buyPerk(.strongFingers) == true)
        #expect(abs(game.tapValue(at: t0) - tap * 1.5) <= 1) // Both whole coins.
        #expect(game.comboTapsToMax == 45 && game.comboMaxMultiplier == 2)
        #expect(game.buyPerk(.comboMaster) == true)
        // Twice as fast (2.2 taps a step), and up to ×3: twenty steps of 0.1.
        #expect(game.comboTapsToMax == 45 && game.comboMaxMultiplier == 3)
        #expect(game.comboSpeed == 2)
        #expect(game.buyPerk(.muscleMemory) == true)
        #expect(game.buyPerk(.autoClickerPro) == true)
        #expect(game.autoTapStrength == strength * 2)
    }

    @Test func fortunePerks() {
        var game = rich(points: 10_000)
        #expect(game.airdropInterval == 180...360 && game.airdropLifetime == 20)
        #expect(game.buyPerk(.airdropRadar) == true)
        #expect(game.airdropInterval == 120...240 && game.airdropLifetime == 30)
        #expect(game.bullRunDuration == 60)
        #expect(game.buyPerk(.bullMarket) == true)
        #expect(game.bullRunDuration == 120)
        #expect(approx(game.whaleChance, 0.05))
        #expect(game.buyPerk(.whaleWatcher) == true)
        #expect(approx(game.whaleChance, 0.15))
        #expect(approx(game.marketSellRate, 0.9))
        #expect(game.buyPerk(.marketInsider) == true)
        #expect(game.marketSellRate == 1)
        for perk in [PerkID.arcadeChampion, .marathon, .luckyStreak] { #expect(game.buyPerk(perk) == true) }
        #expect(game.miniGameMultiplier == 1.5)
        #expect(game.stepMultiplier == 2)
        #expect(game.dailyRewardMultiplier == 2)
    }
}

@Suite("Miner Mk upgrades")
struct MinerUpgradeTests {
    @Test func upgradesAppearAtOwnedCountsAndTripleTheMiner() {
        var game = GameState.make(coins: 1e9, miners: [.desktop: 19])
        #expect(game.availableMinerUpgrade(.desktop) == nil)
        game.miners[.desktop] = 20
        let next = game.availableMinerUpgrade(.desktop)
        #expect(next?.level == 0)
        #expect(next?.price == GameState.wholePrice(MinerID.desktop.baseCost * pow(1.15, 20) * 10))
        let rate = game.rate(of: .desktop)
        #expect(game.buyMinerUpgrade(.desktop) == true)
        #expect(game.minerUpgradeLevel(.desktop) == 1)
        #expect(game.rate(of: .desktop) == rate * 3)
        #expect(Tuning.minerUpgradeMultiplier == 3)
        #expect(game.stats.minerUpgradesBought == 1)
        #expect(game.availableMinerUpgrade(.desktop) == nil) // Mk III needs 50.
        game.miners[.desktop] = 50
        #expect(game.availableMinerUpgrade(.desktop)?.level == 1)
    }

    @Test func theLastUpgradeIsMkTen() {
        // Mk II at 20 owned, then at 50, 80, 100, 150, 200, 300, 400 and 500: nine upgrades.
        #expect(Tuning.minerUpgradeThresholds == [20, 50, 80, 100, 150, 200, 300, 400, 500])
        var game = GameState.make(coins: 1e60, miners: [.chromebook: 600])
        var bought = 0
        while game.buyMinerUpgrade(.chromebook) { bought += 1 }
        #expect(bought == 9)
        #expect(game.availableMinerUpgrade(.chromebook) == nil)
        #expect(game.rate(of: .chromebook) == 600 * MinerID.chromebook.baseRate * GameState.milestoneMultiplier(owned: 600) * 19_683) // 3^9
        #expect(MinerID.gpuRig.upgradeName(level: 0) == "GPU Rig Mk II")
        #expect(MinerID.gpuRig.upgradeName(level: 4) == "GPU Rig Mk VI")
        #expect(MinerID.gpuRig.upgradeName(level: 8) == "GPU Rig Mk X")
    }

    @Test func upgradesNeedTheCoins() {
        var game = GameState.make(coins: 10, miners: [.desktop: 20])
        #expect(game.buyMinerUpgrade(.desktop) == false)
        #expect(game.minerUpgradeLevel(.desktop) == 0)
        #expect(game.coins == 10)
    }
}

@Suite("Combos")
struct ComboTests {
    @Test func theMultiplierClimbsATenthEveryFourAndAHalfTaps() {
        let game = GameState.make()
        #expect(game.comboMultiplier(streak: 0) == 1)
        #expect(game.comboMultiplier(streak: 1) == 1)
        // 4.4 taps for each +0.1, 10% slower than it was: ×1.1 on the 6th tap, ×1.5 on the 23rd.
        #expect(game.comboMultiplier(streak: 5) == 1)
        #expect(game.comboMultiplier(streak: 6) == 1.1)
        #expect(game.comboMultiplier(streak: 22) == 1.4)
        #expect(game.comboMultiplier(streak: 23) == 1.5)
        #expect(game.comboMultiplier(streak: 44) == 1.9)
        #expect(game.comboMultiplier(streak: 45) == 2)
        #expect(game.comboMultiplier(streak: 500) == 2)
        #expect(game.comboTapsToMax == 45)
        // Every value is an exact tenth.
        for streak in 1...60 {
            let value = game.comboMultiplier(streak: streak)
            #expect((value * 10).rounded() / 10 == value)
        }
    }

    @Test func combosMultiplyTapsAndAreRecorded() {
        var game = GameState.make(upgrades: [.coinClicker]) // 2 coins per tap.
        #expect(game.tap(at: t0) == 2)
        #expect(game.tap(at: t0, combo: 45) == 4)
        #expect(game.tap(at: t0, combo: 15) == 3) // 2 × 1.3 = 2.6, paid as a whole 3.
        #expect(game.stats.bestCombo == 45)
        #expect(game.stats.bestTap == 4)
        #expect(game.stats.taps == 3)
    }

    @Test func comboPowerUpsRaiseTheTopToThirteenAndBuildUpToFiveAndAHalfTimesFaster() {
        var game = GameState.make()
        game.powerUps = [.comboBooster: 6]
        #expect(game.comboMaxMultiplier == 5) // Half a step a level to ×5...
        game.powerUps[.comboBooster] = 7
        #expect(game.comboMaxMultiplier == 6) // ...then a whole one...
        game.powerUps[.comboBooster] = 11
        #expect(game.comboMaxMultiplier == 10) // ...to ×10 at the 11th.
        #expect(game.comboMultiplier(streak: 397) == 10) // 90 steps × 4.4 taps, plus the first.
        #expect(game.comboMultiplier(streak: 396) == 9.9)
        game.powerUps[.quickCombos] = 6
        #expect(game.comboSpeed == 4)
        #expect(abs(game.comboTapsPerStep - 1.1) < 1e-12)
        #expect(game.comboTapsToMax == 100)
        #expect(game.comboMultiplier(streak: 100) == 10)
        // Combo Master doubles the speed again, and never lowers the top.
        game.perks = [.comboMaster]
        #expect(game.comboSpeed == 8)
        #expect(game.comboMaxMultiplier == 10)
        // Its late levels go on to ×15, Quick Combos' to 6 times as fast and Combo Keeper's to 3s.
        game.powerUps = [.comboBooster: 16, .quickCombos: 10, .comboKeeper: 12]
        game.perks = []
        #expect(game.comboMaxMultiplier == 15)
        #expect(game.comboSpeed == 6)
        #expect(approx(game.comboWindow, 3))
        // Levels beyond the last count as the last.
        game.powerUps = [.comboBooster: 99]
        #expect(game.comboMaxMultiplier == 15)
        #expect(PowerUpID.comboBooster.maxLevel == 16)
        #expect(PowerUpID.quickCombos.maxLevel == 10 && PowerUpID.comboKeeper.maxLevel == 12)
        #expect((0...16).map { PowerUpID.biggestCombo(boosterLevel: $0) } == [2, 2.5, 3, 3.5, 4, 4.5, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15])
    }

    @Test func powerUpsAreBoughtLevelByLevelAndHalvedByAPrestige() throws {
        var game = GameState.make(coins: 1e15)
        #expect(!game.isRevealed(.comboBooster) && !game.isRevealed(.quickCombos))
        game.stats.lifetimeCoins = 1e15
        #expect(game.isRevealed(.comboBooster) && game.isRevealed(.quickCombos))
        let first = try #require(game.powerUpPrice(.comboBooster))
        // The tapping power-ups cost less than the Shop's usual price: 10% off twice, then 20% more
        // off their first stretch of levels and 10% more off the late one.
        #expect(first == Tuning.shopPrice(Tuning.comboBoosterBaseCost, adjustedBy: 0.81 * 0.8))
        #expect(approx(first, Tuning.shopPrice(Tuning.comboBoosterBaseCost) * 0.648, tolerance: 1e-4))
        let bought = game.buyPowerUp(.comboBooster)
        #expect(bought)
        #expect(game.powerUpLevel(.comboBooster) == 1 && game.comboMaxMultiplier == 2.5)
        #expect(game.coins == 1e15 - first)
        #expect(game.powerUpPrice(.comboBooster) == Tuning.shopPrice(Tuning.comboBoosterBaseCost * Tuning.comboBoosterCostGrowth, adjustedBy: 0.81 * 0.8))
        while game.powerUpLevel(.comboBooster) < 6 && game.buyPowerUp(.comboBooster) {}
        #expect(game.powerUpLevel(.comboBooster) == 6 && game.comboMaxMultiplier == 5)
        // Its last five levels (Combo Overdrive's, before the two were one) cost what those did:
        // from 10 billion (list), ten times more each.
        let seventh = try #require(game.powerUpPrice(.comboBooster))
        #expect(seventh == Tuning.shopPrice(Tuning.comboBoosterTopBaseCost, adjustedBy: 0.81 * 0.9))
        #expect(approx(seventh, 14_201_649_000 * 0.9, tolerance: 1e-6))
        let seventhBought = game.buyPowerUp(.comboBooster)
        #expect(seventhBought && game.comboMaxMultiplier == 6)
        #expect(game.powerUpPrice(.comboBooster) == Tuning.shopPrice(Tuning.comboBoosterTopBaseCost * 10, adjustedBy: 0.81 * 0.9))
        while game.powerUpLevel(.comboBooster) < 11 && game.buyPowerUp(.comboBooster) {}
        #expect(game.comboMaxMultiplier == 10)
        // Its three late levels (×11 to ×13) carry on ten times dearer each: 1.3, 13 and 128
        // quadrillion.
        #expect(game.powerUpPrice(.comboBooster) == Tuning.shopPrice(Tuning.comboBoosterTopBaseCost * 1e5, adjustedBy: 0.81 * 0.9))
        game.coins = 1e18
        while game.powerUpLevel(.comboBooster) < 14 && game.buyPowerUp(.comboBooster) {}
        // Its two last levels (×14 and ×15) carry on ten times dearer: 1.3 and 13 quintillion.
        #expect(game.powerUpPrice(.comboBooster) == Tuning.shopPrice(Tuning.comboBoosterTopBaseCost * 1e8, adjustedBy: 0.81 * 0.9))
        game.coins = 1e20
        while game.buyPowerUp(.comboBooster) {}
        #expect(game.powerUpLevel(.comboBooster) == 16 && game.powerUpPrice(.comboBooster) == nil)
        while game.powerUpLevel(.quickCombos) < 9 && game.buyPowerUp(.quickCombos) {}
        // Quick Combos' last carries on a hundred times dearer too: 1.3 quintillion.
        #expect(game.powerUpPrice(.quickCombos) == Tuning.shopPrice(Tuning.quickCombosTopBaseCost * 1e6, adjustedBy: 0.81 * 0.9))
        while game.buyPowerUp(.quickCombos) {}
        #expect(game.comboMaxMultiplier == 15 && game.comboSpeed == 6)
        #expect(game.stats.powerUpLevelsBought == 26)
        // A prestige halves them, rounded up: Combo Booster's 16 levels to 8 (×7) and Quick
        // Combos' 10 to 5. What's left is saved with the game.
        #expect(game.prestige(at: at(10)) > 0)
        #expect(game.powerUpLevel(.comboBooster) == 8 && game.comboMaxMultiplier == 7)
        #expect(game.powerUpLevel(.quickCombos) == 5)
        let loaded = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(loaded.powerUps == game.powerUps)
        // Not enough coins: nothing changes.
        var poor = GameState.make(coins: 10)
        poor.stats.lifetimeCoins = 1e6
        let tried = poor.buyPowerUp(.comboBooster)
        #expect(!tried && poor.powerUpLevel(.comboBooster) == 0 && poor.coins == 10)
    }

    @Test func powerUpTextReadsTheirEffects() {
        #expect(PowerUpID.comboBooster.effect(atLevel: 3) == "Biggest combo ×3.5")
        #expect(PowerUpID.comboBooster.effect(atLevel: 7) == "Biggest combo ×6")
        #expect(PowerUpID.comboBooster.effect(atLevel: 11) == "Biggest combo ×10")
        #expect(PowerUpID.comboBooster.effect(atLevel: 14) == "Biggest combo ×13")
        #expect(PowerUpID.comboBooster.effect(atLevel: 16) == "Biggest combo ×15")
        #expect(PowerUpID.airdropMagnet.effect(atLevel: 2) == "Coin and whale airdrops pay 1.4× as much")
        #expect(PowerUpID.bullRunBooster.effect(atLevel: 5) == "Bull Runs multiply production ×12")
        #expect(PowerUpID.quickCombos.effect(atLevel: 2) == "Combos build 2× as fast")
        #expect(PowerUpID.comboKeeper.effect(atLevel: 2) == "Combos wait 1s between taps")
        #expect((0...3).map(PowerUpID.tapBooster.value) == ["×1", "×1.45", "×2.1", "×3"])
        #expect(PowerUpID.tapBooster.effect(atLevel: 1) == "Your own taps earn 1.45× as much")
        #expect(PowerUpID.tapBooster.summary == "Your own taps earn more, up to 3×.")
        #expect(PowerUpID.comboBooster.summary.contains("×15"))
        #expect(PowerUpID.quickCombos.summary.contains("6×"))
        #expect(PowerUpID.comboKeeper.summary.contains("3s"))
        #expect(PowerUpID.airdropMagnet.summary.contains("2×"))
        #expect(PowerUpID.bullRunBooster.summary.contains("×12"))
        // The Shop's Now and Next show the value alone.
        #expect(PowerUpID.comboBooster.value(atLevel: 0) == "×2")
        #expect(PowerUpID.comboBooster.value(atLevel: 3) == "×3.5")
        #expect(PowerUpID.quickCombos.value(atLevel: 4) == "3× as fast")
        #expect(PowerUpID.comboKeeper.value(atLevel: 0) == "0.6s")
        #expect(PowerUpID.comboKeeper.value(atLevel: 1) == "0.8s")
        #expect(PowerUpID.comboKeeper.value(atLevel: 8) == "2.2s")
        #expect(PowerUpID.comboKeeper.value(atLevel: 11) == "2.8s")
        #expect(PowerUpID.comboKeeper.value(atLevel: 12) == "3s")
        #expect(PowerUpID.comboKeeper.value(atLevel: 15) == "3s") // Never past the last level.
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 1) == "5.5%")
        #expect(PowerUpID.airdropMagnet.value(atLevel: 0) == "1× as much")
        #expect(PowerUpID.bullRunBooster.value(atLevel: 0) == "×7")
        // The Shop's bar writes its ends the same way.
        #expect(PowerUpID.comboBooster.valueText(PowerUpID.comboBooster.amount(atLevel: 16)) == "×15")
        #expect(PowerUpID.quickCombos.valueText(1) == "1× as fast")
    }

    @Test func comboKeeperGivesMoreTimeBetweenTapsUpTo3Seconds() throws {
        var game = GameState.make(coins: 1e15)
        game.stats.lifetimeCoins = 1e15
        #expect(game.comboWindow == Tuning.comboWindow)
        #expect(game.isRevealed(.comboKeeper))
        let first = try #require(game.powerUpPrice(.comboKeeper))
        #expect(first == Tuning.shopPrice(Tuning.comboKeeperBaseCost, adjustedBy: 0.81 * 0.8))
        let bought = game.buyPowerUp(.comboKeeper)
        #expect(bought)
        #expect(approx(game.comboWindow, 0.8))
        while game.powerUpLevel(.comboKeeper) < 8 && game.buyPowerUp(.comboKeeper) {}
        #expect(approx(game.comboWindow, 2.2))
        // Four late levels, from 10 trillion (list) and a hundred times dearer each.
        #expect(game.powerUpPrice(.comboKeeper) == Tuning.shopPrice(Tuning.comboKeeperTopBaseCost, adjustedBy: 0.81 * 0.9))
        game.coins = 1e18
        while game.powerUpLevel(.comboKeeper) < 11 && game.buyPowerUp(.comboKeeper) {}
        #expect(approx(game.comboWindow, 2.8))
        // The last one, 13 quintillion.
        #expect(game.powerUpPrice(.comboKeeper) == Tuning.shopPrice(Tuning.comboKeeperTopBaseCost * 1e6, adjustedBy: 0.81 * 0.9))
        game.coins = 2e19
        while game.buyPowerUp(.comboKeeper) {}
        #expect(game.powerUpLevel(.comboKeeper) == 12)
        #expect(approx(game.comboWindow, 3))
        #expect(game.powerUpPrice(.comboKeeper) == nil)
        // A prestige halves its levels, rounded up, unless HODL keeps them.
        var kept = game
        kept.perks = [.hodl]
        #expect(game.prestige(at: at(10)) > 0)
        #expect(game.powerUpLevel(.comboKeeper) == 6 && approx(game.comboWindow, 1.8))
        #expect(kept.prestige(at: at(10)) > 0)
        #expect(approx(kept.comboWindow, 3))
    }
}

@Suite("Difficulty")
struct DifficultyTests {
    @Test func aFreshRunTakesTheNewPrestigeMultiplier() {
        var game = GameState.make()
        game.setDifficulty(.hard)
        #expect(game.difficulty == .hard)
        #expect(game.runPrestigeMultiplier == 1.5)
        game.setDifficulty(.easy)
        #expect(game.runPrestigeMultiplier == 0.5)
        game.setDifficulty(.normal)
        #expect(game.runPrestigeMultiplier == 1)
    }

    @Test func midRunChangesNeverRaiseThePrestigeMultiplier() {
        var game = GameState.make(miners: [.chromebook: 1])
        game.setDifficulty(.easy)
        #expect(game.runPrestigeMultiplier == 0.5)
        game.setDifficulty(.hard)
        #expect(game.difficulty == .hard)
        #expect(game.runPrestigeMultiplier == 0.5)
    }

    @Test func earningsAloneAlsoLockTheMultiplier() {
        var game = GameState.make()
        game.stats.runCoins = 5_000
        game.setDifficulty(.hard)
        #expect(game.runPrestigeMultiplier == 1)
    }

    @Test func aPrestigeStartsTheNextRunAtTheCurrentDifficulty() {
        var game = GameState.make(miners: [.chromebook: 1])
        game.setDifficulty(.easy)
        game.setDifficulty(.hard)
        game.stats.lifetimeCoins = 1e12
        game.prestige(at: t0)
        #expect(game.runPrestigeMultiplier == 1.5)
    }
}

@Suite("Airdrops")
struct AirdropTests {
    @Test func theRollDecidesWhatAnAirdropHolds() {
        var game = GameState.make()
        #expect(game.airdropKind(roll: 0) == .whale)
        #expect(game.airdropKind(roll: 0.049) == .whale)
        #expect(game.airdropKind(roll: 0.05) == .bullRun)
        #expect(game.airdropKind(roll: 0.349) == .bullRun)
        #expect(game.airdropKind(roll: 0.35) == .coins)
        #expect(game.airdropKind(roll: 0.999) == .coins)
        game.perks = [.airdropRadar, .whaleWatcher]
        #expect(game.airdropKind(roll: 0.149) == .whale)
        #expect(game.airdropKind(roll: 0.449) == .bullRun)
    }

    @Test func aBullRunBoostsProduction() {
        var game = GameState.make(miners: minersEarning(20)) // 20 coins per second.
        let reward = game.claimAirdrop(.bullRun, at: at(5))
        #expect(reward == .bullRun(multiplier: 7, duration: 60))
        #expect(game.boost == Boost(multiplier: 7, endsAt: at(65)))
        #expect(game.stats.airdrops == 1)
        #expect(approx(game.production(at: at(10)), 140))
        game.perks = [.airdropRadar, .bullMarket]
        #expect(game.claimAirdrop(.bullRun, at: at(10)) == .bullRun(multiplier: 7, duration: 120))
        #expect(game.boost?.endsAt == at(130))
    }

    @Test func bullRunsNeverShortenARunningBoost() {
        var game = GameState.make()
        game.boost = Boost(multiplier: 7, endsAt: at(100))
        game.claimAirdrop(.bullRun, at: at(10))
        #expect(game.boost?.endsAt == at(100))
        game.claimAirdrop(.bullRun, at: at(90))
        #expect(game.boost?.endsAt == at(150))
    }

    @Test func coinDropsPayAShareOfTheBankWithinIncomeLimits() {
        var rich = GameState.make(coins: 1e6, miners: minersEarning(10)) // 10 coins per second.
        #expect(rich.claimAirdrop(.coins, at: t0) == .coins(9_000)) // Capped at 15 minutes of income.
        #expect(rich.coins == 1e6 + 9_000)
        #expect(rich.stats.earnedFromAirdrops == 9_000)

        var saver = GameState.make(coins: 20_000, miners: minersEarning(10))
        #expect(saver.claimAirdrop(.coins, at: t0) == .coins(3_000)) // 15% of the bank.

        var broke = GameState.make(coins: 100, miners: minersEarning(10))
        #expect(broke.claimAirdrop(.coins, at: t0) == .coins(300)) // At least 30 seconds of income.
    }

    @Test func whalesPayAnHourOfIncome() {
        var game = GameState.make(coins: 1e12, miners: minersEarning(10)) // 10 coins per second.
        game.stats.runCoins = 1e6
        #expect(game.claimAirdrop(.whale, at: t0) == .whale(36_000))
        #expect(game.stats.whaleAirdrops == 1)
        #expect(game.stats.airdrops == 1)
        #expect(game.stats.earnedFromAirdrops == 36_000)
    }

    @Test func anEarlyWhalePaysNoMoreThanTheRunHasMined() {
        var early = GameState.make(miners: minersEarning(10)) // 10 coins per second.
        early.stats.runCoins = 5_000
        // Not an hour (36,000): at most what the run has mined so far, so it can't skip the opening.
        #expect(early.whaleAmount == 5_000)
        #expect(early.claimAirdrop(.whale, at: t0) == .whale(5_000))
        // Never less than an ordinary airdrop's 30 seconds of income.
        #expect(GameState.make(miners: minersEarning(10)).whaleAmount == 300)
    }

    @Test func airdropsAreLoggedCaughtOrMissed() throws {
        var game = GameState.make(coins: 1e12, miners: minersEarning(10)) // 10 coins per second.
        game.stats.runCoins = 1e6
        game.claimAirdrop(.coins, at: at(1))
        game.claimAirdrop(.whale, at: at(2))
        game.claimAirdrop(.bullRun, at: at(3))
        game.missAirdrop(.whale, at: at(4))
        #expect(game.recentAirdrops == [
            AirdropLog(kind: .coins, date: at(1), caught: true, coins: 9_000),
            AirdropLog(kind: .whale, date: at(2), caught: true, coins: 36_000),
            AirdropLog(kind: .bullRun, date: at(3), caught: true),
            AirdropLog(kind: .whale, date: at(4), caught: false),
        ])
        #expect(game.stats.airdrops == 3 && game.stats.airdropsMissed == 1)
        #expect(game.stats.bullRuns == 1 && game.stats.whaleAirdrops == 1)
        #expect(game.stats.bestAirdrop == 36_000)
        // Kept through a save, and through a prestige.
        var loaded = try GameCoding.decoder().decode(GameState.self, from: try GameCoding.encoder().encode(game))
        #expect(loaded.recentAirdrops == game.recentAirdrops)
        #expect(loaded.stats.airdropsMissed == 1 && loaded.stats.bullRuns == 1 && loaded.stats.bestAirdrop == 36_000)
        loaded.stats.lifetimeCoins = 1e12
        #expect(loaded.prestige(at: at(10)) > 0)
        #expect(loaded.recentAirdrops.count == 4 && loaded.stats.airdropsMissed == 1)
    }

    @Test func theAirdropHistoryKeepsTheLatestTen() {
        var game = GameState.make(miners: minersEarning(10))
        for second in 0..<25 { game.missAirdrop(.coins, at: at(Double(second))) }
        #expect(game.recentAirdrops.count == Tuning.rememberedAirdrops)
        #expect(game.recentAirdrops.first?.date == at(15) && game.recentAirdrops.last?.date == at(24))
        #expect(game.stats.airdropsMissed == 25)
    }
}

@Suite("Achievements")
struct AchievementTests {
    @Test func catalogIsWellFormed() {
        let all = AchievementCatalog.all
        // 66 with SafeMoon's "Exchanged" achievement, 68 with Big Run and Speedrunner (prestige
        // records, from version 2), and 71 with Buy Low, Sell High and the two Hard-mode badges.
        // 75 with the fleets of the three late miners, and 79 with the four last ones'.
        #expect(all.count == 79)
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(AchievementCatalog.tierCount == 316)
        #expect(all.contains { $0.id == "token-safeMoon" })
        for achievement in all {
            #expect(achievement.thresholds.count == 4)
            #expect(achievement.thresholds == achievement.thresholds.sorted())
            #expect(Set(achievement.thresholds).count == 4)
            #expect((achievement.emoji == nil) != (achievement.imageName == nil))
        }
        // Every upgrade but the step boosters, which a device without Apple Health doesn't offer.
        #expect(all.first { $0.id == "upgrader" }?.thresholds.last == 23)
        #expect(UpgradeID.allCases.count == 29)
        // Fleets need fewer of the dearer tiers: what a long game owns (see `fleetThresholds`).
        #expect(all.first { $0.id == "own-chromebook" }?.thresholds == [25, 100, 250, 440])
        #expect(all.first { $0.id == "own-galacticHashnet" }?.thresholds == [25, 40, 130, 180])
        #expect(all.first { $0.id == "own-multiverseMiner" }?.thresholds == [25, 30, 100, 120])
        #expect(all.first { $0.id == "own-darkMatterDrill" }?.thresholds == [25, 30, 90, 110])
        #expect(all.first { $0.id == "own-infinityEngine" }?.thresholds == [25, 30, 60, 80])
        let fleets = MinerID.allCases.compactMap { miner in all.first { $0.id == "own-\(miner.rawValue)" } }
        #expect(fleets.count == MinerID.allCases.count)
        for (lower, higher) in zip(fleets, fleets.dropFirst()) {
            #expect(zip(lower.thresholds, higher.thresholds).allSatisfy { $0 >= $1 })
        }
        #expect(all.first { $0.id == "own-spaceColony" }?.detail == "Own Space Mining Colonies at once")
        // Every coin finish can be unlocked.
        #expect(CoinFinish.allCases.allSatisfy { $0.starsNeeded <= AchievementCatalog.tierCount })
    }

    /// Every achievement is in exactly one collection, and a collection's stars add up.
    @Test func collectionsHoldEveryAchievementOnce() {
        let collections = AchievementCatalog.collections
        let ids = collections.flatMap { $0.achievements.map(\.id) }
        #expect(ids.count == AchievementCatalog.all.count)
        #expect(Set(ids) == Set(AchievementCatalog.all.map(\.id)))
        #expect(collections.reduce(0) { $0 + $1.tierCount } == AchievementCatalog.tierCount)
        #expect(Set(collections.map(\.name)).count == collections.count)
        let casino = collections.first { $0.id == "casino" }
        #expect(casino?.achievements.map(\.id) == ["card-shark", "natural", "high-roller", "moonshot", "poker-face"])
        let market = collections.first { $0.id == "market" }
        #expect(market?.achievements.prefix(3).map(\.id) == ["exchanger", "trader", "buy-low"])
        // The market's achievements don't give Arcade XP; the Hard-mode badges do.
        #expect(!AchievementCatalog.arcadeIDs.contains("buy-low") && !AchievementCatalog.arcadeIDs.contains("trader"))
        #expect(AchievementCatalog.arcadeIDs.isSuperset(of: ["hard-smash", "hard-invaders"]))
        var game = GameState.make()
        game.debugEarnAllAchievements()
        #expect(collections.allSatisfy { game.tiersEarned(in: $0) == $0.tierCount })
    }

    /// Every kind of look starts with a free one, then unlocks one after another with achievement
    /// stars (the last well within reach) and with prestiges for the last few.
    @Test func everyKindOfLookUnlocksWithStarsThenPrestiges() {
        func check<Look: MineLook>(_ kind: Look.Type) {
            let looks = Look.allCases
            #expect(looks.first == Look.standard && Look.standard.unlock == .stars(0))
            // (The rain has a second free one: None.)
            let stars = looks.filter { if case .stars = $0.unlock { $0.rawValue != TapRain.none.rawValue || Look.kind != .rain } else { false } }
                .map(\.starsNeeded)
            #expect(zip(stars, stars.dropFirst()).allSatisfy { $0 < $1 })
            #expect((stars.last ?? .max) <= AchievementCatalog.tierCount * 2 / 3)
            let prestiges = looks.compactMap(\.prestigesNeeded)
            #expect(prestiges.count >= 3 && zip(prestiges, prestiges.dropFirst()).allSatisfy { $0 < $1 })
            #expect(prestiges.allSatisfy { $0 <= MineLooks.lastPrestigeMilestone })
            #expect(Set(looks.map(\.name)).count == looks.count && looks.allSatisfy { !$0.detail.isEmpty })
            #expect(MineLooks.looks(of: Look.kind) == looks.map(\.entry))
        }
        check(CoinFinish.self)
        check(CoinRim.self)
        check(CoinTapEffect.self)
        check(TapNumberStyle.self)
        check(TapRain.self)
        check(MineBackdrop.self)
        #expect(MineLooks.all.count == 79 && Set(MineLooks.all.map(\.id)).count == 79)
        #expect(TapRain.none.unlock == .stars(0) && GameState.make().isUnlocked(TapRain.none))
        // Each of the offline milestones that matter most unlocks one.
        #expect(OfflineMilestone.allCases.map { MineLooks.unlocked(by: $0).map(\.title) }
                == [["Status Lights rim"], ["Titanium coin finish"], ["Night Shift background"], [], []])
        #expect(MineBackdrop.nightShift.requirement == "8h offline")
        #expect(CoinRim.plain.isUnlocked(by: LookProgress(stars: 0, prestiges: 0)) && !CoinRim.glow.isUnlocked(by: LookProgress(stars: 2, prestiges: 0)))
        #expect(CoinRim.glow.isUnlocked(by: LookProgress(stars: 3, prestiges: 0)) && !CoinTapEffect.hashStorm.isUnlocked(by: LookProgress(stars: 79, prestiges: 100)))
        #expect(!CoinRim.moonOrbit.isUnlocked(by: LookProgress(stars: 300, prestiges: 1)) && CoinRim.moonOrbit.isUnlocked(by: LookProgress(stars: 0, prestiges: 2)))
        #expect(CoinRim.ticker.requirement == "140 stars" && TapRain.moons.requirement == "2 prestiges")
        #expect(MineBackdrop.lunarSurface.requirement == "1 prestige" && LookUnlock.stars(1).requirement == "1 star")
    }

    /// The prestige milestones list what each one unlocks, and the backgrounds arrive with the
    /// miners they show. Stars unlock looks as they pass them, and point to the next.
    @Test func prestigeMilestonesAndStarsUnlockLooks() {
        let milestones = MineLooks.prestigeMilestones
        // Every look a prestige unlocks comes by the 30th.
        #expect(milestones.map(\.prestiges) == [1, 2, 3, 4, 5, 6, 7, 8, 10, 12, 15, 20, 25, 30])
        #expect(milestones.first?.looks.map(\.title) == ["Forged coin finish", "Lunar Surface background"])
        #expect(milestones.flatMap(\.looks).count == MineLooks.all.filter { $0.prestigesNeeded != nil }.count)
        #expect(MineLooks.unlocked(atPrestige: 10).map(\.title) == ["Ruby coin finish", "Prism tap numbers", "Multiverse background"])
        #expect(MineLooks.unlocked(atPrestige: 9).isEmpty && MineLooks.lastPrestigeMilestone == 30)
        let shown: [MinerID] = [.lunarBase, .starForge, .blackHoleRig, .multiverseMiner]
        #expect(MineBackdrop.prestigeMilestones == shown.map(\.prestigesNeeded))
        #expect(MineLooks.unlocked(starsFrom: 0, to: 5).map(\.title)
                == ["Clean tap numbers", "Glow rim", "Clean background", "Silver coin finish"])
        #expect(MineLooks.unlocked(starsFrom: 5, to: 5).isEmpty && MineLooks.unlocked(starsFrom: 9, to: 4).isEmpty)
        #expect(MineLooks.nextStarUnlock(after: 0)?.title == "Clean tap numbers")
        #expect(MineLooks.nextStarUnlock(after: 27)?.title == "Coin Burst tap effect")
        #expect(MineLooks.nextStarUnlock(after: 179)?.title == "Plasma rim" && MineLooks.nextStarUnlock(after: 180) == nil)
        // The game shows a look only once it's unlocked, and the free one until then.
        var game = GameState.make()
        #expect(game.shown(CoinRim.neon) == .plain && game.shown(MineBackdrop.lunarSurface) == .bitcoin)
        game.debugCountPrestiges(1)
        #expect(game.shown(MineBackdrop.lunarSurface) == .lunarSurface && game.shown(CoinRim.moonOrbit) == .plain)
        #expect(!game.hasEveryLook)
        game.debugEarnAllAchievements()
        game.debugCountPrestiges(MineLooks.lastPrestigeMilestone)
        #expect(!game.hasEveryLook && game.shown(TapRain.galaxies) == .galaxies)
        #expect(game.shown(MineBackdrop.nightShift) == .bitcoin)
        game.debugAddOfflineMining(hours: 8)
        #expect(game.hasEveryLook && game.shown(MineBackdrop.nightShift) == .nightShift)
    }

    @Test func aNewGameHasNoAchievements() {
        var game = GameState.make()
        #expect(game.refreshAchievements().isEmpty)
        #expect(game.earnedAchievementTiers == 0)
        #expect(game.achievementBonus == 1)
    }

    @Test func reachingThresholdsAwardsEachTierOnce() {
        var game = GameState.make()
        game.stats.lifetimeCoins = 2e6
        let earned = game.refreshAchievements()
        #expect(earned.map(\.id) == ["miner#0", "miner#1"])
        #expect(earned.map(\.tierName) == ["Bronze", "Silver"])
        #expect(game.tiersEarned(AchievementCatalog.all[0]) == 2)
        #expect(game.nextThreshold(AchievementCatalog.all[0]) == 1e9)
        #expect(game.refreshAchievements().isEmpty)
        #expect(approx(game.achievementBonus, 1.02))
    }

    @Test func earnedTiersAreNeverLost() {
        var game = GameState.make()
        game.stats.taps = 6_000
        game.refreshAchievements()
        game.stats.taps = 0
        #expect(game.refreshAchievements().isEmpty)
        #expect(game.achievementTiers["tapper"] == 2)
    }

    @Test func metricsReadTheMatchingStats() {
        var game = GameState.make()
        game.stats.maxOwned = [.aiMiner: 120]
        game.stats.tokensBought = [.bitcoin: 2, .xrp: 9]
        game.stats.prestiges = 5
        game.stats.blackjackNaturals = 1
        let ids = Set(game.refreshAchievements().map(\.id))
        #expect(ids == ["own-aiMiner#0", "own-aiMiner#1", "token-bitcoin#0", "token-xrp#0",
                        "exchanger#0", "hard-forker#0", "hard-forker#1", "natural#0"])
        #expect(game.nextThreshold(AchievementCatalog.all.first { $0.id == "hard-forker" }!) == 25)
    }

    @Test func newSystemsHaveAchievements() {
        var game = GameState.make()
        game.stats.minerUpgradesBought = 5
        game.stats.bestCombo = 500
        game.stats.tokensSold = 10
        game.stats.questsCompleted = 5
        game.stats.longestStreak = 7
        game.stats.whaleAirdrops = 1
        game.perks = [.headStart]
        let ids = Set(game.refreshAchievements().map(\.id))
        #expect(ids == ["engineer#0", "combo-king#0", "combo-king#1", "trader#0", "quest-master#0",
                        "loyal-miner#0", "loyal-miner#1", "whale-spotter#0", "perk-collector#0"])
    }

    @Test func gameAchievementsReadTheirStats() {
        var game = GameState.make()
        game.stats.slotsWins = 10
        game.stats.snakeBestScore = 300
        game.stats.bricksBroken = 50
        game.stats.bubblesPopped = 1_000
        let ids = Set(game.refreshAchievements().map(\.id))
        #expect(ids == ["high-roller#0", "snake-charmer#0", "snake-charmer#1", "brick-smasher#0",
                        "bubble-popper#0", "bubble-popper#1"])
    }

    @Test func finishedAchievementsHaveNoNextThreshold() {
        var game = GameState.make()
        game.stats.airdrops = 1_000
        game.refreshAchievements()
        #expect(game.nextThreshold(AchievementCatalog.all.first { $0.id == "airdrop-hunter" }!) == nil)
    }
}
