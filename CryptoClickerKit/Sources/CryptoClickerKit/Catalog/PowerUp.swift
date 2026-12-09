import Foundation

/// Power-ups bought in levels with coins and kept through prestiges, like Offline Mining (which
/// keeps its own rules: see `GameState.offlineMiningLevel`). Offline Efficiency raises the share
/// of the income that time away pays, from 5% to all of it, in 38 levels of 2.5%; it comes first
/// so the Shop lists it right under Offline Mining. The other three build up the coin's combo:
/// Combo Booster raises the biggest combo from ×2 to ×10 (half a step a level for six levels, then
/// a whole one for five: it took in Combo Overdrive, which did those five), Quick Combos makes
/// each step of a combo come sooner, up to four times as fast, and Combo Keeper gives more time
/// between taps before a combo ends, up to twice as long.
public enum PowerUpID: String, CaseIterable, Codable, Sendable, Identifiable {
    case offlineEfficiency, comboBooster, quickCombos, comboKeeper

    public var id: String { rawValue }

    /// Whether this power-up builds up the coin's combo (every one but Offline Efficiency).
    public var isCombo: Bool { self != .offlineEfficiency }

    /// Whether the Shop draws a bar per level: not for Offline Efficiency, which has too many and
    /// shows one bar from 5% to 100% instead.
    public var showsLevelPips: Bool { self != .offlineEfficiency }

    public var name: String {
        switch self {
        case .comboBooster: localized("Combo Booster")
        case .quickCombos: localized("Quick Combos")
        case .comboKeeper: localized("Combo Keeper")
        case .offlineEfficiency: localized("Offline Efficiency")
        }
    }

    /// SF Symbol for the Shop.
    public var symbol: String {
        switch self {
        case .comboBooster: "flame.fill"
        case .quickCombos: "hare.fill"
        case .comboKeeper: "timer"
        case .offlineEfficiency: "gauge.with.dots.needle.67percent"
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
        case .offlineEfficiency:
            localized("Miners earn more while the app is closed, up to your full income.")
        }
    }

    public var maxLevel: Int {
        switch self {
        case .comboBooster: Tuning.comboBoosterLevels + Tuning.comboBoosterTopLevels
        case .quickCombos: 6
        case .comboKeeper: 8
        case .offlineEfficiency: Tuning.offlineEfficiencyPrices.count
        }
    }

    /// What the Shop charges for the level after `level` on Normal: the list price with the pace
    /// and the Shop's premium, less 19% (the tapping power-ups were cut by 10% twice to help tapping
    /// keep up). Offline Efficiency's prices are the Shop's own, as listed. The game's difficulty
    /// moves both (`GameState.powerUpPrice`).
    public func shopPrice(afterLevel level: Int) -> Double {
        if self == .offlineEfficiency { return listPrice(afterLevel: level) }
        return Tuning.shopPrice(listPrice(afterLevel: level), adjustedBy: Self.priceAdjustment)
    }

    static let priceAdjustment = 0.81

    /// The list price of the level after `level` (so `0` is the first level's), before the pace
    /// and the Shop's premium (see `Tuning.shopPrice`).
    public func listPrice(afterLevel level: Int) -> Double {
        let level = Double(max(0, level))
        return switch self {
        // Its first six levels, then the five that were Combo Overdrive's, at the same prices.
        case .comboBooster: level < Double(Tuning.comboBoosterLevels)
            ? Tuning.comboBoosterBaseCost * pow(Tuning.comboBoosterCostGrowth, level)
            : Tuning.comboBoosterTopBaseCost * pow(Tuning.comboBoosterTopCostGrowth, level - Double(Tuning.comboBoosterLevels))
        case .quickCombos: Tuning.quickCombosBaseCost * pow(Tuning.quickCombosCostGrowth, level)
        case .comboKeeper: Tuning.comboKeeperBaseCost * pow(Tuning.comboKeeperCostGrowth, level)
        case .offlineEfficiency:
            Tuning.offlineEfficiencyPrices[min(Int(level), Tuning.offlineEfficiencyPrices.count - 1)]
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
        }
    }

    /// What this power-up gives at `level`, as the value alone for the Shop's Now and Next: "×4.5",
    /// "3× as fast", "0.84s".
    public func value(atLevel level: Int) -> String {
        let level = Double(min(max(0, level), maxLevel))
        return switch self {
        case .comboBooster: "×\(CoinFormat.compact(Self.biggestCombo(boosterLevel: Int(level))))"
        case .quickCombos: localized("\(CoinFormat.compact(1 + level * Tuning.quickComboStep))× as fast")
        case .comboKeeper: Self.seconds(Self.keeperWindow(level: level))
        case .offlineEfficiency: Self.percent(level: level)
        }
    }

    /// What `value(atLevel:)` shows, as a number, so the purchase popup can say how many times a
    /// level raised it: the biggest combo, how fast combos build, the seconds a combo waits, or the
    /// share of the income time away pays.
    public func amount(atLevel level: Int) -> Double {
        let level = Double(min(max(0, level), maxLevel))
        return switch self {
        case .comboBooster: Self.biggestCombo(boosterLevel: Int(level))
        case .quickCombos: 1 + level * Tuning.quickComboStep
        case .comboKeeper: Self.keeperWindow(level: level)
        case .offlineEfficiency: Tuning.offlineEfficiencyPercent(level: Int(level)) / 100
        }
    }

    /// What `value(atLevel:)` measures, for the Shop: "Biggest combo".
    public var valueName: String {
        switch self {
        case .comboBooster: localized("Biggest combo")
        case .quickCombos: localized("Combo speed")
        case .comboKeeper: localized("Time between taps")
        case .offlineEfficiency: localized("Income while away")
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

    /// The biggest combo with Combo Booster at its last level: ×10.
    static var boosterTop: Double {
        biggestCombo(boosterLevel: PowerUpID.comboBooster.maxLevel)
    }

    /// The biggest combo with Combo Booster at `level` (before Combo Master): ×2, half a step a
    /// level to ×5 at the sixth, then a whole one a level to ×10 at the eleventh.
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
