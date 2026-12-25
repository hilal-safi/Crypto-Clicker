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
    public var prestigeBonus: Double { 1 + prestigeGain(prestigePoints) }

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

    public func production(at date: Date) -> Double { baseProduction * boostMultiplier(at: date) }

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

    /// Coins one tap earns with `production` coins per second: the flat part plus a share of
    /// production, rounded to a whole coin and never less than one.
    func tapValue(production: Double) -> Double {
        Self.wholeCoins((tapBase + tapShare * production) * tapPerkMultiplier, minimum: 1)
    }

    public func tapValue(at date: Date) -> Double { tapValue(production: production(at: date)) }

    /// What a tap earns without a boost: what purchases change, for the Shop's purchase popup.
    public var baseTapValue: Double { tapValue(production: baseProduction) }

    /// What an automatic tap is worth, as a share of a tap: Auto Clicker Pro doubles it.
    public var autoTapStrength: Double {
        Tuning.autoTapStrength * (hasPerk(.autoClickerPro) ? 2 : 1)
    }

    /// Coins per second from automatic taps.
    func autoTapIncome(production: Double) -> Double {
        autoTapsPerSecond * autoTapStrength * tapValue(production: production)
    }

    /// Income that arrives without any input: miners plus automatic taps.
    public func idleIncome(at date: Date) -> Double {
        let production = production(at: date)
        return production + autoTapIncome(production: production)
    }

    /// Idle income per second without a boost, and while the current boost (if any) runs.
    var incomeRates: (normal: Double, boosted: Double) {
        let base = baseProduction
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

    // MARK: Offline Mining

    /// Time away that Offline Mining pays for at `level`: 6 minutes for the first (the game starts
    /// with 5, `Tuning.baseAwayTime`), then a minute a level up to 10 minutes, 2 minutes up to 20, 5
    /// minutes up to 6 hours, 15 minutes up to a day, half an hour up to 71 hours and an hour for the
    /// last (`Tuning.offlineMiningStages`).
    public static func offlineCap(level: Int) -> TimeInterval {
        staged(level: level, maxLevel: Tuning.offlineMiningMaxLevel, from: Tuning.baseAwayTime, stages: Tuning.offlineMiningStages)
    }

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

    /// Time away at `level` of the table behind Offline Mining's price curve (and its levels before
    /// version 13), whose first level is two minutes (`Tuning.offlineMiningPriceStages`).
    static func tableCap(level: Int) -> TimeInterval {
        var levels = min(max(0, level), Tuning.offlineMiningTableLevels)
        guard levels > 0 else { return 0 }
        // The free first minute is the base every level builds on.
        var cap: TimeInterval = Tuning.awayThreshold
        for stage in Tuning.offlineMiningPriceStages where levels > 0 {
            let inStage = min(levels, Int(((stage.upTo - cap) / stage.step).rounded()))
            cap += Double(inStage) * stage.step
            levels -= inStage
        }
        return cap
    }

    /// What Offline Mining levels paid for in version 8: the whole table, from two minutes, up to
    /// 165 levels.
    static func version8OfflineCap(level: Int) -> TimeInterval {
        tableCap(level: level)
    }

    /// What Offline Mining levels paid for in version 9: the table from its fourth level, so the
    /// first paid for five minutes.
    static func version9OfflineCap(level: Int) -> TimeInterval {
        let level = min(max(0, level), Tuning.offlineMiningTableLevels - 3)
        return level > 0 ? tableCap(level: level + 3) : 0
    }

    /// What Offline Mining levels paid for in versions 11 and 12: the table from its sixth level, so
    /// the first paid for seven minutes, and half an hour a level from three hours. These are also
    /// the levels of the price curve.
    static func version12OfflineCap(level: Int) -> TimeInterval {
        let level = min(max(0, level), Tuning.offlineMiningCurveLevels)
        return level > 0 ? tableCap(level: level + Tuning.offlineMiningSkippedLevels) : 0
    }

    /// What Offline Mining levels paid for in version 10: the table from its fifth level, so the
    /// first paid for six minutes.
    static func version10OfflineCap(level: Int) -> TimeInterval {
        let level = min(max(0, level), Tuning.offlineMiningTableLevels - 4)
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

    /// What Offline Mining's `level` (the first is 1) costs in the Shop, in whole coins: the levels
    /// up to 6 hours their own prices (`Tuning.offlineMiningOpeningGrowth`), then what the
    /// price curve charges for the limit, for a quarter hour between two of the curve's half hours
    /// midway between them in proportion (see `Tuning.offlineMiningPriceStages`), and for the last
    /// level, an hour, both half hours it joins.
    public static func offlineMiningShopPrice(level: Int) -> Double {
        let level = min(max(1, level), Tuning.offlineMiningMaxLevel)
        if level <= offlineMiningOpeningPrices.count { return offlineMiningOpeningPrices[level - 1] }
        let cap = offlineCap(level: level)
        let curve = offlineMiningCurve
        let joined = curve.filter { $0.cap > offlineCap(level: level - 1) + 1e-6 && $0.cap <= cap + 1e-6 }
        if joined.count > 1 { return joined.map(\.price).reduce(0, +) }
        guard let next = curve.firstIndex(where: { $0.cap >= cap - 1e-6 }) else { return curve.last?.price ?? 0 }
        if next == 0 || abs(curve[next].cap - cap) < 1e-6 { return curve[next].price }
        let from = curve[next - 1], to = curve[next]
        let share = (cap - from.cap) / (to.cap - from.cap)
        return Tuning.whole(from.price * pow(to.price / from.price, share))
    }

    /// The prices of the levels up to 6 hours, worked out once: the first ones', then the 5-minute
    /// curve's from 2 hours.
    static let offlineMiningOpeningPrices: [Double] = {
        var price = Tuning.offlineMiningFirstLevelPrice
        var curve = [price]
        for band in Tuning.offlineMiningOpeningGrowth {
            for _ in band.levels {
                price *= band.factor
                curve.append(Tuning.whole(price))
            }
        }
        // The curve's levels go up 5 minutes at a time from 10, so its 23rd is 2 hours.
        return Tuning.offlineMiningFirstLevelPrices + curve.dropFirst(22)
    }()

    /// The price curve's levels, worked out once: each one's limit and Shop price.
    static let offlineMiningCurve: [(cap: TimeInterval, price: Double)] =
        (1...Tuning.offlineMiningCurveLevels).map { (version12OfflineCap(level: $0), offlineMiningCurveShopPrice(curveLevel: $0)) }

    /// What the price curve's `level` (the first is seven minutes) costs, in whole coins: the price
    /// of the same time away in the table (the opening price, then a steady climb a level up to
    /// three and a half hours (`Tuning.offlineMiningGrowth`), the curve's step to ten hours, then a
    /// step that eases (`Tuning.offlineMiningEasing` and `Tuning.offlineMiningLateEasing`)), less the
    /// discount (`Tuning.offlineMiningDiscounts`) and the cut (`Tuning.offlineMiningPriceCut`).
    static func offlineMiningCurveShopPrice(curveLevel level: Int) -> Double {
        let table = min(max(1, level), Tuning.offlineMiningCurveLevels) + Tuning.offlineMiningSkippedLevels
        return Tuning.whole(offlineMiningFullPrices[table - 1] * offlineMiningDiscount(level: table) * Tuning.offlineMiningPriceCut)
    }

    /// Every table level's price before the discount, worked out once.
    static let offlineMiningFullPrices: [Double] = {
        let opening = Tuning.offlineMiningOpeningPrices
        let late = Tuning.offlineMiningLateEasing
        let maxLevel = Tuning.offlineMiningTableLevels
        var prices = opening
        for level in (opening.count + 1)..<late.levels.lowerBound {
            prices.append(prices[level - 2] * offlineMiningStep(level: level))
        }
        // From the late easing on, the step (in logs) falls in a straight line from where the early
        // easing would take it to a steady step, which then holds to the last level; the steady step
        // is the one that makes the last level cost `lastPrice` in the Shop.
        let start = log(earlyEasingStep(level: late.levels.lowerBound))
        let easing = Double(late.levels.count)
        let steady = Double(maxLevel - late.levels.upperBound)
        let climb = log(late.lastPrice / offlineMiningDiscount(level: maxLevel) / prices[prices.count - 1])
        let end = (climb - easing * start / 2) / (easing / 2 + steady)
        for level in late.levels.lowerBound...maxLevel {
            let step = level <= late.levels.upperBound
                ? start + (end - start) * Double(level - late.levels.lowerBound) / (easing - 1)
                : end
            prices.append(prices[level - 2] * exp(step))
        }
        return prices
    }()

    /// How many times the level before `level` costs (before the discount), up to the late easing.
    static func offlineMiningStep(level: Int) -> Double {
        if let band = Tuning.offlineMiningGrowth.first(where: { $0.levels.contains(level) }) { return band.factor }
        if Tuning.offlineMiningEasing.levels.contains(level) { return earlyEasingStep(level: level) }
        return offlineMiningListPrice(level: level) / offlineMiningListPrice(level: level - 1)
    }

    /// The early easing's step at `level` (carried on past its last level).
    static func earlyEasingStep(level: Int) -> Double {
        let easing = Tuning.offlineMiningEasing
        return easing.from - easing.perLevel * Double(level - easing.levels.lowerBound)
    }

    /// The share of the price the Shop charges at `level` (`Tuning.offlineMiningDiscounts`).
    static func offlineMiningDiscount(level: Int) -> Double {
        Tuning.offlineMiningDiscounts.first { $0.levels.contains(level) }?.factor ?? 1
    }

    /// List price of Offline Mining's `level` on the curve, read off `Tuning.offlineMiningPrices` by
    /// the limit it reaches, with its premium. The Shop uses it from three and a half hours on.
    static func offlineMiningListPrice(level: Int) -> Double {
        let level = min(max(1, level), Tuning.offlineMiningTableLevels)
        // Each level at least a step above the one before (see `Tuning.offlineMiningMinimumStep`).
        var price = 0.0
        for step in 1...level {
            price = max(offlineMiningCurvePrice(level: step) * offlineMiningPremium(level: step),
                        price * Tuning.offlineMiningMinimumStep)
        }
        return price
    }

    /// The price curve at a level's cap: log-interpolated between `Tuning.offlineMiningPrices`.
    static func offlineMiningCurvePrice(level: Int) -> Double {
        let hours = tableCap(level: level) / 3_600
        let prices = Tuning.offlineMiningPrices
        guard let next = prices.firstIndex(where: { $0.hours >= hours }) else { return prices.last?.price ?? 0 }
        guard next > 0 else { return prices[next].price }
        let from = prices[next - 1], to = prices[next]
        return from.price * pow(to.price / from.price, (hours - from.hours) / (to.hours - from.hours))
    }

    /// How much more than the curve a level costs (see `Tuning.offlineMiningPremiums`).
    static func offlineMiningPremium(level: Int) -> Double {
        Tuning.offlineMiningPremiums.first { $0.levels.contains(level) }?.factor ?? 1
    }

    /// How long miners keep earning while the app is closed: nothing until Offline Mining is bought.
    public var offlineCap: TimeInterval { Self.offlineCap(level: offlineMiningLevel) }

    /// The most time away one absence pays: the Offline Mining limit, but never less than the six
    /// minutes the game starts with.
    public var timeAwayLimit: TimeInterval { max(offlineCap, Tuning.baseAwayTime) }

    /// The share of the income that time away pays, from 0.05 up to 1: 5%, and 1% more for
    /// each level of Offline Efficiency.
    public var offlineEfficiency: Double {
        Tuning.offlineEfficiencyPercent(level: powerUpLevel(.offlineEfficiency)) / 100
    }

    /// The seconds of full-rate income that `away` seconds pay now (see `Tuning.awayPaidSeconds`).
    public func paidAwaySeconds(_ away: TimeInterval) -> TimeInterval {
        Tuning.awayPaidSeconds(away, efficiency: offlineEfficiency)
    }

    /// Price of the next Offline Mining level, or `nil` once it is at the maximum. Its own curve
    /// sets it, with the pace but not the Shop's premium.
    public var offlineMiningPrice: Double? {
        guard offlineMiningLevel < Tuning.offlineMiningMaxLevel else { return nil }
        return Self.wholePrice(Self.offlineMiningShopPrice(level: offlineMiningLevel + 1) * difficulty.costMultiplier)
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

    /// Share of a sale kept by the market: Market Insider removes the fee.
    public var marketSellRate: Double { hasPerk(.marketInsider) ? 1 : 1 - Tuning.marketSellFee }

    /// Idle income without temporary boosts.
    public var baseIdleIncome: Double { incomeRates.normal }

    /// Income that sizes step, mini-game and airdrop rewards, so they keep pace with progress.
    /// Boosts are left out so rewards stay predictable, and a floor keeps them worthwhile on day one.
    public var rewardIncome: Double { max(baseIdleIncome, Tuning.minimumRewardIncome) }

    /// Coins paid per step: a slice of idle income times the step boosters, in whole coins, never
    /// under one.
    public var stepValue: Double {
        Self.wholeCoins(max(Tuning.minimumStepValue, Tuning.stepSeconds * rewardIncome) * stepMultiplier, minimum: 1)
    }

    // MARK: Steps

    /// Steps open up after enough taps, so early coins come from tapping and building.
    /// Anyone who has connected steps before keeps them.
    public var areStepsUnlocked: Bool {
        steps.isConnected || steps.startDay != nil || stats.taps >= Tuning.stepsUnlockTaps
    }

    /// Taps still needed before steps unlock.
    public var tapsUntilSteps: Int { max(0, Tuning.stepsUnlockTaps - stats.taps) }
}
