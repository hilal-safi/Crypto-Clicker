import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Prices")
struct PriceTests {
    @Test func firstUnitCostsTheBasePrice() {
        let state = GameState.make()
        for miner in MinerID.allCases where miner.openingPriceShares.isEmpty {
            #expect(state.price(of: miner, quantity: 1) == miner.baseCost)
        }
    }

    /// The first three GPU Rigs and Servers cost a share of their price, so the opening reaches
    /// them sooner; from the fourth on, and so for the rest of the run, nothing changes.
    @Test func theFirstGPURigsAndServersCostLess() {
        #expect(MinerID.gpuRig.openingPriceShares == [0.6, 0.75, 0.9])
        #expect(MinerID.server.openingPriceShares == [0.48, 0.65, 0.85])
        #expect(MinerID.allCases.filter { !$0.openingPriceShares.isEmpty } == [.gpuRig, .server])
        for miner in [MinerID.gpuRig, .server] {
            var state = GameState.make()
            let full = { (index: Int) in miner.baseCost * pow(Tuning.costGrowth, Double(index)) }
            for index in 0..<3 {
                #expect(state.unitPrice(miner, index: index) == GameState.wholePrice(full(index) * miner.openingPriceShares[index]))
                #expect(state.unitPrice(miner, index: index) < full(index))
            }
            #expect(state.unitPrice(miner, index: 3) == GameState.wholePrice(full(3)))
            // Buying several at once costs what buying them one by one does, to the coin or so.
            let together = state.price(of: miner, quantity: 5)
            var oneByOne = 0.0
            for count in 0..<5 {
                state.miners[miner] = count
                oneByOne += state.price(of: miner, quantity: 1)
            }
            #expect(abs(together - oneByOne) <= 5)
            // From the third on, a batch is the plain geometric sum.
            state.miners[miner] = 3
            #expect(state.price(of: miner, quantity: 2) == GameState.wholePrice(full(3) * (1 + Tuning.costGrowth)))
            // And as many as the balance allows really can be bought.
            // (The tier before it is owned, so it's in the Shop.)
            var buyer = GameState.make(coins: GameState.make().price(of: miner, quantity: 4), miners: [miner.previous ?? .chromebook: 1])
            let affordable = buyer.maxAffordable(miner)
            #expect(affordable == 4)
            #expect(buyer.buy(miner, quantity: affordable) == true)
        }
    }

    @Test func pricesAreWholeCoins() {
        let state = GameState.make(miners: [.chromebook: 3, .gpuRig: 17])
        for miner in MinerID.allCases {
            for quantity in [1, 7, 10, 100] {
                let price = state.price(of: miner, quantity: quantity)
                #expect(price == price.rounded())
            }
        }
    }

    @Test func bulkPriceIsTheRoundedUpSeries() {
        let state = GameState.make(miners: [.desktop: 7])
        for quantity in [1, 10, 25, 100] {
            // Each unit rounds up on its own, so buying one at a time can cost up to a coin more per unit.
            let units = (7..<(7 + quantity)).reduce(0.0) { $0 + state.unitPrice(.desktop, index: $1) }
            let bulk = state.price(of: .desktop, quantity: quantity)
            #expect(bulk <= units)
            #expect(units < bulk + Double(quantity))
        }
        #expect(state.price(of: .desktop, quantity: 1) == state.unitPrice(.desktop, index: 7))
        #expect(state.price(of: .desktop, quantity: 0) == 0)
        #expect(state.price(of: .desktop, quantity: -3) == 0)
    }

    @Test func eachUnitCostsFifteenPercentMoreRoundedUp() {
        let state = GameState.make(miners: [.chromebook: 5])
        // A list price of 40, nearly doubled for the opening's pace (×1.8975), 20% more for the
        // opening, then 10% off (91.08 × 0.9 = 81.97, rounded up).
        #expect(MinerID.chromebook.baseCost == 82)
        #expect(state.price(of: .chromebook, quantity: 1) == 165) // 82 × 1.15⁵ = 164.93
    }

    @Test func maxAffordableIsExactAtPriceBoundaries() {
        for owned in [0, 3, 40] {
            let state = GameState.make(miners: [.gpuRig: owned])
            for quantity in 1...60 {
                let exact = state.price(of: .gpuRig, quantity: quantity)
                #expect(state.maxAffordable(.gpuRig, budget: exact) == quantity)
                #expect(state.maxAffordable(.gpuRig, budget: exact.nextDown) == quantity - 1)
            }
        }
    }

    @Test func maxAffordableHandlesTinyAndHugeBudgets() {
        let state = GameState.make()
        #expect(state.maxAffordable(.chromebook, budget: 81.99) == 0)
        #expect(state.maxAffordable(.chromebook, budget: 0) == 0)
        #expect(state.maxAffordable(.chromebook, budget: .infinity) == 0)
        #expect(state.maxAffordable(.chromebook, budget: .nan) == 0)
        let count = state.maxAffordable(.chromebook, budget: 1e30)
        #expect(count == 449)
        #expect(state.price(of: .chromebook, quantity: count) <= 1e30)
        #expect(state.price(of: .chromebook, quantity: count + 1) > 1e30)
    }

    @Test func maxAffordableUsesTheBalanceByDefault() {
        let state = GameState.make(coins: 410)
        // 82 + 94.3 + 108.45 + 124.71 = 409.46, rounded up to 410; a fifth unit would make it 553.
        #expect(state.maxAffordable(.chromebook) == 4)
        #expect(state.price(of: .chromebook, quantity: 4) == 410)
        #expect(state.price(of: .chromebook, quantity: 5) == 553)
    }
}

@Suite("Production")
struct ProductionTests {
    @Test func milestonesDoubleOutput() {
        // Every 25 up to 250 (10), every 50 up to 1,000 (15), every 100 up to 5,000 (40).
        #expect(Tuning.milestones.count == 65)
        #expect(Tuning.milestones.first == 25)
        #expect(Tuning.milestones.last == 5_000)
        #expect(GameState.milestoneMultiplier(owned: 0) == 1)
        #expect(GameState.milestoneMultiplier(owned: 24) == 1)
        #expect(GameState.milestoneMultiplier(owned: 25) == 2)
        #expect(GameState.milestoneMultiplier(owned: 49) == 2)
        #expect(GameState.milestoneMultiplier(owned: 50) == 4)
        #expect(GameState.milestoneMultiplier(owned: 75) == 8)
        #expect(GameState.milestoneMultiplier(owned: 100) == 16)
        #expect(GameState.milestoneMultiplier(owned: 200) == 256)
        #expect(GameState.milestoneMultiplier(owned: 250) == 1_024)
        #expect(GameState.milestoneMultiplier(owned: 299) == 1_024)
        #expect(GameState.milestoneMultiplier(owned: 300) == 2_048)
        #expect(GameState.milestoneMultiplier(owned: 349) == 2_048)
        #expect(GameState.milestoneMultiplier(owned: 350) == 4_096)
        #expect(GameState.milestoneMultiplier(owned: 500) == 32_768)
        #expect(GameState.milestoneMultiplier(owned: 1_000) == 33_554_432)
        #expect(GameState.milestoneMultiplier(owned: 1_099) == 33_554_432)
        #expect(GameState.milestoneMultiplier(owned: 1_100) == 67_108_864)
        #expect(GameState.milestoneMultiplier(owned: 5_000) == 0x1p65)
        #expect(GameState.milestoneMultiplier(owned: 10_000) == 0x1p65)
        // The gap is 25 owned through 250, 50 through 1,000 and 100 after that.
        for (previous, next) in zip(Tuning.milestones, Tuning.milestones.dropFirst()) {
            #expect(next - previous == (next <= 250 ? 25 : next <= 1_000 ? 50 : 100))
        }
    }

    @Test func nextMilestone() {
        #expect(GameState.make().nextMilestone(for: .server) == 25)
        #expect(GameState.make(miners: [.server: 25]).nextMilestone(for: .server) == 50)
        #expect(GameState.make(miners: [.server: 76]).nextMilestone(for: .server) == 100)
        #expect(GameState.make(miners: [.server: 250]).nextMilestone(for: .server) == 300)
        #expect(GameState.make(miners: [.server: 300]).nextMilestone(for: .server) == 350)
        #expect(GameState.make(miners: [.server: 1_000]).nextMilestone(for: .server) == 1_100)
        #expect(GameState.make(miners: [.server: 5_000]).nextMilestone(for: .server) == nil)
    }

    @Test func rateCombinesCountMilestonesAndMultipliers() {
        var state = GameState.make(miners: [.chromebook: 25], upgrades: [.overclocking, .fiberUplink])
        #expect(approx(state.rate(of: .chromebook), 25 * 0.25 * 2 * 1.25 * 1.8)) // A Chromebook earns a coin every four seconds.
        state.prestigePoints = 4
        state.achievementTiers = ["miner": 3, "tapper": 2]
        state.difficulty = .easy
        let expected = 25 * 0.25 * 2 * 1.25 * 1.8 * 1.2 * 1.05 * 1.5
        #expect(approx(state.rate(of: .chromebook), expected))
        #expect(approx(state.baseProduction, expected))
        #expect(state.rate(of: .desktop) == 0)
    }

    @Test func difficultyScalesProduction() {
        var state = GameState.make(miners: minersEarning(10))
        state.difficulty = .hard
        #expect(approx(state.baseProduction, 20 * 0.5 * 0.6))
    }

    /// Everything bought with coins costs 40% less on Easy and 40% more on Hard; what miners make
    /// and what prestiges pay move as before.
    @Test func difficultyScalesPrices() throws {
        var normal = GameState.make(coins: 1e15, miners: [.server: 20])
        normal.stats.lifetimeCoins = 1e15
        normal.stats.runCoins = 1e15
        for difficulty in [Difficulty.easy, .hard] {
            var game = normal
            game.difficulty = difficulty
            let factor = difficulty.costMultiplier
            #expect(factor == (difficulty == .easy ? 0.6 : 1.4))
            #expect(abs(game.price(of: .server, quantity: 5) - normal.price(of: .server, quantity: 5) * factor) <= 1)
            #expect(abs(game.unitPrice(.gpuRig, index: 0) - normal.unitPrice(.gpuRig, index: 0) * factor) <= 1)
            #expect(game.upgradePrice(.overclocking) == GameState.wholePrice(UpgradeID.overclocking.cost * factor))
            #expect(game.price(of: .upgrade(.overclocking)) == game.upgradePrice(.overclocking))
            #expect(game.unlockPrice(.snake) == GameState.wholePrice(MiniGame.snake.unlockCost * factor))
            let powerUp = try #require(game.powerUpPrice(.comboBooster))
            #expect(powerUp == GameState.wholePrice(PowerUpID.comboBooster.shopPrice(afterLevel: 0) * factor))
            let offline = try #require(game.offlineMiningPrice)
            #expect(offline == GameState.wholePrice(GameState.offlineMiningShopPrice(level: 1) * factor))
            let mk = try #require(game.availableMinerUpgrade(.server))
            let normalMk = try #require(normal.availableMinerUpgrade(.server))
            #expect(abs(mk.price - normalMk.price * factor) <= 1)
            // Buying charges the price shown, and pays the goal's reward.
            let before = game.coins
            let reward = game.goalReward(.upgrade)
            #expect(game.buy(.upgrade(.overclocking)) == true)
            #expect(game.coins == before - game.upgradePrice(.overclocking) + reward)
            #expect(game.unlock(.snake) == true)
        }
        #expect(Difficulty.normal.costMultiplier == 1)
        #expect(Difficulty.easy.prestigeMultiplier == 0.5 && Difficulty.hard.prestigeMultiplier == 1.5)
    }

    @Test func ratePerUnitIsTheMarginalRateBeforeMilestones() {
        let state = GameState.make(miners: [.server: 30])
        #expect(approx(state.ratePerUnit(of: .server), 64.68 * 2))
    }

    @Test func minersFromTheServerUpAndEveryUpgradeCostMore() {
        #expect(Tuning.minerPriceRaise == 1.1 && Tuning.upgradePriceRaise == 1.25)
        // The first three tiers cost their Shop price; from the Server up, 10% more.
        for miner in MinerID.allCases {
            let raise = miner.tier >= MinerID.server.tier ? 1.1 : 1
            #expect(miner.baseCost == Tuning.shopPrice(miner.listCost, adjustedBy: miner.priceAdjustment * raise), "\(miner.name)")
        }
        #expect(MinerID.chromebook.baseCost == 82)
        // Every upgrade costs a quarter more, on top of the raise for those around a million coins.
        for upgrade in UpgradeID.allCases {
            #expect(upgrade.cost == Tuning.whole(Tuning.shopPrice(upgrade.listCost) * upgrade.priceRaise * 1.25), "\(upgrade)")
        }
        #expect(UpgradeID.bonusReward1.priceRaise == 2 && UpgradeID.mechanicalKeyboard.priceRaise == 5)
        #expect(UpgradeID.liquidCooling.priceRaise == 10 && UpgradeID.upgradedStepBooster.priceRaise == 5)
        #expect(UpgradeID.roboticFinger.priceRaise == 2 && UpgradeID.fusionReactor.priceRaise == 1)
        // So the ladder around a million coins still climbs, below Immersion Cooling.
        let ladder: [UpgradeID] = [.bonusReward1, .mechanicalKeyboard, .liquidCooling, .upgradedStepBooster, .roboticFinger, .immersionCooling]
        #expect(zip(ladder, ladder.dropFirst()).allSatisfy { $0.cost < $1.cost })
        // The production upgrades from Liquid Cooling on come one at a time: each costs about six
        // times the one before, or more.
        let production: [UpgradeID] = [.liquidCooling, .immersionCooling, .fiberUplink, .asicChips, .solarFarm,
                                       .fusionReactor, .geothermalPlant, .dysonSwarm, .blackHoleEngine]
        #expect(zip(production, production.dropFirst()).allSatisfy { $1.cost / $0.cost > 5.5 })
        #expect((1.9e18...2.1e18).contains(UpgradeID.blackHoleEngine.cost))
    }

    @Test func minersFromTheServerUpMine68PercentMore() {
        #expect(Tuning.minerRateBoost == 1.68)
        // The first three tiers mine what they're listed at...
        #expect(MinerID.chromebook.baseRate == 0.25)
        #expect(MinerID.desktop.baseRate == 2)
        #expect(MinerID.gpuRig.baseRate == 6.765)
        // ...and every tier from the Server 68% more.
        for miner in MinerID.allCases {
            let boost = miner.tier >= MinerID.server.tier ? 1.68 : 1
            #expect(miner.baseRate == miner.listedRate * boost, "\(miner.name)")
        }
        #expect(approx(MinerID.server.baseRate, 64.68))
        #expect(approx(MinerID.dataCenter.baseRate, 184.8))
        #expect(approx(MinerID.mineCenter.baseRate, 813.12))
        #expect(approx(MinerID.robotAssistant.baseRate, 2_721.6))
        #expect(approx(MinerID.galacticHashnet.baseRate, 246_960_000))
        let state = GameState.make(miners: [.dataCenter: 10])
        #expect(approx(state.rate(of: .dataCenter), 10 * 184.8))
    }

    @Test func tapsStartAtOneCoin() {
        let state = GameState.make()
        #expect(state.tapValue(at: t0) == 1)
        #expect(state.idleIncome(at: t0) == 0)
    }

    @Test func tapUpgradesAddFlatValueAndAShareOfProduction() {
        let state = GameState.make(miners: minersEarning(20), upgrades: [.coinClicker, .upgradedClicker, .mechanicalKeyboard])
        // Production 20/s; taps earn 1 + 1 flat and 30% of a second's production: 2 + 6 = 8 coins.
        #expect(state.tapValue(at: t0) == 8)
        let small = GameState.make(miners: minersEarning(4), upgrades: [.upgradedClicker])
        // 1 + 10% of 4 is 1.4, which pays a whole coin.
        #expect(small.tapValue(at: t0) == 1)
    }

    @Test func tapUpgradesAddUpToASecondOfProduction() {
        let tapping = UpgradeID.allCases.filter {
            if case .tapPercent = $0.effect { return true }
            return false
        }
        #expect(tapping == [.upgradedClicker, .mechanicalKeyboard, .neuralInterface, .hapticEngine, .satoshisTouch])
        let state = GameState.make(miners: [.server: 100], upgrades: Set(tapping))
        #expect(approx(state.tapShare, 1.1))
        // Late in the game a single tap is worth more than a second of mining (half as much again
        // with Strong Fingers).
        #expect(state.tapValue(at: t0) == (1 + 1.1 * state.baseProduction).rounded())
    }

    @Test func tapsAreAlwaysWholeCoins() {
        var state = GameState.make(miners: [.server: 33, .gpuRig: 7], upgrades: [.coinClicker, .neuralInterface])
        state.prestigePoints = 3
        state.achievementTiers = ["miner": 2]
        for seconds in [0.0, 5, 30] {
            state.boost = Boost(multiplier: 7, endsAt: at(10))
            let value = state.tapValue(at: at(seconds))
            #expect(value == value.rounded())
            #expect(value >= 1)
        }
    }

    @Test func autoTapsCountAsIdleIncome() {
        let state = GameState.make(miners: minersEarning(20), upgrades: [.automatedClicker, .roboticFinger, .upgradedClicker])
        #expect(approx(state.autoTapsPerSecond, 2)) // 1.5 from the Automated Clicker, 0.5 from the Robotic Finger.
        // A tap is 1 + 10% of 20 = 3 coins, and an automatic tap earns 7% of that.
        #expect(Tuning.autoTapStrength == 0.07)
        #expect(approx(state.idleIncome(at: t0), 20 + 2 * 0.07 * 3))
        #expect(approx(state.baseIdleIncome, 20 + 2 * 0.07 * 3))
        // Auto Clicker Pro doubles it: 14% of a tap.
        var pro = state
        pro.perks = [.autoClickerPro]
        #expect(approx(pro.baseIdleIncome, 20 + 2 * 0.14 * 3))
    }

    /// With every tapping upgrade, Strong Fingers and Auto Clicker Pro, the automatic taps make
    /// about 32% of the income per second (at a quarter of a tap they made 63%), and about a fifth
    /// before Auto Clicker Pro.
    @Test func automaticTapsMakeAbout32PercentOfTheIncome() {
        var game = GameState.make(miners: [.spaceColony: 100], upgrades: Set(UpgradeID.allCases))
        game.perks = [.strongFingers]
        func share(_ state: GameState) -> Double { (state.baseIdleIncome - state.baseProduction) / state.baseIdleIncome }
        #expect((0.17...0.20).contains(share(game)), "\(share(game))")
        game.perks.insert(.autoClickerPro)
        #expect((0.31...0.33).contains(share(game)), "\(share(game))")
    }

    @Test func incomeRatesMatchIdleIncomeWithAndWithoutBoost() {
        var state = GameState.make(miners: [.server: 60, .gpuRig: 12],
                                   upgrades: [.coinClicker, .upgradedClicker, .automatedClicker, .neuralInterface, .overclocking])
        state.prestigePoints = 4
        state.boost = Boost(multiplier: 7, endsAt: at(60))
        let rates = state.incomeRates()
        #expect(approx(state.idleIncome(at: at(10)), rates.boosted))
        #expect(approx(state.idleIncome(at: at(60)), rates.normal))
        #expect(rates.boosted > rates.normal * 6)
        #expect(approx(state.baseIdleIncome, state.idleIncome(at: at(61))))
        #expect(state.boostMultiplier(at: at(59.9)) == 7)
        #expect(state.boostMultiplier(at: at(60)) == 1)
        #expect(state.activeBoost(at: at(60)) == nil)
    }

    @Test func legacyLiftsOldMinersOnceNewerTiersReachAHundred() {
        var game = GameState.make(miners: [.chromebook: 50, .desktop: 50, .dataCenter: 99, .mineCenter: 100])
        // The Mine Center is five tiers above the Chromebook and four above the Desktop.
        #expect(game.legacyMultiplier(.chromebook) == Tuning.legacyMultiplier)
        #expect(game.legacyMultiplier(.desktop) == Tuning.legacyMultiplier)
        #expect(game.legacyMultiplier(.gpuRig) == 1) // Only three tiers below it.
        #expect(game.legacyMultiplier(.mineCenter) == 1)
        let before = game.rate(of: .chromebook)
        game.miners[.dataCenter] = 100 // Four above the Chromebook, but not the Desktop.
        #expect(game.legacyTiers(for: .chromebook) == 2)
        #expect(game.legacyTiers(for: .desktop) == 1)
        #expect(approx(game.rate(of: .chromebook), before * Tuning.legacyMultiplier))
        // With every tier at a hundred, the Chromebook counts nine of the sixteen from the Data
        // Center up (Legacy's most, ×5⁹), the Galactic Hashnet the four last tiers, and the
        // Multiverse Miner the Infinity Engine.
        for miner in MinerID.allCases { game.miners[miner] = 100 }
        #expect(Tuning.legacyMaxTiers == 9)
        #expect(game.legacyTiers(for: .chromebook) == 9)
        #expect(game.legacyMultiplier(.chromebook) == pow(5, 9))
        #expect(game.legacyTiers(for: .robotAssistant) == 9)
        #expect(game.legacyTiers(for: .aiMiner) == 9)
        #expect(game.legacyTiers(for: .quantumComputer) == 8)
        #expect(game.legacyTiers(for: .galacticHashnet) == 4)
        #expect(game.legacyTiers(for: .multiverseMiner) == 1)
        #expect(game.legacyTiers(for: .darkMatterDrill) == 0)
        // What reaching a hundred would lift: owned tiers four or more below, until it's reached.
        var climbing = GameState.make(miners: [.chromebook: 10, .gpuRig: 3, .mineCenter: 40, .server: 5])
        #expect(climbing.legacyBeneficiaries(of: .mineCenter) == [.chromebook])  // The Desktop isn't owned.
        #expect(climbing.legacyBeneficiaries(of: .server).isEmpty) // Nothing four tiers below.
        climbing.miners[.desktop] = 1
        #expect(climbing.legacyBeneficiaries(of: .mineCenter) == [.chromebook, .desktop])
        // A miner already counting nine tiers gains nothing more, so it isn't listed.
        var capped = GameState.make(miners: Dictionary(uniqueKeysWithValues: MinerID.allCases.prefix(19).map { ($0, 100) }))
        capped.miners[.infinityEngine] = 1
        #expect(capped.legacyTiers(for: .chromebook) == 9)
        #expect(!capped.legacyBeneficiaries(of: .infinityEngine).contains(.chromebook))
        #expect(capped.legacyBeneficiaries(of: .infinityEngine).contains(.lunarBase))
        climbing.miners[.mineCenter] = 100
        #expect(climbing.legacyBeneficiaries(of: .mineCenter).isEmpty)
    }

    @Test func offlineMiningLevelsAddMoreTimeTheLongerItGets() {
        #expect(GameState.make().offlineCap == 0)
        // The game starts with five minutes of time away; each level pays for more.
        #expect(Tuning.baseAwayTime == 5 * 60)
        #expect(GameState.make().timeAwayLimit == 5 * 60)
        #expect(GameState.offlineCap(level: 1) == 6 * 60) // A minute a level...
        #expect(GameState.offlineCap(level: 55) == 3_600)
        #expect(GameState.offlineCap(level: 56) == 62.5 * 60) // ...then 2.5 minutes to 2 hours...
        #expect(GameState.offlineCap(level: 79) == 2 * 3_600)
        #expect(GameState.offlineCap(level: 80) == 125 * 60) // ...then 5 minutes to 6 hours...
        #expect(GameState.offlineCap(level: 127) == 6 * 3_600)
        #expect(GameState.offlineCap(level: 128) == 370 * 60) // ...then 10 minutes to 12 hours...
        #expect(GameState.offlineCap(level: 163) == 12 * 3_600)
        #expect(GameState.offlineCap(level: 164) == 12.25 * 3_600) // ...then 15 minutes to a day...
        #expect(GameState.offlineCap(level: 211) == 24 * 3_600)
        #expect(GameState.offlineCap(level: 212) == 24.5 * 3_600) // ...then half an hour to two days...
        #expect(GameState.offlineCap(level: 259) == 48 * 3_600)
        #expect(GameState.offlineCap(level: 260) == 49 * 3_600) // ...then an hour to 70 hours...
        #expect(GameState.offlineCap(level: 281) == 70 * 3_600) // ...and two for the last, to three days.
        #expect(Tuning.offlineMiningMaxLevel == 282)
        #expect(GameState.offlineCap(level: Tuning.offlineMiningMaxLevel) == 72 * 3_600)
        #expect(GameState.offlineCap(level: 500) == 72 * 3_600)
        #expect(GameState.offlineCap(level: -3) == 0)
        // Each level adds its stage's step to the one before.
        for level in 1...Tuning.offlineMiningMaxLevel {
            let before = max(GameState.offlineCap(level: level - 1), Tuning.baseAwayTime)
            let hours = before / 3_600
            let minutes = hours < 1 ? 1 : hours < 2 ? 2.5 : hours < 6 ? 5 : hours < 12 ? 10 : hours < 24 ? 15 : hours < 48 ? 30 : hours < 70 ? 60 : 120.0
            #expect(GameState.offlineCap(level: level) == before + minutes * 60, "level \(level)")
        }
        // Each limit belongs to exactly one level.
        for level in 0...Tuning.offlineMiningMaxLevel {
            #expect(GameState.offlineMiningLevel(reaching: GameState.offlineCap(level: level)) == level)
        }
        #expect(GameState.offlineMiningLevel(reaching: 61 * 60) == 56) // Rounds up to the next level.
        #expect(GameState.offlineMiningLevel(reaching: 2 * 60) == 0)
        #expect(GameState.offlineMiningLevel(reaching: 5 * 60) == 0) // The game starts with five minutes.
        #expect(GameState.offlineMiningLevel(reaching: 7 * 60) == 2)
        #expect(GameState.offlineMiningLevel(reaching: 1e9) == Tuning.offlineMiningMaxLevel)
        // A prestige takes it back to 20 minutes, the fifteenth level.
        #expect(GameState.offlineMiningLevel(reaching: Tuning.prestigeOfflineMining) == 15)
    }

    /// The levels of earlier versions, which saves from then are read by.
    @Test func earlierVersionsOfflineMiningLevels() {
        // Version 17: a minute a level to 10 minutes, 2 to 20, 5 to 6 hours, 15 to a day, half an
        // hour to 71 hours and an hour for the last.
        let v17 = GameState.version17OfflineCap(level:)
        #expect(v17(1) == 6 * 60 && v17(5) == 10 * 60 && v17(10) == 20 * 60 && v17(18) == 3_600)
        #expect(v17(78) == 6 * 3_600 && v17(79) == 6.25 * 3_600 && v17(150) == 24 * 3_600)
        #expect(v17(244) == 71 * 3_600 && v17(245) == 72 * 3_600 && v17(999) == 72 * 3_600 && v17(0) == 0)
        // Version 16: from 10 minutes, 5 minutes a level to 6 hours.
        #expect(GameState.version16OfflineCap(level: 1) == 10 * 60 && GameState.version16OfflineCap(level: 71) == 6 * 3_600)
        #expect(GameState.version16OfflineCap(level: 238) == 72 * 3_600 && GameState.version16OfflineCap(level: 999) == 72 * 3_600)
        // Versions 13 to 15: from six minutes, a minute a level to 10 minutes, 5 to an hour, 15 to a
        // day, then half an hour.
        #expect(GameState.version15OfflineCap(level: 1) == 7 * 60)
        #expect(GameState.version15OfflineCap(level: 4) == 10 * 60)
        #expect(GameState.version15OfflineCap(level: 5) == 15 * 60)
        #expect(GameState.version15OfflineCap(level: 14) == 3_600)
        #expect(GameState.version15OfflineCap(level: 15) == 75 * 60)
        #expect(GameState.version15OfflineCap(level: 106) == 24 * 3_600)
        #expect(GameState.version15OfflineCap(level: 202) == 72 * 3_600)
        #expect(GameState.version15OfflineCap(level: 0) == 0 && GameState.version15OfflineCap(level: 999) == 72 * 3_600)
        // Versions 11 and 12: a table from two minutes, from its sixth level.
        for level in 1...160 {
            #expect(GameState.version12OfflineCap(level: level) == GameState.tableCap(level: level + 5), "level \(level)")
        }
        #expect(GameState.version12OfflineCap(level: 22) == 3 * 3_600)
        #expect(GameState.version12OfflineCap(level: 23) == 3.5 * 3_600)
        #expect(GameState.version12OfflineCap(level: 28) == 6 * 3_600)
        #expect(GameState.version12OfflineCap(level: 64) == 24 * 3_600)
        #expect(GameState.version12OfflineCap(level: 160) == 72 * 3_600)
        #expect(GameState.version12OfflineCap(level: 0) == 0 && GameState.version12OfflineCap(level: 999) == 72 * 3_600)
        #expect(GameState.tableCap(level: 1) == 2 * 60 && GameState.tableCap(level: 5) == 6 * 60)
        #expect(GameState.tableCap(level: 6) == 7 * 60)
    }

    @Test func offlineMiningIsBoughtLevelByLevelAtTheShopsPrices() {
        let shop = GameState.offlineMiningShopPrice(level:)
        let last = Tuning.offlineMiningMaxLevel
        var state = GameState.make(coins: 2_900)
        #expect((1...5).map(shop) == [3_000, 19_000, 21_500, 22_000, 23_000])
        #expect(state.offlineMiningPrice == 3_000)
        #expect(state.buyOfflineMining() == false) // Can't afford it yet.
        state.coins = 3_000 + 19_000 + 100
        let first = state.buyOfflineMining()
        #expect(first)
        #expect(state.offlineMiningLevel == 1)
        #expect(state.offlineCap == 6 * 60)
        #expect(state.offlineMiningPrice == 19_000)
        let second = state.buyOfflineMining()
        #expect(second)
        #expect(state.coins == 100)
        #expect(state.offlineCap == 7 * 60)
        // Every level costs more than the one before, in whole coins, to 300 sextillion.
        #expect((1..<last).allSatisfy { shop($0 + 1) > shop($0) })
        #expect((1...last).allSatisfy { shop($0) == shop($0).rounded() })
        #expect(shop(last) == 3e23)
        #expect(shop(0) == shop(1) && shop(999) == shop(last))
        // The first 15 levels, to 20 minutes, climb gently. From there no level costs more than 60%
        // over the one before, so the climb to a milestone is steep but never a wall.
        let stageStarts: Set<Int> = [2, 56, 80, 128, 164, 212, 260, 282]
        for level in 2...last {
            let step = shop(level) / shop(level - 1)
            #expect(step < (level == 2 ? 6.5 : level <= 15 ? 1.41 : 1.6), "level \(level)")
        }
        // The price a minute hardly moves where a stage starts, so neither do the stages show.
        func aMinute(_ level: Int) -> Double {
            shop(level) * 60 / (GameState.offlineCap(level: level) - max(GameState.offlineCap(level: level - 1), Tuning.baseAwayTime))
        }
        for level in stageStarts where level > 2 {
            #expect((0.5...1.4).contains(aMinute(level) / aMinute(level - 1)), "level \(level)")
        }
        // What reaching each limit costs in all: 20 minutes as before, then each milestone thousands of
        // times the one before.
        let toReach: (Double) -> Double = { minutes in (1...GameState.offlineMiningLevel(reaching: minutes * 60)).map(shop).reduce(0, +) }
        let totals: [(minutes: Double, coins: Double)] = [
            (10, 88_500), (20, 500_000), (30, 4e6), (60, 5e8), (120, 1.5e11), (240, 3e14), (480, 1.5e19),
            (720, 1e22), (1_440, 1e24), (2_880, 6.6e24), (4_320, 1.2e25),
        ]
        for (minutes, coins) in totals {
            #expect(abs(toReach(minutes) / coins - 1) < 1e-9, "\(minutes) minutes: \(toReach(minutes))")
        }
        // The game charges the Shop's price for the next level, and nothing after the last.
        state.offlineMiningLevel = 105
        #expect(state.offlineMiningPrice == shop(106))
        state.offlineMiningLevel = last
        state.coins = 1e300
        #expect(state.offlineMiningPrice == nil)
        #expect(state.buyOfflineMining() == false)
        #expect(state.offlineMiningLevel == last)
    }

    @Test func aPrestigeTakesPowerUpsBackUnlessHODLKeepsThem() {
        var state = GameState.make(coins: 5, miners: [.desktop: 3])
        state.offlineMiningLevel = 40
        state.powerUps = [.offlineEfficiency: 60, .comboBooster: 7, .quickCombos: 1, .comboKeeper: 4, .airdropMagnet: 5]
        state.stats.lifetimeCoins = 1e11
        var hodl = state
        #expect(state.prestige(at: at(10)) > 0)
        // Offline Mining back to the last milestone, 30 minutes, Offline Efficiency to 20%, the
        // others to half their levels, rounded up.
        #expect(state.offlineCap == 30 * 60)
        #expect(approx(state.offlineEfficiency, 0.2))
        #expect(state.powerUps == [.offlineEfficiency: 30, .comboBooster: 4, .quickCombos: 1, .comboKeeper: 2, .airdropMagnet: 3])
        // Before the first milestone, back to 20 minutes.
        var early = GameState.make()
        early.offlineMiningLevel = 24 // 29 minutes.
        early.stats.lifetimeCoins = 1e11
        #expect(early.prestige(at: at(10)) > 0)
        #expect(early.offlineCap == 20 * 60)
        // Less than that stays as it was.
        var low = GameState.make()
        low.offlineMiningLevel = 2
        low.powerUps = [.offlineEfficiency: 6]
        low.stats.lifetimeCoins = 1e11
        #expect(low.prestige(at: at(10)) > 0)
        #expect(low.offlineMiningLevel == 2 && low.powerUps == [.offlineEfficiency: 6])
        #expect(approx(low.offlineEfficiency, 0.08))
        // HODL keeps them all.
        hodl.perks = [.hodl]
        #expect(hodl.prestige(at: at(10)) > 0)
        #expect(hodl.offlineMiningLevel == 40)
        #expect(hodl.powerUps == [.offlineEfficiency: 60, .comboBooster: 7, .quickCombos: 1, .comboKeeper: 4, .airdropMagnet: 5])
    }

    @Test func powerUpAmountsAreWhatTheShopShows() {
        #expect(PowerUpID.comboBooster.amount(atLevel: 0) == 2)
        #expect(PowerUpID.comboBooster.amount(atLevel: 7) == 6)
        #expect(PowerUpID.comboBooster.amount(atLevel: 99) == 15)
        #expect(PowerUpID.quickCombos.amount(atLevel: 99) == 6 && approx(PowerUpID.comboKeeper.amount(atLevel: 99), 3))
        #expect(PowerUpID.airdropMagnet.amount(atLevel: 0) == 1 && PowerUpID.airdropMagnet.amount(atLevel: 5) == 2)
        #expect(PowerUpID.bullRunBooster.amount(atLevel: 0) == 7 && PowerUpID.bullRunBooster.amount(atLevel: 5) == 12)
        #expect(PowerUpID.offlineEfficiency.amount(atLevel: 0) == 0.05)
        #expect(PowerUpID.offlineEfficiency.amount(atLevel: 3) == 0.065)
        #expect(PowerUpID.quickCombos.amount(atLevel: 0) == 1)
        #expect(PowerUpID.comboKeeper.amount(atLevel: 1) > PowerUpID.comboKeeper.amount(atLevel: 0))
        for powerUp in PowerUpID.allCases {
            #expect((0..<powerUp.maxLevel).allSatisfy { powerUp.amount(atLevel: $0 + 1) > powerUp.amount(atLevel: $0) }, "\(powerUp)")
        }
    }

    @Test func latePowerUpsWaitForPrestigesAndClimbSteadily() {
        // Airdrop Magnet after two prestiges, Bull Run Booster after three, once lifetime coins
        // reach a tenth of their first price.
        var game = GameState.make(coins: 2e18)
        game.stats.lifetimeCoins = 1e18
        #expect(!game.isRevealed(.airdropMagnet) && !game.isRevealed(.bullRunBooster))
        game.stats.prestiges = 2
        #expect(game.isRevealed(.airdropMagnet) && !game.isRevealed(.bullRunBooster))
        game.stats.prestiges = 3
        #expect(game.isRevealed(.bullRunBooster))
        #expect(PowerUpID.airdropMagnet.shopPrice(afterLevel: 0) == 2e12)
        #expect(PowerUpID.bullRunBooster.shopPrice(afterLevel: 4) == 1e18)
        // The dearest power-up levels (Offline Mining has its own rules) are Combo Booster's and
        // Combo Keeper's last, about 13 quintillion.
        let dearest = PowerUpID.allCases.flatMap { powerUp in (0..<powerUp.maxLevel).map { powerUp.shopPrice(afterLevel: $0) } }.max()
        #expect(dearest == PowerUpID.comboKeeper.shopPrice(afterLevel: PowerUpID.comboKeeper.maxLevel - 1))
        #expect((1.25e19...1.45e19).contains(dearest ?? 0))
        // The combo power-ups' late levels keep one step to the last: ten times dearer each for
        // Combo Booster, a hundred times for Quick Combos and Combo Keeper.
        for (powerUp, from, growth) in [(PowerUpID.comboBooster, 8, 10.0), (.quickCombos, 7, 100), (.comboKeeper, 9, 100)] {
            for level in from..<powerUp.maxLevel {
                let step = powerUp.shopPrice(afterLevel: level) / powerUp.shopPrice(afterLevel: level - 1)
                #expect(abs(step / growth - 1) < 0.06, "\(powerUp) level \(level + 1)")
            }
        }
        // Every level costs more than the one before.
        for powerUp in PowerUpID.allCases {
            #expect((1..<powerUp.maxLevel).allSatisfy { powerUp.shopPrice(afterLevel: $0) > powerUp.shopPrice(afterLevel: $0 - 1) }, "\(powerUp)")
        }
        // Bull Run Booster raises every Bull Run's multiplier: ×7, then ×8.
        #expect(game.bullRunMultiplier == 7)
        let boughtBooster = game.buyPowerUp(.bullRunBooster)
        #expect(boughtBooster && game.bullRunMultiplier == 8)
        game.claimAirdrop(.bullRun, at: t0)
        #expect(game.boost?.multiplier == 8)
        // Airdrop Magnet makes coin and whale airdrops pay 20% more a level.
        var plain = GameState.make(coins: 1e9, miners: minersEarning(20))
        plain.stats.runCoins = 1e9
        var magnet = plain
        magnet.powerUps[.airdropMagnet] = 2
        #expect(magnet.airdropPayMultiplier == 1.4)
        #expect(approx(magnet.coinAirdropAmount, plain.coinAirdropAmount * 1.4, tolerance: 1))
        #expect(approx(magnet.whaleAmount, plain.whaleAmount * 1.4, tolerance: 1))
    }

    @Test func tapBoosterRaisesYourOwnTapsAndNotTheAutomaticOnes() {
        #expect((0..<3).map { PowerUpID.tapBooster.shopPrice(afterLevel: $0) } == [1e7, 1e10, 1e13])
        var game = GameState.make(coins: 2e13, miners: [.server: 100], upgrades: [.automatedClicker, .neuralInterface])
        #expect(!game.isRevealed(.tapBooster))
        game.stats.lifetimeCoins = 1e6
        #expect(game.isRevealed(.tapBooster)) // No prestige needed.
        let tap = game.tapValue(at: t0), idle = game.baseIdleIncome, share = game.autoTapShare
        for level in 1...3 {
            let bought = game.buyPowerUp(.tapBooster)
            #expect(bought)
            #expect(approx(game.tapValue(at: t0), tap * [1.45, 2.1, 3][level - 1], tolerance: 1e-3), "level \(level)")
            #expect(game.baseIdleIncome == idle, "level \(level)")
        }
        #expect(game.powerUpPrice(.tapBooster) == nil)
        #expect(approx(game.autoTapShare, share / 3)) // The same coins are less of a bigger tap.
    }

    @Test func theDearestUpgradesWaitForPrestiges() {
        var game = GameState.make()
        game.stats.runCoins = 1e18
        #expect(!game.isRevealed(.satoshisTouch) && !game.isRevealed(.dysonSwarm))
        #expect(game.isRevealed(.fusionReactor))
        game.stats.prestiges = 1
        #expect(game.isRevealed(.satoshisTouch) && !game.isRevealed(.geothermalPlant))
        game.stats.prestiges = 2
        #expect(game.isRevealed(.geothermalPlant) && !game.isRevealed(.dysonSwarm) && !game.isRevealed(.blackHoleEngine))
        game.stats.prestiges = 3
        #expect(game.isRevealed(.dysonSwarm) && game.isRevealed(.blackHoleEngine))
        game.stats.runCoins = 1.9e17 // Under a tenth of its price.
        #expect(game.isRevealed(.dysonSwarm) && !game.isRevealed(.blackHoleEngine))
        #expect(UpgradeID.allCases.filter { $0.prestigesNeeded > 0 } == [.satoshisTouch, .geothermalPlant, .dysonSwarm, .blackHoleEngine, .proofOfStride, .bonusReward4, .bonusReward5])
        // Bonus Reward IV is the late game's: about 10 quintillion, after the fifth prestige.
        game.stats.runCoins = 1e19
        game.unlockedGames = [.tetris] // Its upgrades wait for a game to play.
        #expect(!game.isRevealed(.bonusReward4))
        game.stats.prestiges = 5
        #expect(game.isRevealed(.bonusReward4))
        #expect((0.95e19...1.05e19).contains(UpgradeID.bonusReward4.cost))
        // Bonus Reward V comes weeks later: about 10 octillion, after the eleventh.
        game.stats.runCoins = 1e28
        #expect(!game.isRevealed(.bonusReward5))
        game.stats.prestiges = 11
        #expect(game.isRevealed(.bonusReward5))
        #expect((0.95e28...1.05e28).contains(UpgradeID.bonusReward5.cost))
    }

    @Test func offlineEfficiencyIsTheFirstPowerUpSoTheShopListsItUnderOfflineMining() {
        #expect(PowerUpID.allCases.first == .offlineEfficiency)
        #expect(Array(PowerUpID.allCases.dropFirst()) == [.comboBooster, .quickCombos, .comboKeeper, .tapBooster, .airdropMagnet, .bullRunBooster])
    }

    @Test func offlineEfficiencyStartsAt5PercentAndAddsHalfAPercentPerLevel() {
        var state = GameState.make()
        #expect(state.offlineEfficiency == 0.05)
        #expect(PowerUpID.offlineEfficiency.maxLevel == 190)
        for level in 0...190 {
            state.powerUps[.offlineEfficiency] = level
            #expect(approx(state.offlineEfficiency, (5 + Double(level) / 2) / 100), "level \(level)")
            #expect(Tuning.offlineEfficiencyPercent(level: level) == 5 + Double(level) / 2)
        }
        #expect(state.offlineEfficiency == 1) // Level 190 pays all of it.
        #expect(Tuning.offlineEfficiencyPercent(level: 199) == 100) // Never more than all.
        #expect(Tuning.offlineEfficiencyPercent(level: -2) == 5)
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 0) == "5%")
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 1) == "5.5%")
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 14) == "12%")
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 190) == "100%")
        // Every level reads as a whole or a half percent.
        #expect((0...190).allSatisfy { PowerUpID.offlineEfficiency.value(atLevel: $0).count <= 5 })
        #expect(PowerUpID.offlineEfficiency.effect(atLevel: 10) == "Time away pays 10% of your income")
        // Time away pays its share from the first second, and more than all of it past 100%.
        #expect(approx(Tuning.awayPaidSeconds(1, share: 0.1), 0.1))
        #expect(approx(Tuning.awayPaidSeconds(59, share: 0.1), 5.9))
        #expect(approx(Tuning.awayPaidSeconds(60, share: 0.1), 6))
        #expect(approx(Tuning.awayPaidSeconds(3_600, share: 0.1), 360))
        #expect(approx(Tuning.awayPaidSeconds(3_600, share: 3), 10_800))
        #expect(Tuning.awayPaidSeconds(-5, share: 1) == 0 && Tuning.awayPaidSeconds(5, share: -1) == 0)
        #expect(approx(state.paidAwaySeconds(7_200), 7_200))
    }

    @Test func offlineEfficiencyIsBoughtLevelByLevelAtTheShopsPrices() {
        // 8,780 for the first (5.5%) to 10 quintillion for the 190th (all of it); no pace or premium.
        let prices = Tuning.offlineEfficiencyPrices
        #expect(prices.count == 190)
        #expect(prices.first == 8_780 && prices.last == 1e19)
        for (level, expected) in prices.enumerated() {
            #expect(PowerUpID.offlineEfficiency.shopPrice(afterLevel: level) == expected, "level \(level + 1)")
            #expect(expected == expected.rounded())
        }
        // Each level costs more than the one before, by no more than 41%.
        for index in 1..<190 {
            #expect((1.05...1.41).contains(prices[index] / prices[index - 1]), "level \(index + 1)")
        }
        // What reaching each share costs in all.
        let toReach: (Int) -> Double = { percent in prices.prefix((percent - 5) * 2).reduce(0, +) }
        let totals: [(percent: Int, coins: Double)] = [
            (10, 190_300), (20, 6e6), (30, 9e7), (50, 8e10), (80, 1.38e16), (100, 5.34e19),
        ]
        for (percent, coins) in totals {
            #expect(percent <= 50 ? toReach(percent) == coins : (0.99...1.01).contains(toReach(percent) / coins), "\(percent)%")
        }
        // It shows in the Shop from the start of the game (the five minutes away are paid at its
        // share), once lifetime coins reach a tenth of its first price.
        var state = GameState.make()
        #expect(!state.isRevealed(.offlineEfficiency))
        state.stats.lifetimeCoins = 877
        #expect(!state.isRevealed(.offlineEfficiency))
        state.stats.lifetimeCoins = 878
        #expect(state.isRevealed(.offlineEfficiency))
        #expect(state.offlineMiningLevel == 0) // No Offline Mining needed.
        for (level, price) in prices.enumerated() {
            state.coins = price
            let bought = state.buyPowerUp(.offlineEfficiency)
            #expect(bought, "level \(level + 1)")
            #expect(state.coins == 0)
            #expect(state.powerUpLevel(.offlineEfficiency) == level + 1)
            #expect(approx(state.offlineEfficiency, (5.5 + Double(level) / 2) / 100), "level \(level + 1)")
        }
        state.coins = 1e300
        let boughtPastTheEnd = state.buyPowerUp(.offlineEfficiency)
        #expect(!boughtPastTheEnd) // Nothing after the 190th.
        #expect(state.offlineEfficiency == 1)
    }

    @Test func rewardIncomeHasAFloorAndIgnoresBoosts() {
        var state = GameState.make()
        #expect(state.rewardIncome == 1)
        state.miners = [.desktop: 50]
        state.boost = Boost(multiplier: 7, endsAt: at(60))
        #expect(approx(state.rewardIncome, 50 * MinerID.desktop.baseRate * 4))
    }

    @Test func multipliersStackMultiplicatively() {
        let state = GameState.make(upgrades: [.stepBooster, .upgradedStepBooster, .ultimateStepBooster, .proofOfStride, .megaStepBooster,
                                              .gigaStepBooster, .bonusReward1, .bonusReward2, .bonusReward3, .bonusReward4])
        #expect(approx(state.stepMultiplier, 187.2)) // 1.3 × 1.6 × 2 × 3 × 3 × 5
        #expect(approx(state.miniGameMultiplier, 45)) // 2 × 2.5 × 3 × 3
    }
}

@Suite("Shop")
struct ShopTests {
    @Test func tiersRevealOneAtATime() {
        var state = GameState.make()
        #expect(state.isRevealed(.chromebook))
        #expect(!state.isRevealed(.desktop))
        state.miners[.chromebook] = 1
        #expect(state.isRevealed(.desktop))
        #expect(!state.isRevealed(.gpuRig))
    }

    @Test func upgradesRevealAtATenthOfTheirPrice() {
        var state = GameState.make()
        #expect(!state.isRevealed(.coinClicker))
        state.stats.runCoins = UpgradeID.coinClicker.cost * 0.1
        #expect(state.isRevealed(.coinClicker))
        #expect(!state.isRevealed(.upgradedClicker))
    }

    @Test func buyingMinersSpendsCoinsAndRecordsStats() {
        var state = GameState.make(coins: 300)
        #expect(state.buy(.chromebook, quantity: 2) == true)
        #expect(state.owned(.chromebook) == 2)
        #expect(state.coins == 300 - 177 + 60) // 82 + 94.3, rounded up; the first of a miner pays 60.
        #expect(state.stats.spent == 177)
        #expect(state.stats.maxOwned[.chromebook] == 2)
        #expect(state.stats.maxTotalMiners == 2)
    }

    @Test func buyingFailsWithoutEnoughCoinsOrBeforeReveal() {
        var state = GameState.make(coins: 79)
        #expect(state.buy(.chromebook, quantity: 1) == false)
        #expect(state.coins == 79)
        state.coins = 1e9
        #expect(state.buy(.desktop, quantity: 1) == false)
        #expect(state.buy(.chromebook, quantity: 0) == false)
        #expect(state.buy(.chromebook, quantity: 100_000) == false) // Price overflows to infinity.
        #expect(state.coins == 1e9)
    }

    @Test func upgradesAreBoughtOnce() {
        var state = GameState.make(coins: 1_000)
        state.stats.runCoins = 1_000
        #expect(state.buy(.coinClicker) == true)
        #expect(state.buy(.coinClicker) == false)
        #expect(state.coins == 1_000 - UpgradeID.coinClicker.cost + 30) // An upgrade pays 30 on day one.
        #expect(state.stats.maxUpgrades == 1)
        #expect(state.buy(.upgradedClicker) == false) // Revealed, but costs more than is left.
    }

    @Test func miniGameUpgradesWaitForAGame() {
        var state = GameState.make(coins: 1e12)
        state.stats.runCoins = 1e12
        #expect(!state.isRevealed(.bonusReward1))
        let early = state.buy(.bonusReward1)
        #expect(!early)
        let unlocked = state.unlock(.blackjack)
        #expect(unlocked)
        #expect(state.isRevealed(.bonusReward1))
        let bought = state.buy(.bonusReward1)
        #expect(bought)
    }

    @Test func hiddenUpgradesCannotBeBought() {
        var state = GameState.make(coins: 1e12)
        #expect(state.buy(.dysonSwarm) == false)
    }

    @Test func miniGamesUnlockOnce() {
        // Hash Chain is the first: an arcade game, which pays coins with nothing to bet.
        var state = GameState.make(coins: 5_000)
        #expect(state.unlock(.snake) == true)
        #expect(state.isUnlocked(.snake))
        #expect(state.unlock(.snake) == false)
        #expect(state.unlock(.tetris) == false)
        // An unlock pays 60 on day one.
        #expect(state.coins == 5_000 - 1_898 + 60) // A list price of 1,000, about 1.9 times that for the opening's pace.
        #expect(MiniGame.tetris.unlockCost == 7_590)
        // 21 Million is the third.
        #expect(MiniGame.allCases.sorted { $0.unlockCost < $1.unlockCost }.prefix(3) == [.snake, .tetris, .blackjack])
    }

    @Test func tappingPaysAndRecords() {
        var state = GameState.make(upgrades: [.coinClicker])
        #expect(state.tap(count: 3, at: t0) == 6)
        #expect(state.coins == 6)
        #expect(state.stats.taps == 3)
        #expect(state.stats.bestTap == 2)
        #expect(state.stats.earnedFromTaps == 6)
        #expect(state.tap(count: 0, at: t0) == 0)
        #expect(state.stats.taps == 3)
    }
}
