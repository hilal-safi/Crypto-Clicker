import Foundation

/// What a one-time upgrade does once bought.
public enum UpgradeEffect: Sendable, Equatable {
    /// Adds to the flat value of every tap.
    case tapFlat(Double)
    /// Taps also earn this share of production per second.
    case tapPercent(Double)
    /// Taps performed automatically every second.
    case autoTaps(Double)
    /// Multiplies all miner production.
    case production(Double)
    /// Multiplies step rewards.
    case steps(Double)
    /// Multiplies mini-game rewards.
    case miniGames(Double)
}

public enum UpgradeCategory: String, CaseIterable, Sendable {
    case tapping = "Tapping"
    case production = "Production"
    case steps = "Steps"
    case miniGames = "Mini-games"
}

/// One-time purchases. They appear in the shop once this run has earned
/// a tenth of their price, so the list grows as the player does.
///
/// Tapping upgrades keep taps worth having all game long: each makes every tap also earn a share
/// of a second's production, adding up to 115% of a second's worth per tap at the end.
/// (Offline earnings used to be upgrades here; they are now the Offline Mining power-up.)
public enum UpgradeID: String, CaseIterable, Codable, Sendable, Identifiable {
    case coinClicker, upgradedClicker, automatedClicker, mechanicalKeyboard, roboticFinger, neuralInterface
    case hapticEngine, satoshisTouch
    case overclocking, liquidCooling, fiberUplink, asicChips, immersionCooling, solarFarm, fusionReactor, geothermalPlant, dysonSwarm
    case blackHoleEngine
    case stepBooster, upgradedStepBooster, ultimateStepBooster, gigaStepBooster, megaStepBooster, proofOfStride
    case bonusReward1, bonusReward2, bonusReward3, bonusReward4, bonusReward5

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .coinClicker: localized("Coin Clicker")
        case .upgradedClicker: localized("Upgraded Clicker")
        case .automatedClicker: localized("Automated Clicker")
        case .mechanicalKeyboard: localized("Mechanical Keyboard")
        case .roboticFinger: localized("Robotic Finger")
        case .neuralInterface: localized("Neural Interface")
        case .hapticEngine: localized("Haptic Engine")
        case .satoshisTouch: localized("Satoshi's Touch")
        case .overclocking: localized("Overclocking")
        case .liquidCooling: localized("Liquid Cooling")
        case .fiberUplink: localized("Fiber Uplink")
        case .asicChips: localized("ASIC Chips")
        case .immersionCooling: localized("Immersion Cooling")
        case .solarFarm: localized("Solar Farm")
        case .fusionReactor: localized("Fusion Reactor")
        case .geothermalPlant: localized("Geothermal Plant")
        case .dysonSwarm: localized("Dyson Swarm")
        case .blackHoleEngine: localized("Black Hole Engine")
        case .stepBooster: localized("Step Booster")
        case .upgradedStepBooster: localized("Upgraded Step Booster")
        case .ultimateStepBooster: localized("Ultimate Step Booster")
        case .gigaStepBooster: localized("Giga Step Booster")
        case .megaStepBooster: localized("Mega Step Booster")
        case .proofOfStride: localized("Proof of Stride")
        case .bonusReward1: localized("Bonus Reward I")
        case .bonusReward2: localized("Bonus Reward II")
        case .bonusReward3: localized("Bonus Reward III")
        case .bonusReward4: localized("Bonus Reward IV")
        case .bonusReward5: localized("Bonus Reward V")
        }
    }

    /// SF Symbol shown in the shop.
    public var symbol: String {
        switch self {
        case .coinClicker: "hand.tap.fill"
        case .upgradedClicker: "cursorarrow.click.2"
        case .automatedClicker: "gearshape.2.fill"
        case .mechanicalKeyboard: "keyboard.fill"
        case .roboticFinger: "hand.point.up.braille.fill"
        case .neuralInterface: "brain.head.profile"
        case .hapticEngine: "waveform.path"
        case .satoshisTouch: "hand.raised.fingers.spread.fill"
        case .overclocking: "speedometer"
        case .liquidCooling: "drop.fill"
        case .fiberUplink: "network"
        case .asicChips: "memorychip.fill"
        case .immersionCooling: "snowflake"
        case .solarFarm: "sun.max.fill"
        case .fusionReactor: "atom"
        case .geothermalPlant: "mountain.2.fill"
        case .dysonSwarm: "sun.dust.fill"
        case .blackHoleEngine: "hurricane"
        case .stepBooster: "figure.walk"
        case .upgradedStepBooster: "figure.run"
        case .ultimateStepBooster: "figure.run.circle.fill"
        case .gigaStepBooster: "figure.climbing"
        case .megaStepBooster: "figure.hiking"
        case .proofOfStride: "shoeprints.fill"
        case .bonusReward1: "gift.fill"
        case .bonusReward2: "star.fill"
        case .bonusReward3: "crown.fill"
        case .bonusReward4: "trophy.fill"
        case .bonusReward5: "medal.fill"
        }
    }

    /// The price: the list price, raised by the game's pace and the Shop's premium (see
    /// `Tuning.shopPrice`), then by `priceRaise` and `Tuning.upgradePriceRaise`, in whole coins.
    public var cost: Double { Tuning.whole(Tuning.shopPrice(listCost) * priceRaise * Tuning.upgradePriceRaise) }

    /// Prestiges before the Shop shows this upgrade: the dearest few wait
    /// (`Tuning.lateUpgradePrestiges`), so the runs after the first have something new to reach.
    public var prestigesNeeded: Int {
        switch self {
        case .satoshisTouch: Tuning.lateUpgradePrestiges[0]
        case .geothermalPlant: Tuning.lateUpgradePrestiges[1]
        case .dysonSwarm: Tuning.lateUpgradePrestiges[2]
        case .proofOfStride: Tuning.lateUpgradePrestiges[3]
        case .blackHoleEngine: Tuning.lateUpgradePrestiges[4]
        case .bonusReward4: Tuning.lateUpgradePrestiges[5]
        case .bonusReward5: Tuning.lateUpgradePrestiges[6]
        default: 0
        }
    }

    /// How many times the Shop's usual price the upgrades bought around a million coins cost, so
    /// the climb from there takes longer: Bonus Reward I and Robotic Finger twice, Mechanical
    /// Keyboard and Upgraded Step Booster five times, Liquid Cooling ten times. 1 for the rest.
    public var priceRaise: Double {
        switch self {
        case .bonusReward1, .roboticFinger: 2
        case .mechanicalKeyboard, .upgradedStepBooster: 5
        case .liquidCooling: 10
        default: 1
        }
    }

    /// Whether it adds coins per second or per tap (step and mini-game upgrades raise other rewards).
    public var addsCoins: Bool { category == .tapping || category == .production }

    /// The price before the pace adjustment.
    public var listCost: Double {
        switch self {
        case .coinClicker: 100
        case .upgradedClicker: 2_000
        case .automatedClicker: 20_000
        case .mechanicalKeyboard: 250_000
        case .roboticFinger: 12_000_000
        case .neuralInterface: 250_000_000
        case .hapticEngine: 25_000_000_000
        case .satoshisTouch: 2_500_000_000_000
        case .overclocking: 7_000
        // From Liquid Cooling, each costs about six times the one before, so they come one at a time
        // through the first run: about 17 million, 110 million, 660 million, 4 billion and 24 billion
        // in the Shop, then the Fusion Reactor at about 300 billion. The three that wait for prestiges
        // are spread out the same way, about a hundred times apart, up to about 2 quintillion.
        case .liquidCooling: 800_000
        case .immersionCooling: 50_000_000
        case .fiberUplink: 300_000_000
        case .asicChips: 1_900_000_000
        case .solarFarm: 11_000_000_000
        case .fusionReactor: 140_000_000_000
        case .geothermalPlant: 58_000_000_000_000
        case .dysonSwarm: 7_000_000_000_000_000
        case .blackHoleEngine: 870_000_000_000_000_000
        case .stepBooster: 25_000
        case .upgradedStepBooster: 2_500_000
        case .ultimateStepBooster: 2_500_000_000
        // Later in a run (after the fifth day of the first one): the first days' walks pay a
        // little, later ones a lot more.
        case .gigaStepBooster: 100_000_000_000
        // In the trillions, so walking keeps paying as income grows.
        case .megaStepBooster: 1_000_000_000_000
        // The last and biggest one, for long runs and later prestiges.
        case .proofOfStride: 100_000_000_000_000
        case .bonusReward1: 50_000
        case .bonusReward2: 50_000_000
        case .bonusReward3: 50_000_000_000
        // The late game's: about 10 quintillion in the Shop, after the fifth prestige.
        case .bonusReward4: 4_350_000_000_000_000_000
        // And one for the weeks after that: about 10 octillion, after the eleventh prestige, when a
        // minute in the arcade had fallen to a third of a minute's tapping.
        case .bonusReward5: 4.35e27
        }
    }

    public var effect: UpgradeEffect {
        switch self {
        case .coinClicker: .tapFlat(1)
        case .upgradedClicker: .tapPercent(0.1)
        // The early automatic taps come half again as fast, the late ones at half speed: together
        // 2 a second, so they make about 32% of the income at the end of a run (`Tuning.autoTapStrength`).
        case .automatedClicker: .autoTaps(1.5)
        case .mechanicalKeyboard: .tapPercent(0.2)
        case .roboticFinger: .autoTaps(0.5)
        case .neuralInterface: .tapPercent(0.20)
        case .hapticEngine: .tapPercent(0.25)
        case .satoshisTouch: .tapPercent(0.35)
        // The first two are weaker, so the opening and the second day go slower; Immersion
        // Cooling makes up for some of that from the third day. Fiber Uplink adds less than Solar
        // Farm, so the three in the millions don't race. The last three are weaker too, so later
        // runs don't race (automatic taps and Immersion Cooling made them much faster). All ten
        // together: ×85.
        case .overclocking: .production(1.25)
        case .liquidCooling, .immersionCooling: .production(1.5)
        case .fiberUplink: .production(1.8)
        case .solarFarm: .production(2)
        case .fusionReactor: .production(2.5)
        case .asicChips, .dysonSwarm: .production(1.5)
        case .geothermalPlant: .production(1.25)
        case .blackHoleEngine: .production(1.2)
        case .stepBooster: .steps(1.3)
        case .upgradedStepBooster: .steps(1.6)
        case .ultimateStepBooster: .steps(2)
        case .gigaStepBooster, .megaStepBooster: .steps(3)
        case .proofOfStride: .steps(5)
        case .bonusReward1: .miniGames(2)
        case .bonusReward2: .miniGames(2.5)
        // The first three together make mini-game rewards 15 times as big, the fourth 45 times and
        // the fifth, for the late game, 135 times: 2 × 2.5 × 3 × 3 × 3.
        case .bonusReward3, .bonusReward4, .bonusReward5: .miniGames(3)
        }
    }

    public var category: UpgradeCategory {
        switch effect {
        case .tapFlat, .tapPercent, .autoTaps: .tapping
        case .production: .production
        case .steps: .steps
        case .miniGames: .miniGames
        }
    }

    public var summary: String {
        switch effect {
        case .tapFlat(let value): localized("Taps earn +\(CoinFormat.short(value)) coin")
        case .tapPercent(let share): localized("Every tap also earns \(CoinFormat.percent(share)) of a second's production")
        case .autoTaps(let rate):
            rate == 1
                ? localized("+1 automatic tap per second, worth \(CoinFormat.percent(Tuning.autoTapStrength)) of a tap")
                : localized("+\(CoinFormat.rate(rate)) automatic taps per second, worth \(CoinFormat.percent(Tuning.autoTapStrength)) of a tap")
        case .production(let factor): localized("All miners produce \(CoinFormat.multiplier(factor))")
        case .steps(let factor): localized("Steps earn \(CoinFormat.multiplier(factor))")
        case .miniGames(let factor): localized("Mini-game rewards \(CoinFormat.multiplier(factor))")
        }
    }

    /// Upgrades from earlier versions that are now Offline Mining, and the hours away each grants.
    static let legacyOfflineHours: [String: Double] = ["cloudBackup": 4, "serverLease": 8, "alwaysOnRig": 24]
}
