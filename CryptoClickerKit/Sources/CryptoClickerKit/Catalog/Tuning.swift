import Foundation

/// Every balance number in one place. Tuned with simulated players (see `PacingTests`, whose
/// expectations these numbers come from):
///
/// - Someone who keeps playing (three taps a second) buys the first GPU Rig in about ten minutes,
///   the first Server in about half an hour and a Data Center in under two hours.
/// - Casual play (four ten-minute visits a day, catching most airdrops, claiming the dailies and
///   playing some arcade with its reward bonuses) reaches the Data Center in under two days, the
///   first prestige point in about four and the tenth miner in under six; the Shop suggests the
///   first prestige at about six days, then about seven by three weeks, ten by the end of the
///   fourth and seventeen in the tenth, when the Infinity Engine arrives (`lateMinerPrestiges`).
///   Perks keep arriving until about the third week.
/// - A light player (two five-minute looks a day, no arcade) still moves: the first four tiers in
///   two days, the Data Center in about a week, a first prestige point at about three weeks and a
///   first prestige at about five.
/// - Steps pay little in the first days and a lot late in a run: walking 2,500 or 5,000 steps a
///   day pays about a quarter of three weeks' coins, 10,000 steps about half, and the first
///   prestige still comes at about eight days.
/// - A minute of skilled arcade play pays about four minutes of income before its reward bonuses,
///   level with what 21 Million pays at its cap, and the other casino games pay a little less
///   (`ArcadeBalanceTests`, `CasinoReturnTests`). The Bonus Rewards and Arcade Champion multiply
///   it up to 15.75 times, so an average player's minute then pays about half what a minute of
///   tapping at the top combo does.
///
/// Prices in the catalogs are list prices: `scaledPrice` sets the pace. Coin amounts here are whole
/// numbers; only rates may be fractional.
public enum Tuning {
    // MARK: Miners
    /// Each additional unit of a miner costs this much more than the previous one.
    public static let costGrowth = 1.15
    /// Owning this many of one miner doubles that miner's output (once per milestone): every 25 up
    /// to 250, every 50 up to 1,000, then every 100 up to 5,000. The steps widen so late-game
    /// counts don't compound past what the prices were tuned for.
    public static let milestones = Array(stride(from: 25, through: 250, by: 25))
        + Array(stride(from: 300, through: 1_000, by: 50))
        + Array(stride(from: 1_100, through: 5_000, by: 100))
    public static let milestoneMultiplier = 2.0

    // MARK: Legacy
    /// Older miners share in newer hardware: a miner earns this many times as much for each tier at
    /// least `legacyTierGap` above it that has `legacyUnits` or more units, counting up to
    /// `legacyMaxTiers` of them. Nothing changes until the late game, when the newer tiers reach a
    /// hundred; then the oldest earn up to ×5⁹ (1,953,125) and go from a billionth of production to
    /// a few percent of it, while the newest tiers earn most of it. Counting all sixteen tiers above
    /// the Chromebook (×5¹⁶) made the four oldest tiers 90% of late production. Late-game prices are
    /// a little higher to match (see `shopPremium`).
    public static let legacyMultiplier = 5.0
    public static let legacyTierGap = 4
    public static let legacyUnits = 100
    /// Legacy counts up to this many tiers, ×5⁹ at most.
    public static let legacyMaxTiers = 9

    // MARK: Late miners
    /// Prestiges before the Star Forge, the Black Hole Rig, the Multiverse Miner, the Dark Matter
    /// Drill, the Quasar Engine, the Time Crystal Array and the Infinity Engine appear. A simulated
    /// casual player reaches them about days 14, 20, 26, 29, 42, 56 and 68: each earns about twelve
    /// times the tier before and keeps production growing until the next, so the late game keeps
    /// prestiging every few days to a week and a half (see `PacingTests`).
    public static let lateMinerPrestiges = [4, 7, 10, 11, 13, 15, 17]

    /// Prestiges before Airdrop Magnet and Bull Run Booster appear in the Shop.
    public static let latePowerUpPrestiges = [2, 3]
    /// Prestiges before Satoshi's Touch, the Geothermal Plant, the Dyson Swarm, Proof of Stride and
    /// the Black Hole Engine appear in the Shop.
    public static let lateUpgradePrestiges = [1, 2, 3, 2, 3]

    // MARK: Prices
    /// Every miner from the Server up (the ones the first half hour doesn't reach) costs this much
    /// more than its Shop price, and its Mk upgrades with it, as they're priced off the miner...
    public static let minerPriceRaise = 1.1
    /// ...and every upgrade this much more, so with Mk upgrades tripling a miner the first prestige
    /// still comes on about the sixth day (a casual player's, walking or not; see `PacingTests`).
    public static let upgradePriceRaise = 1.25

    // MARK: Miner output
    /// Every miner from the Server up mines this much more than its listed rate: 10% back for the
    /// slower climb past a million coins (Offline Mining, Offline Efficiency and the dearer upgrades
    /// around there), and more again since automatic taps came down from a quarter of a tap to 7%
    /// and two a second (and Upgraded Clicker from 15% to 10%): a simulated casual player
    /// prestiges for the 1st, 5th, 10th and 16th time about days 6, 15.6, 28.4 and 56. The first
    /// three tiers, before the climb slows, are as they were.
    public static let minerRateBoost = 1.68

    // MARK: Miner Mk upgrades
    /// Owning this many of a miner reveals its next Mk upgrade (Mk II to Mk X)...
    public static let minerUpgradeThresholds = [20, 50, 80, 100, 150, 200, 300, 400, 500]
    /// ...which multiplies that miner's output by this much (it doubled it before version 13)...
    public static let minerUpgradeMultiplier = 3.0
    /// ...and costs about this many units of the miner at the count that reveals it.
    public static let minerUpgradeUnits = 10.0

    // MARK: Tapping
    /// An automatic tap earns this share of a tap's value, so tapping yourself stays the best way to
    /// mine while the app is open: late in the game a tap is worth more than a second of
    /// production. Auto Clicker Pro doubles it. With every tapping upgrade, Strong Fingers and Auto
    /// Clicker Pro, the 2 automatic taps a second make about 32% of the income (a fifth before Auto
    /// Clicker Pro). At a quarter of a tap they made 63% of it, more than every miner together.
    public static let autoTapStrength = 0.07
    /// A tap within this long of the previous one keeps a combo going.
    public static let comboWindow: TimeInterval = 0.6
    /// A combo climbs by this much (+0.1)...
    public static let comboStep = 0.1
    /// ...every this many quick taps in a row (on average: 4.4 means 4 or 5), so ×2 takes 44 taps
    /// after the first. Quick Combos and Combo Master make each step come sooner.
    public static let comboTapsPerStep = 4.4
    /// The biggest combo multiplier without power-ups...
    public static let comboMaxMultiplier = 2.0
    /// ...and with every level of Combo Booster, the most it can be.
    public static let comboTopMultiplier = 15.0
    /// Combo Master's combos reach at least this.
    public static let comboMasterMultiplier = 3.0

    // MARK: Combo power-ups
    /// Combo Booster's first six levels raise the biggest combo by half a step each (×2 to ×5)...
    public static let comboBoosterLevels = 6
    public static let comboBoosterStep = 0.5
    /// ...and its next ten (the first five were Combo Overdrive's, before the two were one) by a
    /// whole step, to ×15.
    public static let comboBoosterTopLevels = 10
    public static let comboBoosterTopStep = 1.0
    /// Each Quick Combos level makes combos build this much faster (0.5 is 50%): six levels, then
    /// four dearer ones, to 6 times as fast.
    public static let quickComboStep = 0.5
    public static let quickCombosLevels = 6
    public static let quickCombosTopLevels = 4
    /// Each Combo Keeper level gives this many more seconds between taps before a combo ends: eight
    /// levels, then four dearer ones, take `comboWindow` from 0.6s to 3s.
    public static let comboKeeperStep: TimeInterval = 0.2
    public static let comboKeeperLevels = 8
    public static let comboKeeperTopLevels = 4
    /// First-level list prices, and how much dearer each level is than the one before. Someone who
    /// keeps playing gets the first Combo Booster in under an hour and Quick Combos within the first
    /// hour and a half; both reach their sixth levels around the first prestige, and Combo
    /// Booster's last ten over the runs after it (each prestige halves the levels until HODL
    /// keeps them), from 10 billion (list) and ten times dearer each.
    public static let comboBoosterBaseCost = 40_000.0
    public static let comboBoosterCostGrowth = 8.0
    public static let comboBoosterTopBaseCost = 1e10
    public static let comboBoosterTopCostGrowth = 10.0
    public static let quickCombosBaseCost = 100_000.0
    public static let quickCombosCostGrowth = 10.0
    /// The late levels of Quick Combos and Combo Keeper (and Combo Booster's past ×10) are for the
    /// runs after the first prestiges: from about 1.4 trillion and 14 trillion, a hundred times
    /// dearer each (Combo Booster's ten times), to about 1.3 and 13 quintillion in the Shop (Combo
    /// Booster's last 13 quintillion too).
    public static let quickCombosTopBaseCost = 1e12
    public static let quickCombosTopCostGrowth = 100.0
    public static let comboKeeperTopBaseCost = 1e13
    public static let comboKeeperTopCostGrowth = 100.0
    /// Combo Keeper helps those who tap a little slower; its first level comes in the first hour or
    /// two, its last around the first prestige.
    public static let comboKeeperBaseCost = 75_000.0
    public static let comboKeeperCostGrowth = 10.0

    // MARK: Late power-ups
    /// Airdrop Magnet: each level makes coin and whale airdrops pay this much more (0.2 is 20%), to
    /// twice as much at the fifth. Its Shop prices, on Normal.
    public static let airdropMagnetStep = 0.2
    public static let airdropMagnetPrices: [Double] = [2e12, 25e12, 300e12, 4e15, 50e15]
    /// Bull Run Booster: each level adds this to a Bull Run's multiplier (×7), to ×12 at the fifth.
    /// Its Shop prices, on Normal: the last is the dearest power-up level, a quintillion.
    public static let bullRunBoosterStep = 1.0
    public static let bullRunBoosterPrices: [Double] = [25e12, 400e12, 6e15, 80e15, 1e18]

    // MARK: Time
    /// Gaps shorter than this count as live play and are paid in full (ticks, a quick app switch).
    /// Longer gaps are time away: paid up to the Offline Mining limit, with a report, at the share
    /// of the income that Offline Efficiency sets. Even without Offline Mining the first five
    /// minutes (`baseAwayTime`) are paid (at that share).
    public static let awayThreshold: TimeInterval = 60
    /// How long time away is paid from the start of the game, before any Offline Mining: five
    /// minutes (at the share of the income that Offline Efficiency sets, 5% to begin with).
    public static let baseAwayTime: TimeInterval = 5 * 60

    // MARK: Offline Mining
    /// Without Offline Mining, time away pays for `baseAwayTime` (five minutes). Each level adds
    /// `step` more until the limit reaches `upTo`, then the next stage's: a minute a level to 10
    /// minutes, 2 minutes to 20, 5 minutes to 6 hours, 15 minutes to a day, half an hour to 71
    /// hours, and the last level an hour, to three days.
    public static let offlineMiningStages: [(upTo: TimeInterval, step: TimeInterval)] = [
        (10 * 60, 60), (20 * 60, 2 * 60), (6 * 3_600, 5 * 60), (24 * 3_600, 15 * 60), (71 * 3_600, 30 * 60),
        (72 * 3_600, 3_600),
    ]
    /// The level that reaches three days: 5 + 5 + 68 + 72 + 94 + 1.
    public static let offlineMiningMaxLevel = 245

    /// The levels up to 1 hour 55 minutes cost these. Reaching 20 minutes takes 310,500 coins in
    /// all, 30 minutes 470,500 and an hour about 3.5 million; the second hour then climbs gently
    /// (about 3% a level) to meet the curve below...
    public static let offlineMiningFirstLevelPrices: [Double] = [
        3_000, 15_000, 18_000, 22_500, 30_000, // 6 to 10 minutes
        33_000, 36_000, 42_000, 51_000, 60_000, // 12 to 20 minutes
        73_000, 87_000, 140_000, 230_000, 360_000, 540_000, 770_000, 974_000, // 25 minutes to an hour
        1e6, 1.03e6, 1.06e6, 1.09e6, 1.12e6, 1.15e6, 1.18e6, 1.21e6, 1.25e6, 1.29e6, 1.33e6,
    ]
    /// ...which the 5-minute levels from 2 to 6 hours follow. It starts from this at 10 minutes (its
    /// levels under 2 hours aren't sold)...
    public static let offlineMiningFirstLevelPrice = 20_000.0
    /// ...each level a steady step more than the one before: 40% up to an hour, 7.5% up to 3 hours
    /// and 13.3% up to 6 hours. So 2 hours costs about 1.4 million, reaching 3 hours about 45
    /// million, and the last 5-minute level a third of the quarter hour after it, the same price a
    /// minute.
    public static let offlineMiningOpeningGrowth: [(levels: ClosedRange<Int>, factor: Double)] = [
        (2...11, 1.4), (12...35, 1.075), (36...71, 1.133),
    ]

    // The price curve, for the quarter and half hours from 6 hours on. Offline Mining's prices are
    // read off the curve its levels had when they went up half an hour at a time from 3 hours
    // (before version 2.0's second update): a level costs what the curve charged for its limit, and
    // a quarter hour between two of the curve's half hours costs midway between them (in
    // proportion). The curve's own table, below, is listed by its levels.

    /// The curve's table: from a minute (`awayThreshold`), a minute a level to 10 minutes, 5 minutes
    /// to an hour, 15 minutes to 3 hours, then half an hour up to three days.
    public static let offlineMiningPriceStages: [(upTo: TimeInterval, step: TimeInterval)] = [
        (10 * 60, 60), (3_600, 5 * 60), (3 * 3_600, 15 * 60), (72 * 3_600, 30 * 60),
    ]
    /// Levels in that table, which the prices below are listed by: 9 + 10 + 8 + 138.
    static let offlineMiningTableLevels = 165
    /// The table's first five levels (2 to 6 minutes) were never for sale: the game started with six
    /// minutes then, so the curve's first level for sale is the table's sixth, seven minutes away.
    public static let offlineMiningSkippedLevels = 5
    /// The levels of the curve for sale (its own first is seven minutes, the Shop's first).
    static let offlineMiningCurveLevels = offlineMiningTableLevels - offlineMiningSkippedLevels
    /// What the Shop charges for each Offline Mining level, as a share of the table's price: 10% off.
    public static let offlineMiningPriceCut = 0.9
    /// List prices (before the pace) of the levels that reach each limit, in hours; the levels in
    /// between grow evenly from one to the next. The first level (two minutes) costs 3,500 coins at
    /// the opening's pace, to keep time away from coming too cheaply. Then prices climb steeply
    /// while early income does (ten hours takes about the first week) and more gently after, so a
    /// whole day takes over two weeks and three days about two months: time away is paid at the
    /// full rate, so it must be earned.
    public static let offlineMiningPrices: [(hours: Double, price: Double)] = [
        (2.0 / 60, 1_702.64), (1, 8e4), (10, 1.3e11), (24, 1e16), (72, 1e23),
    ]
    /// What the table's first level costs: 3,500 coins (the Shop starts at the table's sixth)...
    public static let offlineMiningOpeningPrices: [Double] = [3_500]
    /// ...then each level up to three and a half hours costs a steady step more than the one
    /// before: 40% more a level up to 15 minutes (level 10) and 35% more a level up to three and a
    /// half hours (level 28). After that each level keeps the step `offlineMiningPrices` takes
    /// from the one before, carried on from level 28's price. (Every level number in these notes
    /// counts the table's, five more than the Shop's.)
    public static let offlineMiningGrowth: [(levels: ClosedRange<Int>, factor: Double)] = [
        (2...10, 1.4), (11...28, 1.35),
    ]
    /// From ten and a half hours (level 42) to fourteen and a half (level 50) the step from one level
    /// to the next eases from 45% down by 0.71 points a level (to about 39%).
    public static let offlineMiningEasing: (levels: ClosedRange<Int>, from: Double, perLevel: Double) = (42...50, 1.45, 0.27 / 38)
    /// From level 51 the step keeps easing, evenly (in proportion), until level 105 (two days and
    /// two hours), then holds to the last level. Where it lands is set by what the last level costs
    /// in the Shop (three days, level 165): about 18% a level.
    public static let offlineMiningLateEasing: (levels: ClosedRange<Int>, lastPrice: Double) = (51...105, 2e23)
    /// What the Shop takes off the price from four and a half hours on: 15% for levels 31 to 50, 10%
    /// for levels 51 to 80 and 5% after.
    public static let offlineMiningDiscounts: [(levels: ClosedRange<Int>, factor: Double)] = [
        (31...50, 0.85), (51...80, 0.9), (81...offlineMiningTableLevels, 0.95),
    ]
    /// How much more than the curve the half-hour levels cost: 20% for levels 28 to 30 and 10% for
    /// the rest. A level never costs less than `offlineMiningMinimumStep` times the one before.
    public static let offlineMiningPremiums: [(levels: ClosedRange<Int>, factor: Double)] = [
        (28...30, 1.2),
        (31...offlineMiningTableLevels, 1.1),
    ]
    public static let offlineMiningMinimumStep = 1.02

    // MARK: Offline Efficiency
    /// Time away pays this share of the income, in percent (a gap shorter than `awayThreshold`
    /// is live play and pays in full)...
    public static let offlineEfficiencyBasePercent = 5.0
    /// ...and each level of the Offline Efficiency power-up adds this many points, up to all of it
    /// at the 95th.
    public static let offlineEfficiencyStepPercent = 1.0
    /// The Shop's price for each level of Offline Efficiency, in coins, from 15,000 for the first (6%
    /// of the income) to 1.7 quintillion for the 95th (all of it). Reaching 10% takes 190,200 coins
    /// in all, 20% about 4.8 million and 30% about 78 million. From 33% to 65% each level costs half
    /// what the same level of Offline Mining did when its first levels added a minute each, rounded
    /// to two figures; after that each level's step grows a little, from about 1.2 times the one
    /// before to 1.9 at the last, so the last levels last into the late game. These are the Shop's
    /// prices: the pace and the Shop's premium don't apply.
    public static let offlineEfficiencyPrices: [Double] = [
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

    /// What share of the income time away pays at `level` of Offline Efficiency, in percent: 5,
    /// 6, 7... 100.
    public static func offlineEfficiencyPercent(level: Int) -> Double {
        min(100, offlineEfficiencyBasePercent + Double(max(0, level)) * offlineEfficiencyStepPercent)
    }

    /// The seconds of income at the full rate that `away` seconds pay: all of them for a gap
    /// shorter than `awayThreshold` (the app was only out of sight, and is paid live), and
    /// `efficiency` (0 to 1) of them for time away.
    public static func awayPaidSeconds(_ away: TimeInterval, efficiency: Double) -> TimeInterval {
        let away = max(0, away)
        return away < awayThreshold ? away : away * min(max(0, efficiency), 1)
    }

    // MARK: Steps
    /// Lifetime taps needed before steps can be connected, so early coins come from playing.
    public static let stepsUnlockTaps = 2_000
    /// One step is worth this many seconds of idle income (before step boosters): little in the
    /// first days, so walking can't race the opening, and much more with the later boosters...
    public static let stepSeconds = 0.05
    /// ...and never less than this many coins.
    public static let minimumStepValue = 1.0
    /// The first day's steps, paid the day after, pay this many coins each, whatever the step
    /// value and boosters, so they can't jump-start the second day (like the first day's quests at
    /// half pay).
    public static let firstDayStepCoins = 1.0
    /// Income used for step and mini-game rewards never drops below this, so they matter on day one.
    public static let minimumRewardIncome = 1.0
    /// Days of HealthKit history checked on each sync, including today.
    public static let stepWindowDays = 7
    /// Steps walked since the last sync are paid quietly; a toast says so from this many.
    public static let stepsToastMinimum = 100

    // MARK: Pace
    /// Every price is its list price times this: about double for everything under 5,000 coins,
    /// easing to about 52% more from a million coins up, so the opening is the slowest part.
    /// Raising every price is the same as slowing all income. (Four rounds of slowing: 15% early and
    /// 10% overall, then 25% and 15% more, then 10% and 20%, then 20% more on the opening only.)
    public static func priceScale(forListPrice price: Double) -> Double {
        let early = 1.15 * 1.25 * 1.1 * 1.2, late = 1.10 * 1.15 * 1.2, start = 5_000.0, end = 1e6
        guard price.isFinite, price > start else { return early }
        guard price < end else { return late }
        return early + (late - early) * log10(price / start) / log10(end / start)
    }

    /// A list price with the pace applied, in whole coins (rounded up).
    public static func scaledPrice(_ listPrice: Double) -> Double {
        whole(listPrice * priceScale(forListPrice: listPrice))
    }

    /// What the Shop's miners, upgrades and combo power-ups cost on top of the pace: 10% more
    /// across the board, and 20% for everything listed under 5,000 coins (the Chromebook, the
    /// Desktop, the GPU Rig, the first tapping upgrades), tapering to 10% by 10 million (the Server
    /// and the first Combo Booster about 17% more, the Data Center about 13%, the Mine Center and
    /// beyond 10%), so the opening stretches out most. The late game, which Legacy speeds up, costs
    /// 5% more on top (from the Robot Assistant's list price of 180 million) and the very late game
    /// 10% (from the Lunar Base's 16 trillion), each easing in over the price tenfold below it. Mk
    /// upgrades follow their miner's price.
    public static func shopPremium(forListPrice price: Double) -> Double {
        let base = 0.1, opening = 0.1, start = 5_000.0, end = 1e7
        guard price.isFinite, price > start else { return 1 + base + opening }
        guard price < end else {
            let late = 1 + 0.05 * ramp(price, from: 1e7, to: 1e8) + 0.05 * ramp(price, from: 1e12, to: 1e13)
            return (1 + base) * late
        }
        return 1 + base + opening * (1 - log10(price / start) / log10(end / start))
    }

    /// 0 at `from`, 1 at `to` and beyond, evenly in between on a log scale.
    private static func ramp(_ price: Double, from low: Double, to high: Double) -> Double {
        min(max(log10(price / low) / log10(high / low), 0), 1)
    }

    /// A Shop price: the list price with the pace and the Shop's premium, in whole coins, then
    /// `adjustment` for an item tuned on its own (the Server 20% dearer, the combo power-ups 10%
    /// cheaper), so the change is exactly that share of what the Shop showed.
    public static func shopPrice(_ listPrice: Double, adjustedBy adjustment: Double = 1) -> Double {
        whole(listPrice * priceScale(forListPrice: listPrice) * shopPremium(forListPrice: listPrice) * adjustment)
    }

    /// Rounds a price up to a whole coin, ignoring floating-point noise either side of a whole
    /// number (which grows with the price: 96,430,950,000.00002 is 96,430,950,000).
    static func whole(_ price: Double) -> Double {
        guard price.isFinite, price < 0x1p52 else { return price } // Larger doubles are already whole.
        let nearest = price.rounded()
        let isNoise = abs(price - nearest) <= max(1e-6, price * 1e-14)
        return max(0, isNoise ? nearest : price.rounded(.up))
    }

    // MARK: Prestige
    /// Lifetime coins needed for the first point of prestige potential: 15 billion. Potential grows
    /// with the cube root of lifetime coins, so each prestige takes longer than the one before.
    public static let prestigeScale = 1.5e10
    /// The scale each older save version counted potential against, so loading one carries its
    /// prestige progress over (see `GameState.init(from:)`).
    static func prestigeScale(savedBy version: Int) -> Double {
        switch version {
        case ..<3: 1e10
        case 3: 1.1e10
        case 4: 1.265e10
        default: prestigeScale
        }
    }
    /// Production added by each of the first `prestigeFullPoints` prestige points ever earned,
    /// spent on perks or not...
    public static let productionPerPrestigePoint = 0.05
    /// ...after which the bonus grows with the square root of the points: 50 points add 250%, 200
    /// add 500% and 5,000 add 2,500%. With every point adding 5%, Mk upgrades tripling a miner made
    /// each run so much faster than the last that the second week raced from hundreds of points to
    /// millions in a few days and then had nothing left to reach; this spreads the prestiges, the
    /// perks and the last miners over about five weeks.
    public static let prestigeFullPoints = 50.0

    /// The production bonus `points` add, as a share (2.5 is +250%).
    public static func prestigeGain(points: Double) -> Double {
        let points = max(0, points)
        guard points > prestigeFullPoints else { return points * productionPerPrestigePoint }
        return prestigeFullPoints * productionPerPrestigePoint * (points / prestigeFullPoints).squareRoot()
    }
    /// Prestige points stop counting here. Far beyond reach in play, and small enough for `Int`
    /// on Apple Watch, where `Int` is 32 bits.
    public static let maxPrestigePoints = 1_000_000_000
    /// Finished runs the run history keeps: the latest, about 30 KB of save at most.
    public static let runHistoryLimit = 200
    /// A run finished within this counts towards the Speedrunner achievement.
    public static let quickRunDuration: TimeInterval = 2 * 86_400
    /// How much faster a prestige's points must make production before the Shop suggests it, by
    /// prestiges done (the last holds from there on): half as fast again for the first, nearly
    /// twice as fast for the next seven, then a little less each time from the 9th to the 13th,
    /// down to 25% faster from the 14th. Each later point counts for less (the square root), so
    /// keeping ×1.85 would leave weeks between late prestiges; stepping down instead of dropping
    /// at once keeps the gaps between them even.
    public static let prestigeSpeedUps = [1.5, 1.85, 1.85, 1.85, 1.85, 1.85, 1.85, 1.85, 1.75, 1.65, 1.55, 1.45, 1.35, 1.25]
    /// What the Head Start perk gives at the start of every run, and Bigger Head Start and Flying
    /// Start instead.
    public static let headStartMiners: [MinerID: Int] = [.chromebook: 10, .desktop: 10, .gpuRig: 5]
    public static let biggerHeadStartMiners: [MinerID: Int] = [.chromebook: 25, .desktop: 25, .gpuRig: 20, .server: 10, .dataCenter: 5]
    public static let flyingStartMiners: [MinerID: Int] = [.chromebook: 50, .desktop: 50, .gpuRig: 50, .server: 50, .dataCenter: 50,
                                                           .mineCenter: 25, .robotAssistant: 25]
    /// What a prestige leaves of the power-ups, unless HODL keeps them all: Offline Mining goes back
    /// to 20 minutes and Offline Efficiency to 20%, and every other power-up to half its level
    /// (rounded up).
    public static let prestigeOfflineMining: TimeInterval = 20 * 60
    public static let prestigeOfflineEfficiencyPercent = 20.0
    public static let productionPerAchievementTier = 0.01

    // MARK: Airdrops
    /// Airdrops start once this many coins have been mined in all, so a lucky one in the first
    /// minutes can't rush the opening.
    public static let airdropUnlockCoins = 50_000.0
    public static let airdropInterval: ClosedRange<TimeInterval> = 180...360
    public static let airdropLifetime: TimeInterval = 20
    /// With the Airdrop Radar perk.
    public static let radarAirdropInterval: ClosedRange<TimeInterval> = 120...240
    public static let radarAirdropLifetime: TimeInterval = 30
    public static let bullRunChance = 0.3
    public static let bullRunMultiplier = 7.0
    public static let bullRunDuration: TimeInterval = 60

    // MARK: Starter milestones
    /// What the opening's first steps pay when claimed on the Goals page, in seconds of income like
    /// the daily rewards, and about 30% of what those pay: the first login reward is 300 seconds
    /// and the day's three quests 600, 1,200 and 1,800, so 90, 180, 360 and 540 seconds here, and a
    /// 20-second Bull Run against the 60 seconds the daily one gives.
    public static let starterChromebookSeconds = 90.0
    public static let starterThreeMinersSeconds = 180.0
    public static let starterUpgradeSeconds = 360.0
    public static let starterGamePlayedSeconds = 540.0
    public static let starterGameBullRun: TimeInterval = 20
    /// A starter reward grows with the income until it's claimed, up to this many times what it pays
    /// at the income floor (the first Chromebook: 90 coins, at most 900), so a late claim or a big
    /// income doesn't turn a small reward into a big one.
    public static let starterRewardCapMultiple = 10.0

    // MARK: Goals
    /// What each of the other goals pays when it's reached, by itself, in seconds of income: far
    /// less than the starter milestones' 90 to 540. The first of a miner tier each run, a miner
    /// milestone (25, 50, 75 owned...), an upgrade, a game unlocked, an achievement star and a new
    /// Arcade Rank.
    public static let goalSeconds = 20.0
    /// With the Bull Market perk.
    public static let bullMarketDuration: TimeInterval = 120
    /// An ordinary coin airdrop pays this share of the balance, up to this many seconds of income
    /// (and at least `airdropMinimumSeconds`).
    public static let airdropBankShare = 0.15
    public static let airdropIncomeSeconds = 900.0
    public static let airdropMinimumSeconds = 30.0
    /// A rare whale airdrop pays this many seconds of income, but never more than the coins mined
    /// so far in the run (see `GameState.whaleAmount`).
    public static let whaleChance = 0.05
    public static let whaleIncomeSeconds = 3_600.0

    // MARK: Daily
    /// Quests issued each day.
    public static let questsPerDay = 3
    /// Daily coin rewards grow with income, but only so far: a quest, the challenge and the week's
    /// bonus pay at most this many times what they were worth when the day's quests were issued...
    public static let dailyRewardDayCap = 3.0
    /// ...and a reward waiting to be claimed (a finished quest, or the daily reward, which waits
    /// from the start of the day) at most this many times what it was worth when it became ready.
    /// So finishing early, then buying power-ups or banking time away before claiming, can't
    /// multiply it.
    public static let dailyRewardClaimCap = 2.0
    /// The login streak's rewards repeat after this many days.
    public static let streakCycle = 7
    /// The first two days of dailies (the game's second and third days) pay these shares of the
    /// usual rewards, so the start of the game doesn't race: the login reward (the very first
    /// streak day 1 and day 2), the quests, the daily challenge and the arcade's weekly variety goal
    /// (which takes the first share on the game's first day too). From then on, everything pays in
    /// full, even after a streak breaks.
    public static let earlyDailyShares = [0.6, 0.8]
    /// Income history for the Statistics chart: a sample every minute while the game is open, so
    /// the chart has a shape from the first minutes of a game...
    public static let incomeSampleInterval: TimeInterval = 60
    /// ...thinned as they age to one per five minutes after an hour, one per half hour after a day,
    /// one per six hours after a week and one a day after a month (keeping each period's highest),
    /// so the chart covers an hour in minutes and all time in days...
    public static let incomeHistoryTiers: [(age: TimeInterval, bucket: TimeInterval)] = [
        (3_600, 5 * 60), (86_400, 30 * 60), (7 * 86_400, 6 * 3_600), (30 * 86_400, 86_400),
    ]
    /// ...and at most this many in all: about five years of days.
    public static let maxIncomeSamples = 2_000

    // MARK: Market
    /// Token prices move every five minutes...
    public static let marketTick: TimeInterval = 5 * 60
    /// ...between these factors of a token's list price.
    public static let marketPriceRange: ClosedRange<Double> = 0.7...1.4
    /// Volatile tokens (SafeMoon, Shiba Inu, Dogecoin) range further: from half to 1.8 times.
    public static let volatilePriceRange: ClosedRange<Double> = 0.5...1.8
    /// A stablecoin (Tether) holds within 2% of its peg.
    public static let stablePriceRange: ClosedRange<Double> = 0.98...1.02
    /// How much a volatile token's price also jumps from one ten-minute stretch to the next, before
    /// its volatility.
    public static let volatileJitter = 0.3
    /// Chance per tick that news breaks for a token.
    public static let marketNewsChance = 0.0025
    /// How far a story moves a price at first, in log terms: 0.04 is about 4%, 0.1 about 10%.
    public static let marketNewsStrength: ClosedRange<Double> = 0.04...0.10
    /// News moves a price for up to this many ticks (six hours).
    public static let marketNewsTicks = 72
    /// Share of a sale the market keeps (Market Insider waives it).
    public static let marketSellFee = 0.1
    /// The Tokens page's trade history keeps this many of the latest trades.
    public static let tradeHistoryLimit = 50

    // MARK: Mini-games
    // Every game pays about what 21 Million does, which used to pay twice as much as the rest: the
    // arcade's points pay twice what they did, and the other casino games' bonuses are bigger and
    // reach their caps on smaller bets, so their house edge costs less (see CasinoReturnTests and
    // ArcadeBalanceTests). With every reward upgrade none earns more than 21 Million.
    /// A winning Blackjack hand pays this share of its stake's coin value in coins...
    public static let blackjackStakeShare = 0.42
    /// ...up to this many seconds of idle income, so bigger bets matter but can't run away.
    public static let blackjackWinSeconds = 50.0
    /// A natural pays this much more than an ordinary win.
    public static let blackjackNaturalBonus = 1.5
    /// The tough table (the dealer hits soft 17) pays this much more coin bonus for a win.
    public static let blackjackToughTableBonus = 1.1
    /// A winning slots spin pays this share of its stake's coin value for each multiple of the bet...
    public static let slotsStakeShare = 0.28
    /// ...up to this many seconds of idle income for each multiple.
    public static let slotsWinSeconds = 8.5
    /// Every `SlotMachine.bitcoinsPerPrize` Bitcoins collected on the line pay this many seconds of income.
    public static let slotsCollectionSeconds = 150.0
    /// A To the Moon cash-out pays this share of its stake's coin value for each multiple above 1×...
    public static let moonStakeShare = 0.48
    /// ...up to this many seconds of idle income in all for each second the flight took, so quick
    /// flights to high targets (on the 5× rocket above all) can't earn faster than the time played.
    public static let moonWinSecondsPerFlightSecond = 7.8
    /// The 5× rocket's cash-outs pay this many times the coin bonus (it crashes a little more often).
    public static let moonFivefoldBonus = 1.25
    /// A Video Poker hand of two pair or better pays this share of its stake's coin value for each
    /// multiple of the bet...
    public static let pokerStakeShare = 0.30
    /// ...up to this many seconds of idle income for each multiple.
    public static let pokerWinSeconds = 26.0
    /// Arcade games pay twice what they first did, to match 21 Million: every arcade reward below
    /// is multiplied by this.
    public static let arcadePayBoost = 2.0
    /// Arcade games pay this many seconds of idle income per point when they end. Simulated skilled
    /// players (see ArcadeBalanceTests) earn about four minutes of income for each minute they play
    /// in any of them, on top of the mining that carries on meanwhile; an average player about two.
    /// Tetris pays on its points before the level multiplier (`TetrisGame.rewardPoints`)...
    public static let tetrisSecondsPerPoint = 0.025 * arcadePayBoost
    public static let snakeSecondsPerPoint = 0.3 * arcadePayBoost
    /// Coin Rush scores faster than Classic (three coins out at once), so its points pay this share.
    public static let snakeCoinRushPay = 0.6
    /// Flash Market's rows come on the clock, so it scores faster than Bubble Market's waves; its
    /// points pay this share.
    public static let bubbleFlashPay = 0.65
    public static let brickBreakerSecondsPerPoint = 0.36 * arcadePayBoost
    /// Starting Hash Smash or Scam Invaders further in skips the easy levels, and later levels score
    /// more a minute (bigger clear bonuses and bosses), so a game started at level `n` pays
    /// `1 / (1 + slope × (n − 1))` of its points (balance tested). From level 1 it pays them all.
    public static let brickBreakerStartPaySlope = 0.45
    public static let invadersStartPaySlope = 0.1

    /// The share of its points a game started at `level` pays, for a game's slope.
    public static func startPayShare(level: Int, slope: Double) -> Double {
        1 / (1 + slope * Double(max(0, level - 1)))
    }
    public static let invadersSecondsPerPoint = 0.09 * arcadePayBoost
    public static let bubbleSecondsPerPoint = 0.11 * arcadePayBoost
    public static let merge2048SecondsPerPoint = 0.055 * arcadePayBoost
    /// Each Token Swap level star pays this many seconds of income, once, the first time it's
    /// earned (times the level's difficulty multiplier): the first star for winning, then the
    /// second and third for higher scores.
    public static let tokenSwapStarSeconds: [Double] = [120, 60, 60].map { $0 * arcadePayBoost }
    /// Winning a random Token Swap level pays this many seconds of income on top of its points
    /// (times the level's difficulty multiplier).
    public static let tokenSwapRandomWinSeconds = 60 * arcadePayBoost
    /// Winning the day's Token Swap puzzle pays this many seconds of income, once a day.
    public static let tokenSwapDailySeconds = 600 * arcadePayBoost
    /// Pump and Dump runs go on round after round, and later rounds score faster.
    public static let pumpDumpSecondsPerPoint = 0.043 * arcadePayBoost
    public static let tokenSwapSecondsPerPoint = 0.023 * arcadePayBoost
    /// Making a 2048 tile also pays this many seconds of income.
    public static let merge2048WinSeconds = 600 * arcadePayBoost
    /// Each star of the daily 2048 puzzle pays this many seconds of income, once a day.
    public static let merge2048DailyStarSeconds = 200 * arcadePayBoost
    /// ...and this much more for a new best score.
    public static let newBestBonus = 0.5

    // MARK: Daily challenge
    /// Completing the day's challenge pays this many seconds of income...
    public static let challengeRewardSeconds = 900.0
    /// ...and completing this many in one week (Monday to Sunday)...
    public static let weeklyChallengeGoal = 5
    /// ...pays this many more.
    public static let weeklyChallengeBonusSeconds = 7_200.0

    // MARK: Arcade Rank
    /// XP for each arcade game finished...
    public static let arcadeXPPerGame = 10
    /// ...and each casino round, up to `arcadeCasinoXPPerDay` a day, so XP rewards playing, not betting.
    public static let arcadeXPPerCasinoRound = 2
    public static let arcadeCasinoXPPerDay = 40
    /// More for a new best score (or a faster Sprint), the first game of each kind each day, the daily
    /// challenge, each star (Token Swap levels and the daily 2048 puzzle), each tier of a game
    /// achievement, and the week's variety goal.
    public static let arcadeXPNewBest = 20
    public static let arcadeXPFirstPlayToday = 15
    public static let arcadeXPChallenge = 50
    public static let arcadeXPPerStar = 5
    public static let arcadeXPPerAchievementTier = 25
    public static let arcadeXPWeeklyGoal = 100
    /// Playing this many different games in a week (Monday to Sunday) pays `weeklyVarietySeconds` of income.
    public static let weeklyVarietyGames = 6
    public static let weeklyVarietySeconds = 1_800.0

    // MARK: Watch
    /// Upper bound on taps accepted from a single watch batch.
    public static let maxWatchTapsPerBatch = 2_000
    public static let rememberedWatchBatches = 64

    /// Airdrops kept in the history in Statistics.
    public static let rememberedAirdrops = 10
}
