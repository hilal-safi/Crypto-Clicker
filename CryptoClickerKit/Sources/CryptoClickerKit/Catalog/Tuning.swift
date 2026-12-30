import Foundation

/// Every balance number in one place. Tuned with simulated players (see `PacingTests`, whose
/// expectations these numbers come from):
///
/// - Someone who keeps playing (three taps a second) buys the first GPU Rig in about ten minutes,
///   the first Server in about half an hour and a Data Center in under two hours.
/// - Casual play (four ten-minute visits a day, catching most airdrops, claiming the dailies and
///   playing some arcade with its reward bonuses) reaches the Data Center in under two days and the
///   first prestige point in under four; the Shop suggests the first prestige after about five, the
///   fifth on about the 11th, the tenth on the 18th, the fourteenth by the end of the fourth week
///   and the seventeenth in the sixth, when the Infinity Engine arrives (`lateMinerPrestiges`).
///   Perks keep arriving until then too. Time away covers 30 minutes on about the 2nd day, 2 hours
///   on the 6th and 8 hours on the 12th; it pays a sixth of the first five days' coins and a fifth
///   from then on.
/// - A light player (two five-minute looks a day, no arcade) still moves: the first four tiers in
///   three days, the Data Center in about a week, the offline milestones for free on days 5, 10 and
///   20, a first prestige point in under three weeks and a first prestige in just over three.
/// - Steps pay little in the first days and more late in a run: walking 2,500 or 5,000 steps a day
///   pays about a twentieth of three weeks' coins, 10,000 steps about a sixth, and the first
///   prestige still comes after about five days.
/// - A minute of skilled arcade play pays about four minutes of income before its reward bonuses,
///   level with what 21 Million pays at its cap, and the other casino games pay a little less
///   (`ArcadeBalanceTests`, `CasinoReturnTests`). The Bonus Rewards and Arcade Champion multiply
///   it up to 202.5 times, so an average player's minute then pays about half of what a minute of
///   tapping at the top combo does, golden taps and Bull Runs included.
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
    /// casual player reaches them about days 10, 13, 18, 20, 25, 32 and 35: each earns about twelve
    /// times the tier before and keeps production growing until the next, so the late game keeps
    /// prestiging every few days (see `PacingTests`).
    public static let lateMinerPrestiges = [4, 7, 10, 11, 13, 15, 17]

    /// Prestiges before Airdrop Magnet and Bull Run Booster appear in the Shop.
    public static let latePowerUpPrestiges = [2, 3]
    /// Prestiges before Satoshi's Touch, the Geothermal Plant, the Dyson Swarm, Proof of Stride, the
    /// Black Hole Engine, Bonus Reward IV and Bonus Reward V appear in the Shop.
    public static let lateUpgradePrestiges = [1, 2, 3, 2, 3, 5, 11]

    // MARK: Prices
    /// Every miner from the Server up (the ones the first half hour doesn't reach) costs this much
    /// more than its Shop price, and its Mk upgrades with it, as they're priced off the miner...
    public static let minerPriceRaise = 1.1
    /// ...and every upgrade this much more, so with Mk upgrades tripling a miner the first prestige
    /// still takes about five days (a casual player's, walking or not; see `PacingTests`).
    public static let upgradePriceRaise = 1.25

    // MARK: Miner output
    /// Every miner from the Server up mines this much more than its listed rate: 10% back for the
    /// slower climb past a million coins (Offline Mining, Offline Efficiency and the dearer upgrades
    /// around there), and more again since automatic taps came down from a quarter of a tap to 7%
    /// and two a second (and Upgraded Clicker from 15% to 10%). The first three tiers, before the
    /// climb slows, are as they were.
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
    /// A finger held on the coin for this long starts tapping by itself, this many times a second,
    /// without building a combo: a gentler way to play, worth less than tapping.
    public static let holdDelay: TimeInterval = 0.5
    public static let heldTapsPerSecond = 3.0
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

    // MARK: Tap Booster
    /// How many times as much the player's own taps earn at each level: about 45% more each time, to
    /// three times. Automatic taps stay as they are. Its Shop prices, on Normal.
    public static let tapBoosterMultiples = [1.45, 2.1, 3]
    public static let tapBoosterPrices: [Double] = [1e7, 1e10, 1e13]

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
    /// Time away pays a share of the income from its first second (`GameState.awayShare`), so a
    /// longer absence never pays less than a shorter one. One this long also gets a report when the
    /// player comes back, and a gap this long counts as time away even if the app never noticed it
    /// was closed. Shorter gaps while it's open (ticks, a stall) are paid in full.
    public static let awayThreshold: TimeInterval = 60
    /// How long time away is paid from the start of the game, before any Offline Mining: five
    /// minutes (at the share of the income that Offline Efficiency sets, 5% to begin with).
    public static let baseAwayTime: TimeInterval = 5 * 60

    // MARK: Offline Mining
    /// Without Offline Mining, time away pays for `baseAwayTime` (five minutes). Each level adds
    /// `step` more until the limit reaches `upTo`, then the next stage's: a minute a level to an
    /// hour, 2.5 minutes to 2 hours, 5 to 6 hours, 10 to 12 hours, 15 to a day, half an hour to two
    /// days, an hour to 70 hours, and two hours for the last, to three days.
    public static let offlineMiningStages: [(upTo: TimeInterval, step: TimeInterval)] = [
        (3_600, 60), (2 * 3_600, 2.5 * 60), (6 * 3_600, 5 * 60), (12 * 3_600, 10 * 60),
        (24 * 3_600, 15 * 60), (48 * 3_600, 30 * 60), (70 * 3_600, 3_600), (72 * 3_600, 2 * 3_600),
    ]
    /// The level that reaches three days: 55 + 24 + 48 + 36 + 48 + 48 + 22 + 1.
    public static let offlineMiningMaxLevel = offlineMiningPrices.count
    /// The Shop's price for each level of Offline Mining, in coins, from 3,000 for the first to 300
    /// sextillion for the last. Reaching 10 minutes takes 88,500 coins in all and 20 minutes
    /// 500,000. From there the price climbs fast to each milestone (`OfflineMilestone`), so that
    /// reaching one is an event and players stay in the app until then: 30 minutes take 5 million in
    /// all, an hour a billion, 2 hours 600 billion and 8 hours 50 quintillion. Someone who plays 40
    /// minutes a day gets there on about the 2nd, the 6th and the 12th day. Half a day then takes 10
    /// sextillion, a day a septillion and three days 12. Each level costs more than the one before.
    /// These are the Shop's prices: the pace and the Shop's premium don't apply.
    public static let offlineMiningPrices: [Double] = [
        // 6 minutes to an hour, a minute a level:
        3_000, 19_000, 21_500, 22_000, 23_000, 24_400, 26_200, 28_500, 31_400, 35_100, 39_600,
        45_100, 51_800, 59_900, 69_500, 96_600, 132_000, 179_000, 238_000, 314_000, 409_000,
        528_000, 675_000, 855_400, 1.073e6, 1.34e6, 1.67e6, 2.06e6, 2.53e6, 3.08e6, 3.74e6, 4.5e6,
        5.4e6, 6.45e6, 7.67e6, 9.08e6, 1.07e7, 1.26e7, 1.47e7, 1.72e7, 1.99e7, 2.31e7, 2.67e7,
        3.07e7, 3.52e7, 4.03e7, 4.61e7, 5.24e7, 5.96e7, 6.76e7, 7.64e7, 8.62e7, 9.708e7, 1.09e8,
        1.22e8,
        // To 2 hours, 2.5 minutes a level:
        1.84e8, 2.72e8, 3.96e8, 5.69e8, 8.07e8, 1.13e9, 1.57e9, 2.15e9, 2.93e9, 3.94e9, 5.26e9,
        6.96e9, 9.152e9, 1.19e10, 1.55e10, 1.99e10, 2.55e10, 3.24e10, 4.09e10, 5.15e10, 6.44e10,
        8.02e10, 9.928e10, 1.222e11,
        // To 6 hours, 5 minutes a level:
        1.93e11, 2.99e11, 4.56e11, 6.84e11, 1.01e12, 1.48e12, 2.13e12, 3.03e12, 4.28e12, 5.97e12,
        8.248e12, 1.13e13, 1.53e13, 2.06e13, 2.76e13, 3.66e13, 4.82e13, 6.31e13, 8.202e13, 1.06e14,
        1.36e14, 1.74e14, 2.21e14, 2.799e14, 3.86e14, 5.3e14, 7.23e14, 9.8e14, 1.32e15, 1.77e15,
        2.36e15, 3.13e15, 4.13e15, 5.42e15, 7.09e15, 9.221e15, 1.2e16, 1.54e16, 1.98e16, 2.54e16,
        3.23e16, 4.11e16, 5.2e16, 6.55e16, 8.239e16, 1.03e17, 1.29e17, 1.61e17,
        // To 12 hours, 10 minutes a level:
        2.47e17, 3.74e17, 5.62e17, 8.358e17, 1.23e18, 1.8e18, 2.6e18, 3.72e18, 5.29e18, 7.474e18,
        1.05e19, 1.459e19, 1.85e19, 2.34e19, 2.94e19, 3.68e19, 4.59e19, 5.71e19, 7.06e19, 8.7e19,
        1.07e20, 1.31e20, 1.59e20, 1.94e20, 2.35e20, 2.83e20, 3.41e20, 4.1e20, 4.9e20, 5.85e20,
        6.97e20, 8.28e20, 9.813e20, 1.16e21, 1.37e21, 1.61e21,
        // To a day, 15 minutes a level:
        1.79e21, 2e21, 2.22e21, 2.46e21, 2.72e21, 3e21, 3.31e21, 3.64e21, 4e21, 4.39e21, 4.81e21,
        5.26e21, 5.74e21, 6.26e21, 6.81e21, 7.41e21, 8.04e21, 8.72e21, 9.45e21, 1.02e22, 1.1e22,
        1.19e22, 1.29e22, 1.38e22, 1.49e22, 1.6e22, 1.72e22, 1.85e22, 1.98e22, 2.12e22, 2.27e22,
        2.42e22, 2.59e22, 2.76e22, 2.95e22, 3.14e22, 3.34e22, 3.56e22, 3.78e22, 4.02e22, 4.27e22,
        4.53e22, 4.81e22, 5.09e22, 5.39e22, 5.71e22, 6.04e22, 6.387e22,
        // To 2 days, half an hour a level:
        6.65e22, 6.84e22, 7.03e22, 7.23e22, 7.43e22, 7.63e22, 7.82e22, 8.02e22, 8.22e22, 8.44e22,
        8.64e22, 8.84e22, 9.05e22, 9.27e22, 9.47e22, 9.68e22, 9.9e22, 1.01e23, 1.03e23, 1.05e23,
        1.07e23, 1.1e23, 1.12e23, 1.14e23, 1.16e23, 1.18e23, 1.21e23, 1.23e23, 1.25e23, 1.28e23,
        1.31e23, 1.33e23, 1.35e23, 1.38e23, 1.4e23, 1.42e23, 1.45e23, 1.47e23, 1.5e23, 1.52e23,
        1.54e23, 1.57e23, 1.59e23, 1.62e23, 1.64e23, 1.67e23, 1.69e23, 1.704e23,
        // To 70 hours, an hour a level, and the last level adds two, to 3 days:
        1.75e23, 1.81e23, 1.86e23, 1.91e23, 1.96e23, 2.01e23, 2.06e23, 2.13e23, 2.18e23, 2.23e23,
        2.29e23, 2.34e23, 2.4e23, 2.45e23, 2.51e23, 2.56e23, 2.62e23, 2.67e23, 2.73e23, 2.79e23,
        2.85e23, 2.89e23, 3e23,
    ]

    // MARK: Offline Efficiency
    /// Time away pays this share of the income, in percent (a gap shorter than `awayThreshold`
    /// is live play and pays in full)...
    public static let offlineEfficiencyBasePercent = 5.0
    /// ...and each level of the Offline Efficiency power-up adds this many points, up to all of it
    /// at the 190th.
    public static let offlineEfficiencyStepPercent = 0.5
    /// The Shop's price for each level of Offline Efficiency, in coins, from 8,780 for the first (5.5%
    /// of the income) to 10 quintillion for the 190th (all of it). Reaching 10% takes about 190,000
    /// coins in all, 20% 6 million, 30% 90 million and 50% 80 billion. From 40% on each level costs
    /// about 22% more than the one before. These are the Shop's prices: the pace and the Shop's
    /// premium don't apply.
    public static let offlineEfficiencyPrices: [Double] = [
        8_780, 10_220, 11_800, 13_600, 15_900, 18_500, 21_600, 25_300, 29_700, 34_900, 41_200,
        48_700, 57_600, 68_200, 80_800, 95_800, 113_000, 134_000, 159_000, 187_000, 221_000,
        260_000, 304_100, 356_200, 414_100, 481_200, 557_200, 643_200, 739_200, 848_200, 970_000,
        1.1e6, 1.26e6, 1.43e6, 1.62e6, 1.83e6, 2.07e6, 2.35e6, 2.66e6, 3.01e6, 3.39e6, 3.86e6,
        4.37e6, 4.98e6, 5.67e6, 6.48e6, 7.4e6, 8.5e6, 9.76e6, 1.129e7, 1.31e7, 1.52e7, 1.76e7,
        2.04e7, 2.38e7, 2.79e7, 3.25e7, 3.82e7, 4.5e7, 5.31e7, 6.27e7, 7.43e7, 8.82e7, 1.06e8,
        1.26e8, 1.5e8, 1.78e8, 2.13e8, 2.55e8, 3.06e8, 3.67e8, 4.42e8, 5.32e8, 6.42e8, 7.75e8,
        9.36e8, 1.13e9, 1.37e9, 1.66e9, 2.02e9, 2.44e9, 2.97e9, 3.59e9, 4.36e9, 5.3e9, 6.45e9,
        7.84e9, 9.54e9, 1.16e10, 1.41e10, 1.72e10, 2.09e10, 2.55e10, 3.11e10, 3.79e10, 4.62e10,
        5.63e10, 6.86e10, 8.37e10, 1.02e11, 1.25e11, 1.52e11, 1.85e11, 2.26e11, 2.76e11, 3.38e11,
        4.12e11, 5.04e11, 6.15e11, 7.52e11, 9.19e11, 1.12e12, 1.37e12, 1.68e12, 2.05e12, 2.51e12,
        3.07e12, 3.76e12, 4.6e12, 5.63e12, 6.89e12, 8.44e12, 1.03e13, 1.27e13, 1.55e13, 1.9e13,
        2.33e13, 2.85e13, 3.49e13, 4.28e13, 5.25e13, 6.43e13, 7.89e13, 9.67e13, 1.19e14, 1.45e14,
        1.78e14, 2.19e14, 2.69e14, 3.3e14, 4.04e14, 4.96e14, 6.09e14, 7.48e14, 9.18e14, 1.13e15,
        1.38e15, 1.7e15, 2.09e15, 2.56e15, 3.15e15, 3.87e15, 4.75e15, 5.84e15, 7.17e15, 8.81e15,
        1.08e16, 1.33e16, 1.64e16, 2.01e16, 2.47e16, 3.04e16, 3.74e16, 4.59e16, 5.65e16, 6.94e16,
        8.54e16, 1.05e17, 1.29e17, 1.59e17, 1.95e17, 2.4e17, 2.95e17, 3.63e17, 4.47e17, 5.5e17,
        6.76e17, 8.32e17, 1.02e18, 1.26e18, 1.55e18, 1.9e18, 2.34e18, 2.88e18, 3.55e18, 4.36e18,
        5.37e18, 6.61e18, 8.13e18, 1e19,
    ]

    // MARK: Offline milestones
    /// What each offline milestone (30 minutes, 2 hours, 8 hours, a day, three days) multiplies the
    /// pay for time away by once it's reached, in place of the one before. (Up to five times as much
    /// brought the late prestiges forward by two days in five weeks, and used up the game sooner.)
    public static let offlineMilestoneBonuses = [1.25, 1.5, 2, 2.5, 3]
    /// How many days after the game began the first three come for free, for whoever hasn't bought
    /// their way there by then: ten minutes a day would otherwise take months.
    public static let offlineMilestoneFreeDays = [5, 10, 20]

    // MARK: Coming back
    /// Opening the game after half a day away starts a Bull Run, longer after a whole day: `lasts` for
    /// a break of at least `away`, the last that applies. It pays most while the player plays, so it
    /// brings back the people who play least. (After every break of 30 minutes or more it was worth
    /// the most to those who play most, and made the tenth prestige five days early.)
    public static let returnBullRuns: [(away: TimeInterval, lasts: TimeInterval)] = [
        (12 * 3_600, 60), (24 * 3_600, 120),
    ]

    /// What share of the income time away pays at `level` of Offline Efficiency, in percent: 5,
    /// 5.5, 6... 100.
    public static func offlineEfficiencyPercent(level: Int) -> Double {
        min(100, offlineEfficiencyBasePercent + Double(max(0, level)) * offlineEfficiencyStepPercent)
    }

    /// The seconds of income at the full rate that `away` seconds of time away pay at `share` of the
    /// income (more than all of it once the milestones multiply it past 1).
    public static func awayPaidSeconds(_ away: TimeInterval, share: Double) -> TimeInterval {
        max(0, away) * max(0, share)
    }

    // MARK: Steps
    /// Lifetime taps needed before steps can be connected: a few minutes of tapping, so walking is
    /// there from the first session. (The first day's steps pay a coin each, so they can't race it.)
    public static let stepsUnlockTaps = 500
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
    /// Lifetime coins needed for the first point of prestige potential: 10 billion (15 billion
    /// before the offline milestones made time away slower to grow, which this makes up for).
    /// Potential grows with the cube root of lifetime coins, so each prestige takes longer than the
    /// one before.
    public static let prestigeScale = 1e10
    /// The scale each older save version counted potential against, so loading one carries its
    /// prestige progress over (see `GameState.init(from:)`).
    static func prestigeScale(savedBy version: Int) -> Double {
        switch version {
        case ..<3: 1e10
        case 3: 1.1e10
        case 4: 1.265e10
        case 5...18: 1.5e10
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
    /// prestiges done (the last holds from there on): 40% faster for the first (8 points), nearly
    /// twice as fast for the next seven, then a tenth less or so each time from the 9th to the 14th,
    /// down to 25% faster from the 15th. Each later point counts for less (the square root), so
    /// keeping ×1.85 would leave weeks between late prestiges; stepping down instead of dropping
    /// at once keeps the gaps between them even, at two days or so and four at most.
    public static let prestigeSpeedUps = [1.4, 1.85, 1.85, 1.85, 1.85, 1.85, 1.85, 1.85, 1.8, 1.7, 1.6, 1.5, 1.4, 1.3, 1.25]
    /// What the Head Start perk gives at the start of every run, and Bigger Head Start and Flying
    /// Start instead.
    public static let headStartMiners: [MinerID: Int] = [.chromebook: 10, .desktop: 10, .gpuRig: 5]
    public static let biggerHeadStartMiners: [MinerID: Int] = [.chromebook: 25, .desktop: 25, .gpuRig: 20, .server: 10, .dataCenter: 5]
    public static let flyingStartMiners: [MinerID: Int] = [.chromebook: 50, .desktop: 50, .gpuRig: 50, .server: 50, .dataCenter: 50,
                                                           .mineCenter: 25, .robotAssistant: 25]
    public static let grandStartMiners = Dictionary(uniqueKeysWithValues:
        MinerID.allCases.filter { $0.tier <= MinerID.aiMiner.tier }.map { ($0, 100) })

    // MARK: Late perks
    /// Opening Bell starts every run with a Bull Run this long.
    public static let openingBellDuration: TimeInterval = 600
    /// Veteran adds this much production for every prestige, for this many at most, so prestiging
    /// over and over in minutes doesn't pay forever.
    public static let veteranStep = 0.03
    public static let veteranPrestiges = 50
    /// Golden Touch makes one tap in this many, on average, pay this many times as much.
    public static let goldenTapOdds = 50
    public static let goldenTapMultiplier = 25.0
    /// What a prestige leaves of the power-ups, unless HODL keeps them all: Offline Mining goes back
    /// to the last milestone reached (20 minutes before the first) and Offline Efficiency to 20%,
    /// and every other power-up to half its level (rounded up).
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
    public static let goalSeconds = 30.0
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
    /// The most tokens one purchase buys (a sale can be of all that's held).
    public static let tokenTradeLimit = 1_000_000
    /// Token prices are the catalog's until this many coins have been mined before a run begins,
    /// then ten times as much for every tenfold past it (`GameState.tokenPriceScale`), so tokens
    /// stay worth winning and betting as income grows.
    public static let tokenPricesGrowFrom = 1e18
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

    /// The most tokens a quest or a daily reward gives: past that it pays coins instead, so a
    /// reward is never worth less than it says.
    public static let tokenRewardLimit = 500

    // MARK: Extra quests
    /// Once the day's three quests are claimed, small ones keep coming, one at a time. Each pays
    /// this many seconds of income, by itself, when it's done.
    public static let extraQuestSeconds = 120.0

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
