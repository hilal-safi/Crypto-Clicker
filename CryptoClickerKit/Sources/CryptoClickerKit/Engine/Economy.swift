import Foundation

/// Prices, multipliers and income.
///
/// Coins are whole: prices are rounded up, and every payout (a tap, a step, a reward) is a whole
/// number of coins. Only income per second is fractional; it builds up between ticks, and the
/// balance is always shown rounded down.
extension GameState {
    // MARK: Ownership

    public func owned(_ miner: MinerID) -> Int { miners[miner, default: 0] }

    public func tokenCount(_ token: TokenID) -> Int { tokens[token, default: 0] }

    public var totalMiners: Int { miners.values.reduce(0, +) }

    public func hasPerk(_ perk: PerkID) -> Bool { perks.contains(perk) }

    /// Tiers appear one at a time: a miner shows once the tier before it is owned. The last
    /// tiers also wait for prestiges (`MinerID.prestigesNeeded`).
    public func isRevealed(_ miner: MinerID) -> Bool {
        if owned(miner) > 0 { return true }
        if stats.prestiges < miner.prestigesNeeded { return false }
        guard let previous = miner.previous else { return true }
        return owned(previous) > 0
    }

    /// Upgrades appear once this run has earned a tenth of their price. Step upgrades also wait
    /// until steps are unlocked, and mini-game upgrades until a game is.
    public func isRevealed(_ upgrade: UpgradeID) -> Bool {
        if upgrades.contains(upgrade) { return true }
        if stats.prestiges < upgrade.prestigesNeeded { return false }
        if upgrade.category == .steps && !areStepsUnlocked { return false }
        if upgrade.category == .miniGames && unlockedGames.isEmpty { return false }
        return stats.runCoins >= upgradePrice(upgrade) * 0.1
    }

    public func isUnlocked(_ game: MiniGame) -> Bool { unlockedGames.contains(game) }

    // MARK: Prices

    /// Miner prices after perks and difficulty: Bulk Discount takes 10% off, and Easy and Hard
    /// move them (`Difficulty.costMultiplier`).
    var minerPriceFactor: Double { (hasPerk(.bulkDiscount) ? 0.9 : 1) * difficulty.costMultiplier }

    /// What an upgrade costs in this game (its catalog cost, moved by the difficulty).
    public func upgradePrice(_ upgrade: UpgradeID) -> Double {
        Self.wholePrice(upgrade.cost * difficulty.costMultiplier)
    }

    /// What unlocking a game in the Arcade costs in this game (moved by the difficulty).
    public func unlockPrice(_ game: MiniGame) -> Double {
        Self.wholePrice(game.unlockCost * difficulty.costMultiplier)
    }

    /// Price of the unit at position `index` (0 is the first unit), in whole coins.
    public func unitPrice(_ miner: MinerID, index: Int) -> Double {
        Self.wholePrice(miner.baseCost * minerPriceFactor * pow(Tuning.costGrowth, Double(index))
            * miner.openingPriceShare(index: index))
    }

    /// Total price of the next `quantity` units: the geometric series, rounded up to a whole coin.
    /// Closed-form, so the shop can price "Buy Max" for hundreds of units without looping.
    public func price(of miner: MinerID, quantity: Int) -> Double {
        guard quantity > 0 else { return 0 }
        let growth = Tuning.costGrowth
        let owned = owned(miner)
        let first = miner.baseCost * minerPriceFactor * pow(growth, Double(owned))
        var total = first * ((pow(growth, Double(quantity)) - 1) / (growth - 1))
        // The first few GPU Rigs and Servers cost less (`MinerID.openingPriceShares`).
        let shares = miner.openingPriceShares
        if owned < shares.count {
            for index in owned..<min(owned + quantity, shares.count) {
                total -= miner.baseCost * minerPriceFactor * pow(growth, Double(index)) * (1 - shares[index])
            }
        }
        return Self.wholePrice(total)
    }

    /// How many units the current balance (or `budget`) can buy right now.
    public func maxAffordable(_ miner: MinerID, budget: Double? = nil) -> Int {
        let money = budget ?? coins
        let first = miner.baseCost * minerPriceFactor * pow(Tuning.costGrowth, Double(owned(miner)))
        guard money.isFinite, first > 0, money >= price(of: miner, quantity: 1) else { return 0 }
        let growth = Tuning.costGrowth
        let estimate = log(money * (growth - 1) / first + 1) / log(growth)
        var count = estimate.isFinite ? Int(min(max(estimate, 0), 100_000)) : 0
        // The closed form can be off by one either way after rounding.
        while count > 0 && price(of: miner, quantity: count) > money { count -= 1 }
        var guardSteps = 0
        while guardSteps < 8 && price(of: miner, quantity: count + 1) <= money {
            count += 1
            guardSteps += 1
        }
        return count
    }

    /// Rounds a price up to a whole coin, ignoring floating-point noise just above a whole number.
    static func wholePrice(_ value: Double) -> Double {
        guard value.isFinite, value < 0x1p52 else { return value } // Larger doubles are already whole.
        return max(0, (value - 1e-6).rounded(.up))
    }

    /// Rounds a payout to the nearest whole coin.
    static func wholeCoins(_ value: Double, minimum: Double = 0) -> Double {
        guard value.isFinite else { return minimum }
        return max(minimum, value.rounded())
    }

    /// The upgrades owned, in catalog order, so the products of their multipliers come out exactly
    /// the same however the set happens to be ordered (after a save and a load, say).
    var orderedUpgrades: [UpgradeID] { UpgradeID.allCases.filter(upgrades.contains) }

    // MARK: Miner Mk upgrades

    /// Mk upgrades bought for `miner` this run.
    public func minerUpgradeLevel(_ miner: MinerID) -> Int { minerUpgrades[miner, default: 0] }

    /// The units of `miner` that reveal its Mk upgrade at `level` (0 is Mk II), if one is left.
    public static func minerUpgradeThreshold(level: Int) -> Int? {
        Tuning.minerUpgradeThresholds.indices.contains(level) ? Tuning.minerUpgradeThresholds[level] : nil
    }

    /// Price of the Mk upgrade at `level` for `miner`: about ten units at the count that reveals it.
    public func minerUpgradePrice(_ miner: MinerID, level: Int) -> Double? {
        guard let threshold = Self.minerUpgradeThreshold(level: level) else { return nil }
        return Self.wholePrice(miner.baseCost * minerPriceFactor * pow(Tuning.costGrowth, Double(threshold))
                               * Tuning.minerUpgradeUnits)
    }

    /// The next Mk upgrade for `miner`, once enough units are owned to reveal it.
    public func availableMinerUpgrade(_ miner: MinerID) -> (level: Int, price: Double)? {
        let level = minerUpgradeLevel(miner)
        guard let threshold = Self.minerUpgradeThreshold(level: level), owned(miner) >= threshold,
              let price = minerUpgradePrice(miner, level: level) else { return nil }
        return (level, price)
    }

    // MARK: Multipliers

    public static func milestoneMultiplier(owned: Int) -> Double {
        let reached = Tuning.milestones.lazy.filter { owned >= $0 }.count
        return pow(Tuning.milestoneMultiplier, Double(reached))
    }

    /// The next owned count that doubles this miner's output, if any remain.
    public func nextMilestone(for miner: MinerID) -> Int? {
        let count = owned(miner)
        return Tuning.milestones.first { $0 > count }
    }

    public var upgradeProductionMultiplier: Double {
        orderedUpgrades.reduce(1) { result, upgrade in
            if case .production(let factor) = upgrade.effect { return result * factor }
            return result
        }
    }

    /// Production multiplier from every prestige point ever earned (spent or not).
    public var prestigeBonus: Double { (1 + prestigeGain(prestigePoints)) * veteranBonus(prestiges: stats.prestiges) }

    /// What Veteran multiplies production by after `prestiges` prestiges: 3% for each, up to 50.
    func veteranBonus(prestiges: Int) -> Double {
        guard hasPerk(.veteran) else { return 1 }
        return 1 + Double(min(max(0, prestiges), Tuning.veteranPrestiges)) * Tuning.veteranStep
    }

    public var earnedAchievementTiers: Int { achievementTiers.values.reduce(0, +) }

    /// Production per achievement star: Compound Interest doubles it.
    public var productionPerAchievementTier: Double {
        Tuning.productionPerAchievementTier * (hasPerk(.compoundInterest) ? 2 : 1)
    }

    public var achievementBonus: Double {
        1 + Double(earnedAchievementTiers) * productionPerAchievementTier
    }

    /// Every permanent multiplier on miner production.
    public var globalMultiplier: Double {
        upgradeProductionMultiplier * prestigeBonus * achievementBonus * difficulty.productionMultiplier
    }

    public func boostMultiplier(at date: Date) -> Double {
        guard let boost, date < boost.endsAt else { return 1 }
        return boost.multiplier
    }

    public func activeBoost(at date: Date) -> Boost? {
        guard let boost, date < boost.endsAt else { return nil }
        return boost
    }

    // MARK: Legacy

    /// Tiers at least `Tuning.legacyTierGap` above `miner` with `Tuning.legacyUnits` or more units,
    /// up to `Tuning.legacyMaxTiers`.
    public func legacyTiers(for miner: MinerID) -> Int {
        min(Tuning.legacyMaxTiers, MinerID.allCases.dropFirst(miner.tier + Tuning.legacyTierGap).count { owned($0) >= Tuning.legacyUnits })
    }

    /// What Legacy multiplies `miner` by: ×5 for each tier from four above it with 100 units (1 until
    /// the late game).
    public func legacyMultiplier(_ miner: MinerID) -> Double {
        pow(Tuning.legacyMultiplier, Double(legacyTiers(for: miner)))
    }

    /// The older miners (owned ones) that `miner` will lift with Legacy once it reaches
    /// `Tuning.legacyUnits`: every tier at least `Tuning.legacyTierGap` below it that isn't
    /// already counting `Tuning.legacyMaxTiers`. Empty once it has, or when none are old enough or
    /// owned.
    public func legacyBeneficiaries(of miner: MinerID) -> [MinerID] {
        guard owned(miner) < Tuning.legacyUnits, miner.tier >= Tuning.legacyTierGap else { return [] }
        return MinerID.allCases.prefix(miner.tier - Tuning.legacyTierGap + 1)
            .filter { owned($0) > 0 && legacyTiers(for: $0) < Tuning.legacyMaxTiers }
    }

    // MARK: Production

    /// Output multiplier for one miner tier: its milestones, its Mk upgrades and Legacy.
    func tierMultiplier(_ miner: MinerID, owned count: Int) -> Double {
        Self.milestoneMultiplier(owned: count)
            * pow(Tuning.minerUpgradeMultiplier, Double(minerUpgradeLevel(miner)))
            * legacyMultiplier(miner)
    }

    /// Coins per second from all units of one miner, without temporary boosts.
    public func rate(of miner: MinerID) -> Double {
        let count = owned(miner)
        guard count > 0 else { return 0 }
        return Double(count) * miner.baseRate * tierMultiplier(miner, owned: count) * globalMultiplier
    }

    /// Coins per second one more unit would add right now (ignores the milestone it might reach).
    public func ratePerUnit(of miner: MinerID) -> Double {
        miner.baseRate * tierMultiplier(miner, owned: owned(miner)) * globalMultiplier
    }

    /// Miner production without temporary boosts.
    public var baseProduction: Double {
        MinerID.allCases.reduce(0) { $0 + rate(of: $1) }
    }

    /// Production now, with any Bull Run and the active bonus.
    public func production(at date: Date) -> Double {
        baseProduction * boostMultiplier(at: date) * (1 + activeBonus(at: date))
    }

    // MARK: Tapping

    var tapFlatTotal: Double {
        orderedUpgrades.reduce(1) { result, upgrade in
            if case .tapFlat(let value) = upgrade.effect { return result + value }
            return result
        }
    }

    /// Share of a second's production each tap also earns.
    public var tapShare: Double {
        orderedUpgrades.reduce(0) { result, upgrade in
            if case .tapPercent(let share) = upgrade.effect { return result + share }
            return result
        }
    }

    public var autoTapsPerSecond: Double {
        orderedUpgrades.reduce(0) { result, upgrade in
            if case .autoTaps(let rate) = upgrade.effect { return result + rate }
            return result
        }
    }

    /// The flat part of a tap, which grows with prestige and achievements.
    public var tapBase: Double { tapFlatTotal * prestigeBonus * achievementBonus }

    /// Strong Fingers makes every tap earn 50% more.
    public var tapPerkMultiplier: Double { hasPerk(.strongFingers) ? 1.5 : 1 }

    /// Tap Booster makes the player's own taps earn more.
    public var tapBoosterMultiplier: Double {
        PowerUpID.tapBooster.amount(atLevel: powerUpLevel(.tapBooster))
    }

    /// Coins one of the player's taps earns with `production` coins per second: the flat part plus
    /// a share of production, with Tap Booster, rounded to a whole coin and never less than one.
    func tapValue(production: Double) -> Double {
        Self.wholeCoins((tapBase + tapShare * production) * tapPerkMultiplier * tapBoosterMultiplier, minimum: 1)
    }

    /// Whether the `number`-th tap of the game is a golden one, which pays
    /// `Tuning.goldenTapMultiplier` times as much with Golden Touch. They come at random, but the
    /// same tap always is or isn't one, so reopening the app can't change it.
    public func isGoldenTap(_ number: Int) -> Bool {
        guard hasPerk(.goldenTouch) else { return false }
        var generator = SeededGenerator(seed: UInt64(clamping: number))
        return generator.next() % UInt64(Tuning.goldenTapOdds) == 0
    }

    /// The same without Tap Booster, which automatic taps don't get.
    private func plainTapValue(production: Double) -> Double {
        Self.wholeCoins((tapBase + tapShare * production) * tapPerkMultiplier, minimum: 1)
    }

    public func tapValue(at date: Date) -> Double { tapValue(production: production(at: date)) }

    /// What a tap earns without a boost: what purchases change, for the Shop's purchase popup.
    public var baseTapValue: Double { tapValue(production: baseProduction) }

    /// What an automatic tap is worth, as a share of a tap without Tap Booster: Auto Clicker Pro
    /// doubles it.
    var autoTapStrength: Double {
        Tuning.autoTapStrength * (hasPerk(.autoClickerPro) ? 2 : 1)
    }

    /// What an automatic tap is worth, as a share of one of the player's taps now.
    public var autoTapShare: Double { autoTapStrength / tapBoosterMultiplier }

    /// Coins per second from automatic taps.
    func autoTapIncome(production: Double) -> Double {
        autoTapsPerSecond * autoTapStrength * plainTapValue(production: production)
    }

    /// Income that arrives without any input: miners plus automatic taps.
    public func idleIncome(at date: Date) -> Double {
        let production = production(at: date)
        return production + autoTapIncome(production: production)
    }

    /// Idle income per second without a boost, and while the current boost (if any) runs, both with
    /// production bigger by the share `active` (the active bonus, while the app is open).
    func incomeRates(active: Double = 0) -> (normal: Double, boosted: Double) {
        let base = baseProduction * (1 + active)
        let normal = base + autoTapIncome(production: base)
        guard let boost else { return (normal, normal) }
        let boostedProduction = base * boost.multiplier
        return (normal, boostedProduction + autoTapIncome(production: boostedProduction))
    }

    // MARK: Combos

    /// A power-up's level, from 0.
    public func powerUpLevel(_ powerUp: PowerUpID) -> Int {
        min(max(0, powerUps[powerUp, default: 0]), powerUp.maxLevel)
    }

    /// The biggest combo multiplier: ×2, raised by Combo Booster up to ×15. Combo Master's combos
    /// reach at least ×3.
    public var comboMaxMultiplier: Double {
        let raised = PowerUpID.biggestCombo(boosterLevel: powerUpLevel(.comboBooster))
        let withPerk = hasPerk(.comboMaster) ? max(Tuning.comboMasterMultiplier, raised) : raised
        return min(Tuning.comboTopMultiplier, withPerk)
    }

    /// How much faster than at first a combo builds: Quick Combos (up to 6×), and Combo Master
    /// doubles it.
    public var comboSpeed: Double {
        (1 + Double(powerUpLevel(.quickCombos)) * Tuning.quickComboStep) * (hasPerk(.comboMaster) ? 2 : 1)
    }

    /// Quick taps for each +0.1 of a combo (on average).
    public var comboTapsPerStep: Double { Tuning.comboTapsPerStep / comboSpeed }

    /// How long a combo waits for the next tap: `Tuning.comboWindow`, 0.2s longer for each level of
    /// Combo Keeper, up to 2.2s.
    public var comboWindow: TimeInterval {
        PowerUpID.keeperWindow(level: Double(powerUpLevel(.comboKeeper)))
    }

    /// Quick taps in a row, counting the first, that reach the biggest combo.
    public var comboTapsToMax: Int {
        let steps = ((comboMaxMultiplier - 1) / Tuning.comboStep).rounded()
        return Int((steps * comboTapsPerStep - 1e-9).rounded(.up)) + 1
    }

    /// The multiplier for a tap that is the `streak`-th quick tap in a row (the first is ×1). It
    /// climbs by 0.1 every `comboTapsPerStep` taps, up to the biggest combo.
    public func comboMultiplier(streak: Int) -> Double {
        guard streak > 1 else { return 1 }
        let steps = (Double(streak - 1) / comboTapsPerStep + 1e-9).rounded(.down)
        // Steps over ten, rather than steps times 0.1, keeps the tenths exact (1.3, not 1.3000000000000003).
        return min(comboMaxMultiplier, 1 + steps / (1 / Tuning.comboStep).rounded())
    }

    /// The quick taps that still count toward the combo `gap` after the last one, when it was the
    /// `streak`-th in a row. All of them until the combo's time is up; then none, or with Unbroken
    /// half of those the combo needed, halved again each time as long passes without a tap.
    public func comboStreak(_ streak: Int, after gap: TimeInterval) -> Int {
        guard gap > comboWindow else { return streak }
        guard hasPerk(.unbroken), streak > 1 else { return 0 }
        let missed = Int(min(gap / comboWindow, 32))
        let left = min(streak, comboTapsToMax) >> missed
        return left > 1 ? left : 0
    }

    // MARK: Offline Mining

    /// Time away that Offline Mining pays for at `level`: 6 minutes for the first (the game starts
    /// with 5, `Tuning.baseAwayTime`), then more a level the longer it gets, up to three days
    /// (`Tuning.offlineMiningStages`).
    public static func offlineCap(level: Int) -> TimeInterval {
        staged(level: level, maxLevel: Tuning.offlineMiningMaxLevel, from: Tuning.baseAwayTime, stages: Tuning.offlineMiningStages)
    }

    /// What Offline Mining levels paid for in version 17: 6 minutes for the first, a minute a level up
    /// to 10 minutes, 2 minutes up to 20, 5 minutes up to 6 hours, 15 minutes up to a day, half an
    /// hour up to 71 hours and an hour for the last, 245 levels in all.
    static func version17OfflineCap(level: Int) -> TimeInterval {
        staged(level: level, maxLevel: 245, from: Tuning.baseAwayTime, stages: version17OfflineMiningStages)
    }

    private static let version17OfflineMiningStages: [(upTo: TimeInterval, step: TimeInterval)] = [
        (10 * 60, 60), (20 * 60, 2 * 60), (6 * 3_600, 5 * 60), (24 * 3_600, 15 * 60), (71 * 3_600, 30 * 60),
        (72 * 3_600, 3_600),
    ]

    /// What Offline Mining levels paid for in version 16: 10 minutes for the first, then 5 minutes
    /// a level up to 6 hours, 15 minutes up to a day, half an hour up to 71 hours and an hour for
    /// the last, 238 levels in all.
    static func version16OfflineCap(level: Int) -> TimeInterval {
        staged(level: level, maxLevel: 238, from: Tuning.baseAwayTime, stages: version16OfflineMiningStages)
    }

    private static let version16OfflineMiningStages: [(upTo: TimeInterval, step: TimeInterval)] = [
        (6 * 3_600, 5 * 60), (24 * 3_600, 15 * 60), (71 * 3_600, 30 * 60), (72 * 3_600, 3_600),
    ]

    /// What Offline Mining levels paid for in versions 13 to 15: 7 minutes for the first (the game
    /// started with 6), then a minute a level up to 10 minutes, 5 minutes up to an hour, 15 minutes
    /// up to a day and half an hour up to three days, 202 levels in all.
    static func version15OfflineCap(level: Int) -> TimeInterval {
        staged(level: level, maxLevel: 202, from: 6 * 60, stages: version15OfflineMiningStages)
    }

    private static let version15OfflineMiningStages: [(upTo: TimeInterval, step: TimeInterval)] = [
        (10 * 60, 60), (3_600, 5 * 60), (24 * 3_600, 15 * 60), (72 * 3_600, 30 * 60),
    ]

    /// Time away at `level` of a ladder that starts at `from` and adds each stage's step until the
    /// limit reaches its `upTo`.
    private static func staged(level: Int, maxLevel: Int, from: TimeInterval,
                               stages: [(upTo: TimeInterval, step: TimeInterval)]) -> TimeInterval {
        var levels = min(max(0, level), maxLevel)
        guard levels > 0 else { return 0 }
        var cap = from
        for stage in stages where levels > 0 && cap < stage.upTo {
            let inStage = min(levels, Int(((stage.upTo - cap) / stage.step).rounded()))
            cap += Double(inStage) * stage.step
            levels -= inStage
        }
        return cap
    }

    /// Time away at `level` of the table that versions 8 to 12 took their levels from: a minute a
    /// level from two minutes to 10, 5 minutes to an hour, 15 minutes to 3 hours, then half an hour
    /// up to three days.
    static func tableCap(level: Int) -> TimeInterval {
        staged(level: level, maxLevel: tableLevels, from: 60, stages: tableStages)
    }

    private static let tableStages: [(upTo: TimeInterval, step: TimeInterval)] = [
        (10 * 60, 60), (3_600, 5 * 60), (3 * 3_600, 15 * 60), (72 * 3_600, 30 * 60),
    ]

    /// Levels in that table: 9 + 10 + 8 + 138.
    static let tableLevels = 165

    /// What Offline Mining levels paid for in version 8: the whole table, from two minutes, up to
    /// 165 levels.
    static func version8OfflineCap(level: Int) -> TimeInterval {
        tableCap(level: level)
    }

    /// What Offline Mining levels paid for in version 9: the table from its fourth level, so the
    /// first paid for five minutes.
    static func version9OfflineCap(level: Int) -> TimeInterval {
        let level = min(max(0, level), tableLevels - 3)
        return level > 0 ? tableCap(level: level + 3) : 0
    }

    /// What Offline Mining levels paid for in versions 11 and 12: the table from its sixth level, so
    /// the first paid for seven minutes, and half an hour a level from three hours.
    static func version12OfflineCap(level: Int) -> TimeInterval {
        let level = min(max(0, level), tableLevels - 5)
        return level > 0 ? tableCap(level: level + 5) : 0
    }

    /// What Offline Mining levels paid for in version 10: the table from its fifth level, so the
    /// first paid for six minutes.
    static func version10OfflineCap(level: Int) -> TimeInterval {
        let level = min(max(0, level), tableLevels - 4)
        return level > 0 ? tableCap(level: level + 4) : 0
    }

    /// What Offline Mining levels paid for in version 7: a minute each up to 10 minutes, 5 minutes
    /// up to an hour, 15 minutes up to 3 hours, then half an hour up to three days.
    static func version7OfflineCap(level: Int) -> TimeInterval {
        var levels = min(max(0, level), 166)
        var cap: TimeInterval = 0
        let stages: [(upTo: TimeInterval, step: TimeInterval)] = [(600, 60), (3_600, 300), (10_800, 900), (259_200, 1_800)]
        for stage in stages where levels > 0 {
            let inStage = min(levels, Int(((stage.upTo - cap) / stage.step).rounded()))
            cap += Double(inStage) * stage.step
            levels -= inStage
        }
        return cap
    }

    /// What Offline Mining levels paid for in version 6: five minutes each up to an hour, then half
    /// an hour each up to three days.
    static func version6OfflineCap(level: Int) -> TimeInterval {
        let level = min(max(0, level), 154)
        return Double(min(level, 12)) * 300 + Double(max(0, level - 12)) * 1_800
    }

    /// The lowest Offline Mining level that pays for at least `cap` away (the last level for more
    /// than it pays), and none at all for what the game starts with.
    static func offlineMiningLevel(reaching cap: TimeInterval) -> Int {
        guard cap > Tuning.baseAwayTime else { return 0 }
        return (1...Tuning.offlineMiningMaxLevel).first { offlineCap(level: $0) >= cap } ?? Tuning.offlineMiningMaxLevel
    }

    /// What Offline Mining levels paid for before version 6: half an hour each up to a day, then an
    /// hour each up to three days.
    static func version5OfflineCap(level: Int) -> TimeInterval {
        let level = min(max(0, level), 96)
        return Double(min(level, 48)) * 1_800 + Double(max(0, level - 48)) * 3_600
    }

    /// What Offline Mining's `level` (the first is 1) costs in the Shop, in whole coins, on Normal.
    public static func offlineMiningShopPrice(level: Int) -> Double {
        Tuning.offlineMiningPrices[min(max(1, level), Tuning.offlineMiningMaxLevel) - 1]
    }

    /// How long miners keep earning while the app is closed: nothing until Offline Mining is bought.
    public var offlineCap: TimeInterval { Self.offlineCap(level: offlineMiningLevel) }

    /// The most time away one absence pays: the Offline Mining limit, but never less than the five
    /// minutes the game starts with.
    public var timeAwayLimit: TimeInterval { max(offlineCap, Tuning.baseAwayTime) }

    /// The share of the income that Offline Efficiency makes time away pay, from 0.05 up to 1: 5%,
    /// and 0.5% more for each level.
    public var offlineEfficiency: Double {
        Tuning.offlineEfficiencyPercent(level: powerUpLevel(.offlineEfficiency)) / 100
    }

    /// The share of the income time away pays: Offline Efficiency's, times what the offline
    /// milestone reached multiplies it by (`offlineBonus`), so it can pass 1 late in the game.
    public var awayShare: Double { offlineEfficiency * offlineBonus }

    /// The seconds of full-rate income that `away` seconds of time away pay now.
    public func paidAwaySeconds(_ away: TimeInterval) -> TimeInterval {
        Tuning.awayPaidSeconds(away, share: awayShare)
    }

    /// Price of the next Offline Mining level, or `nil` once it is at the maximum.
    public var offlineMiningPrice: Double? { offlineMiningPrice(levels: 1) }

    /// What Offline Mining's `level` costs in this game (moved by the difficulty).
    func offlineMiningPrice(level: Int) -> Double {
        Self.wholePrice(Self.offlineMiningShopPrice(level: level) * difficulty.costMultiplier)
    }

    // MARK: Airdrops

    /// Airdrops fall once `Tuning.airdropUnlockCoins` have been mined in all (and a miner is owned).
    public var areAirdropsUnlocked: Bool {
        stats.lifetimeCoins >= Tuning.airdropUnlockCoins && totalMiners > 0
    }

    /// Seconds between airdrops: Airdrop Radar makes them more frequent.
    public var airdropInterval: ClosedRange<TimeInterval> {
        hasPerk(.airdropRadar) ? Tuning.radarAirdropInterval : Tuning.airdropInterval
    }

    /// How long an airdrop stays on screen.
    public var airdropLifetime: TimeInterval {
        hasPerk(.airdropRadar) ? Tuning.radarAirdropLifetime : Tuning.airdropLifetime
    }

    public var bullRunDuration: TimeInterval {
        hasPerk(.bullMarket) ? Tuning.bullMarketDuration : Tuning.bullRunDuration
    }

    /// What a Bull Run multiplies production by: ×7, and more with Bull Run Booster.
    public var bullRunMultiplier: Double {
        PowerUpID.bullRunBooster.amount(atLevel: powerUpLevel(.bullRunBooster))
    }

    /// How many times as much coin and whale airdrops pay: 1, and more with Airdrop Magnet.
    public var airdropPayMultiplier: Double {
        PowerUpID.airdropMagnet.amount(atLevel: powerUpLevel(.airdropMagnet))
    }

    /// Chance that an airdrop is a whale: Whale Watcher triples it.
    public var whaleChance: Double { Tuning.whaleChance * (hasPerk(.whaleWatcher) ? 3 : 1) }

    // MARK: Side rewards

    public var stepMultiplier: Double {
        let upgradeFactor = orderedUpgrades.reduce(1.0) { result, upgrade in
            if case .steps(let factor) = upgrade.effect { return result * factor }
            return result
        }
        return upgradeFactor * (hasPerk(.marathon) ? 2 : 1)
    }

    public var miniGameMultiplier: Double {
        let upgradeFactor = orderedUpgrades.reduce(1.0) { result, upgrade in
            if case .miniGames(let factor) = upgrade.effect { return result * factor }
            return result
        }
        return upgradeFactor * (hasPerk(.arcadeChampion) ? 1.5 : 1)
    }

    /// Daily quest and streak rewards: Lucky Streak doubles them.
    public var dailyRewardMultiplier: Double { hasPerk(.luckyStreak) ? 2 : 1 }

    /// The share of a sale kept after the market's usual fee, which Market Insider removes. See
    /// `marketSellRate(of:)` for one token's.
    public var marketSellRate: Double { hasPerk(.marketInsider) ? 1 : 1 - Tuning.marketSellFee }

    /// Idle income without temporary boosts.
    public var baseIdleIncome: Double { incomeRates().normal }

    /// Income that sizes step, mini-game and airdrop rewards, so they keep pace with progress.
    /// Boosts are left out so rewards stay predictable, and a floor keeps them worthwhile on day one.
    public var rewardIncome: Double { max(baseIdleIncome, Tuning.minimumRewardIncome) }

    /// Coins paid per step: a slice of idle income times the step boosters, in whole coins, never
    /// under one.
    public var stepValue: Double {
        Self.wholeCoins(max(Tuning.minimumStepValue, Tuning.stepSeconds * rewardIncome) * stepMultiplier, minimum: 1)
    }

    // MARK: Steps

    /// Steps open up after enough taps and the first GPU Rig, so early coins come from tapping and
    /// building. Anyone who has connected steps before keeps them.
    public var areStepsUnlocked: Bool {
        steps.isConnected || steps.startDay != nil || (tapsUntilSteps == 0 && hasStepsMiner)
    }

    /// The miner steps wait for has been bought. A prestige takes the miners back, but no one gets
    /// to one without it, so they count as having had it.
    public var hasStepsMiner: Bool { owned(Tuning.stepsUnlockMiner) > 0 || stats.prestiges > 0 }

    /// Taps still needed before steps unlock.
    public var tapsUntilSteps: Int { max(0, Tuning.stepsUnlockTaps - stats.taps) }
}
