import Foundation

/// Power-ups bought in levels with coins, like Offline Mining (which keeps its own rules: see
/// `GameState.offlineMiningLevel`). A prestige halves their levels, and takes Offline Efficiency
/// back to 20%, unless the HODL perk keeps them all. Offline Efficiency raises the share
/// of the income that time away pays, from 5% to all of it, in 190 levels of half a percent; it comes first
/// so the Shop lists it right under Offline Mining. Three build up the coin's combo: Combo Booster
/// raises the biggest combo from ×2 to ×15 (half a step a level for six levels, then a whole one
/// for ten), Quick Combos makes each step of a combo come sooner, up to 6 times as fast, and
/// Combo Keeper gives more time between taps before a combo ends, up to 3 seconds. Tap Booster makes
/// the player's own taps (not the automatic ones) earn up to three times as much. The last two
/// are for the late game: Airdrop Magnet makes coin and whale airdrops pay up to twice as much,
/// and Bull Run Booster raises a Bull Run's multiplier from ×7 to ×12. Each climbs at its own
/// steady rate to the end, so the last levels of the combo power-ups cost 1.3 to 13 quintillion.
public enum PowerUpID: String, CaseIterable, Codable, Sendable, Identifiable {
    case offlineEfficiency, comboBooster, quickCombos, comboKeeper, tapBooster, airdropMagnet, bullRunBooster

    public var id: String { rawValue }

    /// Prestiges before the Shop shows this power-up: the late ones wait (`Tuning.latePowerUpPrestiges`).
    public var prestigesNeeded: Int {
        switch self {
        case .airdropMagnet: Tuning.latePowerUpPrestiges[0]
        case .bullRunBooster: Tuning.latePowerUpPrestiges[1]
        default: 0
        }
    }

    /// Whether this power-up builds up the coin's combo.
    public var isCombo: Bool { self == .comboBooster || self == .quickCombos || self == .comboKeeper }

    public var name: String {
        switch self {
        case .comboBooster: localized("Combo Booster")
        case .quickCombos: localized("Quick Combos")
        case .comboKeeper: localized("Combo Keeper")
        case .tapBooster: localized("Tap Booster")
        case .offlineEfficiency: localized("Offline Efficiency")
        case .airdropMagnet: localized("Airdrop Magnet")
        case .bullRunBooster: localized("Bull Run Booster")
        }
    }

    /// SF Symbol for the Shop.
    public var symbol: String {
        switch self {
        case .comboBooster: "flame.fill"
        case .quickCombos: "hare.fill"
        case .comboKeeper: "timer"
        case .tapBooster: "hand.point.up.left.fill"
        case .offlineEfficiency: "gauge.with.dots.needle.67percent"
        case .airdropMagnet: "gift.fill"
        case .bullRunBooster: "chart.line.uptrend.xyaxis"
        }
    }

    public var summary: String {
        switch self {
        case .comboBooster:
            localized("Raises the biggest combo, up to ×\(CoinFormat.compact(Self.boosterTop)).")
        case .quickCombos:
            localized("Combos build faster, up to \(CoinFormat.compact(Self.quickTop))× as fast.")
        case .comboKeeper:
            localized("A combo waits longer for your next tap, up to \(Self.seconds(Self.keeperTop)).")
        case .tapBooster:
            localized("Your own taps earn more, up to \(CoinFormat.compact(amount(atLevel: maxLevel)))×.")
        case .offlineEfficiency:
            localized("Miners earn more while the app is closed, up to your full income.")
        case .airdropMagnet:
            localized("Coin and whale airdrops pay more, up to \(CoinFormat.compact(amount(atLevel: maxLevel)))× as much.")
        case .bullRunBooster:
            localized("Bull Runs multiply production by more, up to ×\(CoinFormat.compact(amount(atLevel: maxLevel))).")
        }
    }

    public var maxLevel: Int {
        switch self {
        case .comboBooster: Tuning.comboBoosterLevels + Tuning.comboBoosterTopLevels
        case .quickCombos: Tuning.quickCombosLevels + Tuning.quickCombosTopLevels
        case .comboKeeper: Tuning.comboKeeperLevels + Tuning.comboKeeperTopLevels
        case .offlineEfficiency: Tuning.offlineEfficiencyPrices.count
        case .tapBooster: Tuning.tapBoosterPrices.count
        case .airdropMagnet: Tuning.airdropMagnetPrices.count
        case .bullRunBooster: Tuning.bullRunBoosterPrices.count
        }
    }

    /// What the Shop charges for the level after `level` on Normal: for the combo power-ups, the
    /// list price with the pace and the Shop's premium, less a share (`priceAdjustment`); for the
    /// others, their Shop prices as listed. The game's difficulty moves both
    /// (`GameState.powerUpPrice`).
    public func shopPrice(afterLevel level: Int) -> Double {
        guard isCombo else { return listPrice(afterLevel: level) }
        return Tuning.shopPrice(listPrice(afterLevel: level), adjustedBy: priceAdjustment(afterLevel: level))
    }

    /// The share of the list price a combo power-up's level costs, to help tapping keep up: cut by
    /// 10% twice, then 20% more for the first stretch of levels and 10% more for the late one.
    func priceAdjustment(afterLevel level: Int) -> Double {
        level < firstStretch ? 0.81 * 0.8 : 0.81 * 0.9
    }

    /// How many levels a combo power-up's first, cheaper stretch has.
    var firstStretch: Int {
        switch self {
        case .comboBooster: Tuning.comboBoosterLevels
        case .quickCombos: Tuning.quickCombosLevels
        case .comboKeeper: Tuning.comboKeeperLevels
        case .offlineEfficiency, .tapBooster, .airdropMagnet, .bullRunBooster: 0
        }
    }

    /// The list price of the level after `level` (so `0` is the first level's), before the pace
    /// and the Shop's premium (see `Tuning.shopPrice`) for the combo power-ups; the Shop's price
    /// for the others. Each combo power-up has a first stretch of levels and a dearer late one.
    public func listPrice(afterLevel level: Int) -> Double {
        let level = max(0, level)
        func staged(_ levels: Int, _ base: Double, _ growth: Double, _ topBase: Double, _ topGrowth: Double) -> Double {
            level < levels ? base * pow(growth, Double(level)) : topBase * pow(topGrowth, Double(level - levels))
        }
        func listed(_ prices: [Double]) -> Double { prices[min(level, prices.count - 1)] }
        return switch self {
        case .comboBooster:
            staged(Tuning.comboBoosterLevels, Tuning.comboBoosterBaseCost, Tuning.comboBoosterCostGrowth,
                   Tuning.comboBoosterTopBaseCost, Tuning.comboBoosterTopCostGrowth)
        case .quickCombos:
            staged(Tuning.quickCombosLevels, Tuning.quickCombosBaseCost, Tuning.quickCombosCostGrowth,
                   Tuning.quickCombosTopBaseCost, Tuning.quickCombosTopCostGrowth)
        case .comboKeeper:
            staged(Tuning.comboKeeperLevels, Tuning.comboKeeperBaseCost, Tuning.comboKeeperCostGrowth,
                   Tuning.comboKeeperTopBaseCost, Tuning.comboKeeperTopCostGrowth)
        case .offlineEfficiency: listed(Tuning.offlineEfficiencyPrices)
        case .tapBooster: listed(Tuning.tapBoosterPrices)
        case .airdropMagnet: listed(Tuning.airdropMagnetPrices)
        case .bullRunBooster: listed(Tuning.bullRunBoosterPrices)
        }
    }

    /// What this power-up gives at `level` on its own, for the Shop: "Biggest combo ×3.5",
    /// "Combos build 2.5× as fast".
    public func effect(atLevel level: Int) -> String {
        let level = Double(min(max(0, level), maxLevel))
        return switch self {
        case .comboBooster:
            localized("Biggest combo ×\(CoinFormat.compact(Self.biggestCombo(boosterLevel: Int(level))))")
        case .quickCombos:
            localized("Combos build \(CoinFormat.compact(1 + level * Tuning.quickComboStep))× as fast")
        case .comboKeeper:
            localized("Combos wait \(Self.seconds(Self.keeperWindow(level: level))) between taps")
        case .offlineEfficiency:
            localized("Time away pays \(Self.percent(level: level)) of your income")
        case .tapBooster:
            localized("Your own taps earn \(CoinFormat.compact(amount(atLevel: Int(level))))× as much")
        case .airdropMagnet:
            localized("Coin and whale airdrops pay \(CoinFormat.compact(amount(atLevel: Int(level))))× as much")
        case .bullRunBooster:
            localized("Bull Runs multiply production ×\(CoinFormat.compact(amount(atLevel: Int(level))))")
        }
    }

    /// What this power-up gives at `level`, as the value alone for the Shop's Now and Next: "×4.5",
    /// "3× as fast", "0.84s".
    public func value(atLevel level: Int) -> String {
        valueText(amount(atLevel: level))
    }

    /// An `amount(atLevel:)` written as `value(atLevel:)` writes it, for the ends of the Shop's bar.
    public func valueText(_ amount: Double) -> String {
        switch self {
        case .comboBooster, .tapBooster, .bullRunBooster: "×\(CoinFormat.compact(amount))"
        case .quickCombos: localized("\(CoinFormat.compact(amount))× as fast")
        case .comboKeeper: Self.seconds(amount)
        case .offlineEfficiency: CoinFormat.percent(amount)
        case .airdropMagnet: localized("\(CoinFormat.compact(amount))× as much")
        }
    }

    /// What `value(atLevel:)` shows, as a number, so the purchase popup can say how many times a
    /// level raised it and the Shop's bar how far along it is: the biggest combo, how fast combos
    /// build, the seconds a combo waits, the share of the income time away pays, how many times
    /// taps or airdrops pay, or a Bull Run's multiplier.
    public func amount(atLevel level: Int) -> Double {
        let level = Double(min(max(0, level), maxLevel))
        return switch self {
        case .comboBooster: Self.biggestCombo(boosterLevel: Int(level))
        case .quickCombos: 1 + level * Tuning.quickComboStep
        case .comboKeeper: Self.keeperWindow(level: level)
        case .offlineEfficiency: Tuning.offlineEfficiencyPercent(level: Int(level)) / 100
        case .tapBooster: level > 0 ? Tuning.tapBoosterMultiples[Int(level) - 1] : 1
        case .airdropMagnet: 1 + level * Tuning.airdropMagnetStep
        case .bullRunBooster: Tuning.bullRunMultiplier + level * Tuning.bullRunBoosterStep
        }
    }

    /// What `value(atLevel:)` measures, for the Shop: "Biggest combo".
    public var valueName: String {
        switch self {
        case .comboBooster: localized("Biggest combo")
        case .quickCombos: localized("Combo speed")
        case .comboKeeper: localized("Time between taps")
        case .offlineEfficiency: localized("Income while away")
        case .tapBooster: localized("Your taps")
        case .airdropMagnet: localized("Airdrop coins")
        case .bullRunBooster: localized("Bull Run")
        }
    }

    /// The share of the income that time away pays at Offline Efficiency's `level`: "5%", "12.5%".
    static func percent(level: Double) -> String {
        CoinFormat.percent(Tuning.offlineEfficiencyPercent(level: Int(level)) / 100)
    }

    /// A short time in seconds: "0.6s", "1.2s", "0.84s".
    static func seconds(_ value: TimeInterval) -> String {
        "\(CoinFormat.compact((value * 100).rounded() / 100))s"
    }

    /// The time between taps with Combo Keeper at its last level.
    static var keeperTop: TimeInterval {
        keeperWindow(level: Double(PowerUpID.comboKeeper.maxLevel))
    }

    /// Time between taps before a combo ends with Combo Keeper at `level`.
    static func keeperWindow(level: Double) -> TimeInterval {
        Tuning.comboWindow + level * Tuning.comboKeeperStep
    }

    /// The biggest combo with Combo Booster at its last level: ×15.
    static var boosterTop: Double {
        biggestCombo(boosterLevel: PowerUpID.comboBooster.maxLevel)
    }

    /// The biggest combo with Combo Booster at `level` (before Combo Master): ×2, half a step a
    /// level to ×5 at the sixth, then a whole one a level to ×15 at the sixteenth.
    public static func biggestCombo(boosterLevel level: Int) -> Double {
        let level = min(max(0, level), PowerUpID.comboBooster.maxLevel)
        return Tuning.comboMaxMultiplier
            + Double(min(level, Tuning.comboBoosterLevels)) * Tuning.comboBoosterStep
            + Double(max(0, level - Tuning.comboBoosterLevels)) * Tuning.comboBoosterTopStep
    }

    /// How fast combos build with Quick Combos at its last level.
    static var quickTop: Double {
        1 + Double(PowerUpID.quickCombos.maxLevel) * Tuning.quickComboStep
    }
}
