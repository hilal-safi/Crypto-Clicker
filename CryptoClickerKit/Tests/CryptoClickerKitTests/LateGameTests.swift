import Foundation
import Testing
@testable import CryptoClickerKit

/// The late game with every multiplier at once, which the pacing tests (a few weeks of casual play)
/// never reach: every tier at a thousand with every Mk, full Legacy, every upgrade, every achievement
/// star with Compound Interest, every perk, a million prestige points (and the ceiling of them) and
/// a Bull Run.
@Suite("Late game")
struct LateGameTests {
    func maxedGame() -> GameState {
        var game = GameState.make(miners: Dictionary(uniqueKeysWithValues: MinerID.allCases.map { ($0, 1_000) }),
                                  upgrades: Set(UpgradeID.allCases))
        game.minerUpgrades = Dictionary(uniqueKeysWithValues: MinerID.allCases.map { ($0, Tuning.minerUpgradeThresholds.count) })
        game.debugEarnAllAchievements()
        game.perks = Set(PerkID.allCases)
        game.prestigePoints = 1_000_000
        game.offlineMiningLevel = Tuning.offlineMiningMaxLevel
        game.boost = Boost(multiplier: 7, endsAt: t0.addingTimeInterval(60))
        return game
    }

    @Test func everyMultiplierTogetherStaysFiniteAndInOrder() {
        let game = maxedGame()
        // Legacy reaches the oldest tiers, up to nine tiers each.
        #expect(game.legacyTiers(for: .chromebook) == Tuning.legacyMaxTiers)
        #expect(game.legacyTiers(for: .galacticHashnet) == 4)
        #expect(game.legacyTiers(for: .darkMatterDrill) == 0)
        // Huge, but finite and positive, and the newer tiers still earn more.
        for value in [game.baseProduction, game.baseIdleIncome, game.idleIncome(at: t0), game.tapValue(at: t0),
                      game.globalMultiplier, game.achievementBonus, game.prestigeBonus] {
            #expect(value.isFinite && value > 0)
        }
        #expect(game.rate(of: .galacticHashnet) > game.rate(of: .chromebook))
        #expect(game.rate(of: .infinityEngine) > game.rate(of: .galacticHashnet))
        #expect(game.idleIncome(at: t0) > game.baseIdleIncome) // The Bull Run counts.
        // Every price is still a finite whole number, so the Shop can show it and buy.
        for miner in MinerID.allCases {
            let price = game.price(of: miner, quantity: 1)
            #expect(price.isFinite && price == price.rounded(), "\(miner)")
        }
        #expect(game.offlineMiningPrice == nil) // Bought to the end.
    }

    /// The same at the very top: as many prestige points as a game can hold. Prices, income, the
    /// next prestige and the Watch's numbers stay finite, and points never pass the ceiling (which
    /// keeps them inside a 32-bit Int on Apple Watch).
    @Test func theCeilingOfPrestigePointsHolds() throws {
        var game = maxedGame()
        game.prestigePoints = Tuning.maxPrestigePoints
        #expect(Tuning.maxPrestigePoints <= Int(Int32.max))
        for value in [game.baseIdleIncome, game.idleIncome(at: t0), game.tapValue(at: t0), game.prestigeBonus, game.prestigeSpeedUp] {
            #expect(value.isFinite && value > 0)
        }
        #expect(game.prestigePotential <= Tuning.maxPrestigePoints)
        #expect(game.claimablePrestigePoints == 0) // Nothing more to claim at the ceiling.
        // Earning more points stops at the ceiling.
        #expect(GameState.addingPoints(Tuning.maxPrestigePoints - 5, 10) == Tuning.maxPrestigePoints)
        game.debugAddPrestigePoints(1_000)
        #expect(game.prestigePoints == Tuning.maxPrestigePoints)
        // The Watch's numbers stay finite.
        let snapshot = game.watchSnapshot(at: t0)
        #expect(snapshot.income.isFinite && snapshot.tapValue.isFinite && snapshot.stepValue.isFinite && snapshot.coins.isFinite)
        // And it saves and loads at the ceiling.
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.prestigePoints == Tuning.maxPrestigePoints)
    }

    /// Every tier at 5,000, the last milestone: all 65 doublings at once on top of every other
    /// multiplier. Production stays finite with the newer tiers ahead, and a price too big for a
    /// Double (the next Server and up) shows as unaffordable instead of breaking the Shop.
    @Test func theWholeMilestoneCurveStaysFinite() throws {
        #expect(Tuning.milestones.count == 65 && Tuning.milestones.last == 5_000)
        #expect(zip(Tuning.milestones, Tuning.milestones.dropFirst()).allSatisfy { $0 < $1 })
        #expect(GameState.milestoneMultiplier(owned: 5_000) == pow(2, 65))
        var game = maxedGame()
        game.miners = Dictionary(uniqueKeysWithValues: MinerID.allCases.map { ($0, 5_000) })
        for value in [game.baseProduction, game.baseIdleIncome, game.idleIncome(at: t0), game.tapValue(at: t0), game.stepValue] {
            #expect(value.isFinite && value > 0)
        }
        // The newest tiers still earn the most, Legacy and all.
        let rates = MinerID.allCases.map { game.rate(of: $0) }
        #expect(zip(rates, rates.dropFirst()).allSatisfy { $0 < $1 })
        // The 5,001st Chromebook still has a price; from the Server up it's past a Double's range,
        // so it reads as ∞ and can't be bought, and nothing is spent.
        #expect(game.price(of: .chromebook, quantity: 1).isFinite)
        game.coins = .greatestFiniteMagnitude
        for miner in MinerID.allCases where miner.tier >= MinerID.server.tier {
            let price = game.price(of: miner, quantity: 1)
            #expect(!price.isNaN && !price.isFinite, "\(miner)")
            #expect(CoinFormat.short(price) == "∞")
            let bought = game.buy(miner, quantity: 1)
            #expect(!bought, "\(miner)")
        }
        #expect(game.coins == .greatestFiniteMagnitude)
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.baseProduction == game.baseProduction)
    }

    /// Playing games stays well paid: every reward bonus together (the five Bonus Rewards and
    /// Arcade Champion) multiplies arcade and casino pay by at least 12 (×202.5 now), so an average
    /// player's minute in the arcade (90 seconds of income before bonuses) is worth a little more than a
    /// minute tapping three times a second at the top combo, with every Tap Booster and golden taps.
    /// (Bull Runs multiply taps and not games: with them it comes to about half.)
    @Test func theArcadeAtEveryBonusPaysWell() {
        var game = maxedGame()
        game.boost = nil
        #expect(game.miniGameMultiplier >= 12)
        #expect(abs(game.miniGameMultiplier - 202.5) < 1e-9)
        game.powerUps[.tapBooster] = 3
        let golden = 1 + (Tuning.goldenTapMultiplier - 1) / Double(Tuning.goldenTapOdds)
        let tapping = 3 * 60 * game.tapValue(at: t0) * Tuning.comboTopMultiplier * golden / game.baseIdleIncome
        let average = 45 * Tuning.arcadePayBoost * game.miniGameMultiplier
        #expect((0.6...1.5).contains(average / tapping), "average arcade \(average) vs tapping \(tapping) seconds a minute")
    }

    /// Far past anything play reaches, numbers stay numbers: income, taps, prices, time away and
    /// tokens are all finite or refused, and everything still prints.
    @Test(arguments: [1e33, 1e60, 1e120, 1e200, 1e290, 1e300]) func hugeBalancesNeverBreakTheGame(coins: Double) throws {
        var game = maxedGame()
        game.coins = coins
        game.stats.lifetimeCoins = coins
        game.stats.runCoins = coins
        game.tap(count: 5, at: t0, combo: 500)
        game.advance(to: at(80 * 3_600), wasAway: true)
        for miner in MinerID.allCases { game.buy(miner, quantity: game.maxAffordable(miner)) }
        game.buyTokens(.bitcoin, quantity: game.maxAffordableTokens(.bitcoin, at: t0), at: t0)
        #expect(game.coins.isFinite && game.coins >= 0 && game.baseIdleIncome.isFinite)
        #expect(game.tokenPriceScale.isFinite && game.nextPrestigePointAt.isFinite && (0...1).contains(game.nextPrestigePointProgress))
        #expect(!CoinFormat.short(game.coins).isEmpty && !CoinFormat.exact(game.coins).contains("nan"))
        #expect(game.nextGoals.allSatisfy { $0.progress.isFinite })
        game.prestige(at: at(80 * 3_600 + 1))
        #expect(game.prestigePoints <= Tuning.maxPrestigePoints && game.coins == 0)
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.stats.lifetimeCoins == game.stats.lifetimeCoins && saved.tokenPriceScale == game.tokenPriceScale)
    }

    @Test func aMaxedGameStillBuysAndSaves() throws {
        var game = maxedGame()
        game.coins = 1e300
        let price = game.price(of: .galacticHashnet, quantity: 1)
        let bought = game.buy(.galacticHashnet, quantity: 1)
        #expect(bought)
        #expect(game.owned(.galacticHashnet) == 1_001)
        #expect(game.coins == 1e300 - price)
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.baseProduction == game.baseProduction)
        #expect(saved.prestigePoints == game.prestigePoints)
        #expect(saved.earnedAchievementTiers == AchievementCatalog.tierCount)
        #expect(saved.coins == game.coins)
    }
}
