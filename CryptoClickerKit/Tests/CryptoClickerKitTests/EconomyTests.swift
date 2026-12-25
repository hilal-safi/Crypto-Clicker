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
        #expect(approx(state.ratePerUnit(of: .server), 68 * 2))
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
        #expect(MinerID.gpuRig.baseRate == 7)
        // ...and every tier from the Server 68% more.
        for miner in MinerID.allCases {
            let boost = miner.tier >= MinerID.server.tier ? 1.68 : 1
            #expect(miner.baseRate == miner.listedRate * boost, "\(miner.name)")
        }
        #expect(approx(MinerID.server.baseRate, 68))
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
        let rates = state.incomeRates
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

    @Test func offlineMiningGrowsByFiveMinutesThenLongerSteps() {
        #expect(GameState.make().offlineCap == 0)
        // The game starts with five minutes of time away; each level pays for more.
        #expect(Tuning.baseAwayTime == 5 * 60)
        #expect(GameState.make().timeAwayLimit == 5 * 60)
        #expect(GameState.offlineCap(level: 1) == 6 * 60) // A minute a level...
        #expect(GameState.offlineCap(level: 5) == 10 * 60)
        #expect(GameState.offlineCap(level: 6) == 12 * 60) // ...then 2 minutes to 20...
        #expect(GameState.offlineCap(level: 10) == 20 * 60)
        #expect(GameState.offlineCap(level: 11) == 25 * 60) // ...then 5 minutes...
        #expect(GameState.offlineCap(level: 18) == 3_600)
        #expect(GameState.offlineCap(level: 42) == 3 * 3_600)
        #expect(GameState.offlineCap(level: 78) == 6 * 3_600) // ...to 6 hours...
        #expect(GameState.offlineCap(level: 79) == 6.25 * 3_600) // ...then 15 minutes to a day...
        #expect(GameState.offlineCap(level: 94) == 10 * 3_600)
        #expect(GameState.offlineCap(level: 150) == 24 * 3_600)
        #expect(GameState.offlineCap(level: 151) == 24.5 * 3_600) // ...then half an hour...
        #expect(GameState.offlineCap(level: 244) == 71 * 3_600)
        #expect(GameState.offlineCap(level: 245) == 72 * 3_600) // ...and the last level an hour.
        #expect(Tuning.offlineMiningMaxLevel == 245)
        #expect(GameState.offlineCap(level: Tuning.offlineMiningMaxLevel) == 72 * 3_600)
        #expect(GameState.offlineCap(level: 500) == 72 * 3_600)
        #expect(GameState.offlineCap(level: -3) == 0)
        // Each level adds its stage's step to the one before.
        for level in 1...Tuning.offlineMiningMaxLevel {
            let before = max(GameState.offlineCap(level: level - 1), Tuning.baseAwayTime)
            let step: TimeInterval = before < 600 ? 60 : before < 1_200 ? 120 : before < 6 * 3_600 ? 300
                : before < 86_400 ? 900 : before < 71 * 3_600 ? 1_800 : 3_600
            #expect(GameState.offlineCap(level: level) == before + step, "level \(level)")
        }
        // Each limit belongs to exactly one level.
        for level in 0...Tuning.offlineMiningMaxLevel {
            #expect(GameState.offlineMiningLevel(reaching: GameState.offlineCap(level: level)) == level)
        }
        #expect(GameState.offlineMiningLevel(reaching: 13 * 60) == 7) // Rounds up to the next level.
        #expect(GameState.offlineMiningLevel(reaching: 2 * 60) == 0)
        #expect(GameState.offlineMiningLevel(reaching: 5 * 60) == 0) // The game starts with five minutes.
        #expect(GameState.offlineMiningLevel(reaching: 7 * 60) == 2)
        #expect(GameState.offlineMiningLevel(reaching: 1e9) == Tuning.offlineMiningMaxLevel)
        // A prestige takes it back to 20 minutes, the tenth level.
        #expect(GameState.offlineMiningLevel(reaching: Tuning.prestigeOfflineMining) == 10)
        // The levels of version 16: from 10 minutes, 5 minutes a level to 6 hours.
        #expect(GameState.version16OfflineCap(level: 1) == 10 * 60 && GameState.version16OfflineCap(level: 71) == 6 * 3_600)
        #expect(GameState.version16OfflineCap(level: 238) == 72 * 3_600 && GameState.version16OfflineCap(level: 999) == 72 * 3_600)
        // The levels of versions 13 to 15, which saves from then are read by: from six minutes, a
        // minute a level to 10 minutes, 5 to an hour, 15 to a day, then half an hour.
        #expect(GameState.version15OfflineCap(level: 1) == 7 * 60)
        #expect(GameState.version15OfflineCap(level: 4) == 10 * 60)
        #expect(GameState.version15OfflineCap(level: 5) == 15 * 60)
        #expect(GameState.version15OfflineCap(level: 14) == 3_600)
        #expect(GameState.version15OfflineCap(level: 15) == 75 * 60)
        #expect(GameState.version15OfflineCap(level: 106) == 24 * 3_600)
        #expect(GameState.version15OfflineCap(level: 202) == 72 * 3_600)
        #expect(GameState.version15OfflineCap(level: 0) == 0 && GameState.version15OfflineCap(level: 999) == 72 * 3_600)
        // The levels before version 13, which the prices from 6 hours are still read off: the table
        // from its sixth level, half an hour a level from 3 hours.
        #expect(Tuning.offlineMiningCurveLevels == 160)
        for level in 1...Tuning.offlineMiningCurveLevels {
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

    @Test func offlineMiningsFiveMinuteLevelsClimbInThreeSteps() {
        var state = GameState.make(coins: 2_900)
        // The levels under 2 hours have their own prices.
        let shop = GameState.offlineMiningShopPrice(level:)
        #expect((1...18).map(shop) == [3_000, 15_000, 18_000, 22_500, 30_000, 33_000, 36_000, 42_000, 51_000, 60_000,
                                       73_000, 87_000, 140_000, 230_000, 360_000, 540_000, 770_000, 974_000])
        #expect(state.offlineMiningPrice == 3_000)
        #expect(state.buyOfflineMining() == false) // Can't afford it yet.
        state.coins = 3_000 + 15_000 + 100
        let first = state.buyOfflineMining()
        #expect(first)
        #expect(state.offlineMiningLevel == 1)
        #expect(state.offlineCap == 6 * 60)
        #expect(state.offlineMiningPrice == 15_000)
        let second = state.buyOfflineMining()
        #expect(second)
        #expect(state.coins == 100)
        #expect(state.offlineCap == 7 * 60)
        // The second hour climbs 2% to 5% a level, up to the curve.
        let twoHours = GameState.offlineMiningLevel(reaching: 2 * 3_600)
        #expect(twoHours == Tuning.offlineMiningFirstLevelPrices.count + 1)
        for level in 19...twoHours {
            #expect((1.02...1.05).contains(shop(level) / shop(level - 1)), "level \(level)")
        }
        // From 2 hours, each 5-minute level a steady step over the one before (in whole coins), on a
        // curve from 20,000 at 10 minutes: 40% to an hour, 7.5% to 3 hours and 13.3% to 6 hours.
        #expect(Tuning.offlineMiningOpeningGrowth.map(\.levels) == [2...11, 12...35, 36...71])
        var expected = Tuning.offlineMiningFirstLevelPrice
        for curveLevel in 2...71 {
            expected *= curveLevel <= 11 ? 1.4 : curveLevel <= 35 ? 1.075 : 1.133
            if curveLevel >= 23 { #expect(shop(curveLevel + 7) == Tuning.whole(expected), "level \(curveLevel + 7)") }
        }
        // Reaching 20 minutes costs 310,500, 30 minutes 470,500, an hour about 3.5 million, 3 hours
        // about 45 million, and 6 hours under 3 billion, a fraction of what reaching ten hours costs.
        let toReach: (Int) -> Double = { (1...$0).map(shop).reduce(0, +) }
        #expect(toReach(10) == 310_500 && toReach(12) == 470_500 && toReach(18) == 3_484_500)
        #expect((3.5e7...4.5e7).contains(toReach(42)))
        #expect(toReach(78) < 3e9 && toReach(78) < toReach(94) / 100)
        // The last 5-minute level costs a third of the first quarter hour after it, the same price
        // a minute.
        #expect((2.9...3.1).contains(shop(79) / shop(78)))
        state.offlineMiningLevel = Tuning.offlineMiningMaxLevel
        state.coins = 1e300
        #expect(state.offlineMiningPrice == nil)
        #expect(state.buyOfflineMining() == false)
        #expect(state.offlineMiningLevel == Tuning.offlineMiningMaxLevel)
    }

    @Test func offlineMiningsPriceCurveClimbsLevelByLevel() {
        // The price curve's levels cost what the same time away costs in the whole table, less 10%:
        // 3,500 for its first and 40% more a level to its tenth, then 35% more a level to three and
        // a half hours (table level 28, curve level 23), in whole coins.
        let cut = Tuning.offlineMiningPriceCut
        #expect(cut == 0.9)
        let price = GameState.offlineMiningCurveShopPrice(curveLevel:)
        for level in 1...23 {
            let table = level + 5
            #expect(price(level) == Tuning.whole(3_500 * pow(1.4, Double(min(table, 10) - 1)) * pow(1.35, Double(max(0, table - 10))) * cut),
                    "level \(level)")
            if level > 6 { #expect(abs(price(level) / price(level - 1) - 1.35) < 0.001, "level \(level)") }
        }
        #expect(price(11) == 393_973)
        #expect(price(23) == 14_436_793)
        // From here on, `tablePrice` is the curve's price for a level of the whole table (five
        // more than the curve's).
        let tablePrice: (Int) -> Double = { price($0 - 5) }
        // After that each level is as many times the one before as on the curve, which is 20% over
        // the curve to table level 30 and 10% after (but see the easing below), less 15% off for
        // levels 31 to 50, 10% to 80 and 5% after, and 10% off all of it.
        let list = GameState.offlineMiningListPrice(level:)
        let curve = GameState.offlineMiningCurvePrice(level:)
        let discount: (Int) -> Double = { $0 <= 30 ? 1 : $0 <= 50 ? 0.85 : $0 <= 80 ? 0.9 : 0.95 }
        // From level 42 to 50 the step eases from 45% by 0.27/38 a level instead.
        let eased: (Int) -> Double? = { (42...50).contains($0) ? 1.45 - 0.27 * Double($0 - 42) / 38 : nil }
        for level in 29...50 {
            let step = (eased(level) ?? list(level) / list(level - 1)) * discount(level) / discount(level - 1)
            #expect(abs(tablePrice(level) / tablePrice(level - 1) - step) < 1e-6, "level \(level)")
        }
        #expect(tablePrice(50) == 8_153_249_141_964) // Fourteen and a half hours (9,059,165,713,293 less 10%).
        // Then it keeps easing to level 105 and holds, so the last level costs 180 sextillion.
        let full: (Int) -> Double = { tablePrice($0) / discount($0) / cut }
        let steps = (51...Tuning.offlineMiningTableLevels).map { full($0) / full($0 - 1) }
        #expect(abs(steps[0] - (1.45 - 0.27 * 9 / 38)) < 1e-9) // Carries on from the first easing.
        #expect(zip(steps, steps.dropFirst()).prefix(54).allSatisfy { $0 > $1 }) // Gentler each level to 105.
        #expect(steps.suffix(60).allSatisfy { abs($0 - steps[54]) < 1e-9 }) // Then steady.
        #expect((1.17...1.2).contains(steps[54])) // About 18%.
        #expect(abs(price(Tuning.offlineMiningCurveLevels) / (2e23 * cut) - 1) < 1e-9)
        #expect(tablePrice(30) == 70_723_791) // Full price (78,581,989 less 10%).
        #expect(tablePrice(31) == 121_967_270) // 15% off (135,519,188 less 10%).
        for level in 28...Tuning.offlineMiningTableLevels {
            #expect(approx(list(level), curve(level) * (level <= 30 ? 1.2 : 1.1)), "level \(level)")
        }
        // Every level costs more than the one before.
        #expect((1...Tuning.offlineMiningCurveLevels - 1).allSatisfy { price($0 + 1) > price($0) })
        #expect(approx(GameState.offlineMiningListPrice(level: 41), 1.3e11 * 1.1)) // Ten hours.
        #expect(approx(GameState.offlineMiningListPrice(level: 69), 1e16 * 1.1)) // A day.
        #expect(approx(GameState.offlineMiningListPrice(level: Tuning.offlineMiningTableLevels), 1e23 * 1.1)) // Three days.
    }

    @Test func offlineMiningCostsWhatTheCurveChargesForItsLimit() {
        let shop = GameState.offlineMiningShopPrice(level:)
        let curve = GameState.offlineMiningCurveShopPrice(curveLevel:)
        // From 6 and a half hours, every limit the curve has costs in the Shop what the curve
        // charges for it...
        for curveLevel in 29..<Tuning.offlineMiningCurveLevels - 1 {
            let cap = GameState.version12OfflineCap(level: curveLevel)
            let level = GameState.offlineMiningLevel(reaching: cap)
            #expect(GameState.offlineCap(level: level) == cap, "curve level \(curveLevel)")
            #expect(shop(level) == curve(curveLevel), "curve level \(curveLevel)")
        }
        // ...so from a day on, the levels are the curve's own, and the last, an hour, costs both of
        // the curve's last half hours...
        #expect((150..<Tuning.offlineMiningMaxLevel).allSatisfy { shop($0) == curve($0 - 86) })
        #expect(shop(Tuning.offlineMiningMaxLevel) == curve(159) + curve(160))
        // ...and each quarter hour from 6 hours to a day costs midway (in proportion) between the
        // curve's half hours either side of it.
        let atCap: (TimeInterval) -> Double = { cap in GameState.offlineMiningCurve.first { $0.cap == cap }!.price }
        for level in stride(from: 79, through: 149, by: 2) {
            let cap = GameState.offlineCap(level: level)
            let midway = (atCap(cap - 900) * atCap(cap + 900)).squareRoot()
            #expect(abs(shop(level) - midway) <= 1, "level \(level)")
        }
        // Every level costs more than the one before.
        #expect((1..<Tuning.offlineMiningMaxLevel).allSatisfy { shop($0 + 1) > shop($0) })
        #expect(shop(1) == 3_000)
        #expect(shop(0) == shop(1) && shop(999) == shop(Tuning.offlineMiningMaxLevel))
        // The game charges the Shop's price for the next level, moved by the difficulty.
        var state = GameState.make()
        state.offlineMiningLevel = 22
        #expect(state.offlineMiningPrice == shop(23))
        state.offlineMiningLevel = 105
        #expect(state.offlineMiningPrice == shop(106))
    }

    @Test func aPrestigeTakesPowerUpsBackUnlessHODLKeepsThem() {
        var state = GameState.make(coins: 5, miners: [.desktop: 3])
        state.offlineMiningLevel = 40
        state.powerUps = [.offlineEfficiency: 60, .comboBooster: 7, .quickCombos: 1, .comboKeeper: 4, .airdropMagnet: 5]
        state.stats.lifetimeCoins = 1e11
        var hodl = state
        #expect(state.prestige(at: at(10)) > 0)
        // Offline Mining back to 20 minutes, Offline Efficiency to 20%, the others to half their
        // levels, rounded up.
        #expect(state.offlineCap == 20 * 60)
        #expect(approx(state.offlineEfficiency, 0.2))
        #expect(state.powerUps == [.offlineEfficiency: 15, .comboBooster: 4, .quickCombos: 1, .comboKeeper: 2, .airdropMagnet: 3])
        // Less than that stays as it was.
        var low = GameState.make()
        low.offlineMiningLevel = 2
        low.powerUps = [.offlineEfficiency: 6]
        low.stats.lifetimeCoins = 1e11
        #expect(low.prestige(at: at(10)) > 0)
        #expect(low.offlineMiningLevel == 2 && low.powerUps == [.offlineEfficiency: 6])
        #expect(approx(low.offlineEfficiency, 0.11))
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
        #expect(PowerUpID.offlineEfficiency.amount(atLevel: 3) == 0.08)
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
        #expect(UpgradeID.allCases.filter { $0.prestigesNeeded > 0 } == [.satoshisTouch, .geothermalPlant, .dysonSwarm, .blackHoleEngine, .proofOfStride])
    }

    @Test func offlineEfficiencyIsTheFirstPowerUpSoTheShopListsItUnderOfflineMining() {
        #expect(PowerUpID.allCases.first == .offlineEfficiency)
        #expect(Array(PowerUpID.allCases.dropFirst()) == [.comboBooster, .quickCombos, .comboKeeper, .airdropMagnet, .bullRunBooster])
    }

    @Test func offlineEfficiencyStartsAt5PercentAndAdds1PercentPerLevel() {
        var state = GameState.make()
        #expect(state.offlineEfficiency == 0.05)
        #expect(PowerUpID.offlineEfficiency.maxLevel == 95)
        for level in 0...95 {
            state.powerUps[.offlineEfficiency] = level
            #expect(approx(state.offlineEfficiency, (5 + Double(level)) / 100), "level \(level)")
            #expect(Tuning.offlineEfficiencyPercent(level: level) == 5 + Double(level))
        }
        #expect(state.offlineEfficiency == 1) // Level 95 pays all of it.
        #expect(Tuning.offlineEfficiencyPercent(level: 99) == 100) // Never more than all.
        #expect(Tuning.offlineEfficiencyPercent(level: -2) == 5)
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 0) == "5%")
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 1) == "6%")
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 7) == "12%")
        #expect(PowerUpID.offlineEfficiency.value(atLevel: 95) == "100%")
        #expect(PowerUpID.offlineEfficiency.effect(atLevel: 5) == "Time away pays 10% of your income")
        // A gap under a minute is live play, paid in full; time away pays the share.
        #expect(Tuning.awayPaidSeconds(30, efficiency: 0.1) == 30)
        #expect(Tuning.awayPaidSeconds(59, efficiency: 0.1) == 59)
        #expect(approx(Tuning.awayPaidSeconds(60, efficiency: 0.1), 6))
        #expect(approx(Tuning.awayPaidSeconds(3_600, efficiency: 0.1), 360))
        #expect(approx(Tuning.awayPaidSeconds(3_600, efficiency: 1), 3_600))
        #expect(approx(state.paidAwaySeconds(7_200), 7_200))
    }

    @Test func offlineEfficiencyIsBoughtInNinetyFiveLevelsAtTheShopsPrices() {
        // 15,000 for the first (6%) to 1.7 quintillion for the 95th (all of it); no pace or premium.
        let prices: [Double] = [
            15_000, 22_200, 33_000, 48_000, 72_000, 95_000, 130_000, 170_000,
            220_000, 290_000, 390_000, 520_000, 680_000, 900_000, 1.2e6, 1.6e6,
            2.1e6, 2.8e6, 3.7e6, 4.9e6, 6.3e6, 8.3e6, 1.1e7, 1.4e7,
            1.9e7, 2.3e7, 2.8e7, 3.5e7, 4.6e7, 6.1e7, 9.1e7, 1.3e8,
            2e8, 3e8, 4.4e8, 6.6e8, 9.8e8, 1.5e9, 2.2e9, 3.2e9,
            4.8e9, 7.2e9, 1.1e10, 1.6e10, 2.4e10, 3.5e10, 5.2e10, 7.8e10,
            1.2e11, 1.7e11, 2.1e11, 2.5e11, 3e11, 3.6e11, 4.3e11, 5.2e11,
            6.2e11, 7.4e11, 8.8e11, 1e12, 1.2e12, 1.5e12, 1.8e12, 2.2e12,
            2.8e12, 3.6e12, 4.7e12, 6.1e12, 8.2e12, 1.1e13, 1.5e13, 2.1e13,
            3e13, 4.2e13, 6.1e13, 9e13, 1.3e14, 2e14, 3.1e14, 4.8e14,
            7.5e14, 1.2e15, 1.9e15, 3.2e15, 5.2e15, 8.8e15, 1.5e16, 2.6e16,
            4.5e16, 8e16, 1.4e17, 2.6e17, 4.9e17, 9.1e17, 1.7e18,
        ]
        #expect(Tuning.offlineEfficiencyPrices == prices)
        #expect(prices.count == 95)
        for (level, expected) in prices.enumerated() {
            #expect(PowerUpID.offlineEfficiency.shopPrice(afterLevel: level) == expected, "level \(level + 1)")
        }
        // Reaching 10% costs 190,200, 20% about 4.8 million and 30% about 78 million.
        let toReach: (Int) -> Double = { prices.prefix($0).reduce(0, +) }
        #expect(toReach(5) == 190_200 && toReach(15) == 4_785_200 && toReach(25) == 78_485_200)
        // Up to 65%, each level costs 13% to 55% more than the one before.
        for index in 1..<60 {
            #expect((1.13...1.55).contains(prices[index] / prices[index - 1]), "level \(index + 1)")
        }
        // After that each step is a little bigger, from about 1.2 to about 1.9, with no jumps.
        for index in 60..<95 {
            #expect((1.15...1.95).contains(prices[index] / prices[index - 1]), "level \(index + 1)")
        }
        #expect(prices[94] / prices[93] > 1.8)
        // Every level costs more than the one before.
        #expect(zip(prices, prices.dropFirst()).allSatisfy { $0 < $1 })
        #expect(prices.reduce(0, +) == 3_688_477_937_972_485_120) // All 95 levels.
        // It shows in the Shop from the start of the game (the five minutes away are paid at its
        // share), once lifetime coins reach a tenth of its first price.
        var state = GameState.make(coins: 4e18)
        #expect(!state.isRevealed(.offlineEfficiency))
        state.stats.lifetimeCoins = 1_499
        #expect(!state.isRevealed(.offlineEfficiency))
        state.stats.lifetimeCoins = 1_500
        #expect(state.isRevealed(.offlineEfficiency))
        #expect(state.offlineMiningLevel == 0) // No Offline Mining needed.
        for (level, price) in prices.enumerated() {
            let before = state.coins
            let bought = state.buyPowerUp(.offlineEfficiency)
            #expect(bought, "level \(level + 1)")
            #expect(state.coins == before - price)
            #expect(state.powerUpLevel(.offlineEfficiency) == level + 1)
            #expect(approx(state.offlineEfficiency, (6 + Double(level)) / 100), "level \(level + 1)")
        }
        #expect(state.powerUpLevel(.offlineEfficiency) == 95)
        let boughtPastTheEnd = state.buyPowerUp(.offlineEfficiency)
        #expect(!boughtPastTheEnd) // Nothing after the 95th.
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
                                              .gigaStepBooster, .bonusReward1, .bonusReward2, .bonusReward3])
        #expect(approx(state.stepMultiplier, 187.2)) // 1.3 × 1.6 × 2 × 3 × 3 × 5
        #expect(approx(state.miniGameMultiplier, 10.5)) // 2 × 1.75 × 3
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
        #expect(state.coins == 300 - 177 + 20) // 82 + 94.3, rounded up; the first of a miner pays 20.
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
        #expect(state.coins == 1_000 - UpgradeID.coinClicker.cost + 20) // An upgrade pays 20 on day one.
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
        var state = GameState.make(coins: 5_000)
        #expect(state.unlock(.blackjack) == true)
        #expect(state.isUnlocked(.blackjack))
        #expect(state.unlock(.blackjack) == false)
        #expect(state.unlock(.tetris) == false)
        // An unlock pays 20 on day one.
        #expect(state.coins == 5_000 - 1_898 + 20) // A list price of 1,000, about 1.9 times that for the opening's pace.
        #expect(MiniGame.tetris.unlockCost == 7_590)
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
