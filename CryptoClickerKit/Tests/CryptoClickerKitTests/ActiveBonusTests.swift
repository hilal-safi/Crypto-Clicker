import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Active bonus")
struct ActiveBonusTests {
    /// Plays from `start` for `seconds`, a tick a second, as the app does.
    func stay(_ game: inout GameState, for seconds: Int) {
        let start = game.lastUpdate
        for second in stride(from: 1, through: seconds, by: 1) { game.advance(to: start.addingTimeInterval(Double(second))) }
    }

    @Test func stayingRaisesProductionInTwoSteps() throws {
        #expect(Tuning.activeBonuses.map(\.after) == [600, 1_200] && Tuning.activeBonuses.map(\.bonus) == [0.05, 0.2])
        var game = GameState.make(miners: [.server: 100], upgrades: [.coinClicker, .automatedClicker, .neuralInterface])
        let base = game.baseIdleIncome, tap = game.tapValue(at: t0)
        stay(&game, for: 599)
        #expect(game.activeBonus(at: at(599)) == 0 && game.idleIncome(at: at(599)) == base)
        let next = try #require(game.nextActiveBonus(at: at(300)))
        #expect(next.bonus == 0.05 && next.wait == 300 && approx(next.progress, 0.5))
        stay(&game, for: 1)
        #expect(game.activeBonus(at: at(600)) == 0.05)
        #expect(approx(game.production(at: at(600)), game.baseProduction * 1.05))
        #expect(game.tapValue(at: at(600)) > tap)
        stay(&game, for: 300)
        #expect(game.nextActiveBonus(at: at(900)).map { $0.bonus == 0.2 && $0.wait == 300 && approx($0.progress, 0.5) } == true)
        stay(&game, for: 300)
        #expect(game.activeBonus(at: at(1_200)) == 0.2 && game.nextActiveBonus(at: at(1_200)) == nil)
        // What was earned: ten minutes as usual, ten at 5% more, and ten at 20% more.
        stay(&game, for: 600)
        let bonuses = [0.0, 0.05, 0.2].map { game.incomeRates(active: $0).normal * 600 }
        #expect(approx(game.stats.earnedFromIdle, bonuses.reduce(0, +)))
        // Rewards sized by income, and what purchases change, leave it out, as they do a Bull Run.
        #expect(game.baseIdleIncome == base && game.rewardIncome == base)
    }

    @Test func aBullRunMultipliesItToo() {
        var game = GameState.make(miners: [.server: 100])
        stay(&game, for: 1_200)
        game.boost = Boost(multiplier: 7, endsAt: at(1_260))
        #expect(approx(game.production(at: at(1_200)), game.baseProduction * 7 * 1.2))
        let before = game.coins
        stay(&game, for: 60)
        #expect(approx(game.coins - before, game.baseProduction * 7 * 1.2 * 60))
    }

    @Test func aShortBreakStopsTheClockAndALongerOneStartsItOver() {
        var game = GameState.make(miners: [.server: 100])
        stay(&game, for: 700)
        // Two minutes out: the time in the app stays 700 seconds.
        game.advance(to: at(700 + Tuning.activePause), wasAway: true)
        #expect(approx(game.timeActive(at: game.lastUpdate), 700) && game.activeBonus(at: game.lastUpdate) == 0.05)
        stay(&game, for: 500)
        #expect(game.activeBonus(at: game.lastUpdate) == 0.2)
        // A second more, and it starts over.
        let left = game.lastUpdate
        game.advance(to: left.addingTimeInterval(Tuning.activePause + 1), wasAway: true)
        #expect(game.timeActive(at: game.lastUpdate) == 0 && game.activeBonus(at: game.lastUpdate) == 0)
        stay(&game, for: 600)
        #expect(game.activeBonus(at: game.lastUpdate) == 0.05)
        // A few seconds out don't count as time in the app either.
        game.advance(to: game.lastUpdate.addingTimeInterval(5), wasAway: true)
        #expect(approx(game.timeActive(at: game.lastUpdate), 600))
    }

    @Test func timeAwayNeverGetsIt() {
        var active = GameState.make(miners: [.server: 100])
        stay(&active, for: 1_500)
        var fresh = active
        fresh.activeSince = fresh.lastUpdate
        let left = active.lastUpdate
        // The same absence pays the same, whatever the bonus was.
        let paid = active.advance(to: left.addingTimeInterval(240), wasAway: true)?.earned
        #expect(paid != nil && paid == fresh.advance(to: left.addingTimeInterval(240), wasAway: true)?.earned)
        // Taps that arrive while the app is closed (from the watch) don't get it either.
        var closed = GameState.make(miners: [.server: 100], upgrades: [.neuralInterface])
        stay(&closed, for: 1_500)
        #expect(closed.activeBonus(at: at(1_500)) == 0.2 && closed.activeBonus(at: at(1_500 + 3_600)) == 0)
        #expect(closed.tapValue(at: at(1_500 + 3_600)) == closed.baseTapValue)
    }

    @Test func theClockSetBackLeavesItWhereItWas() {
        var game = GameState.make(miners: [.server: 100])
        stay(&game, for: 650)
        game.advance(to: at(-86_400))
        #expect(approx(game.timeActive(at: game.lastUpdate), 650) && game.activeBonus(at: game.lastUpdate) == 0.05)
        // Set forward, it's a long break.
        game.advance(to: at(86_400))
        #expect(game.timeActive(at: game.lastUpdate) == 0)
    }

    @Test func aPrestigeKeepsItAndACopyDoesNot() throws {
        var game = GameState.make(miners: [.server: 100])
        stay(&game, for: 1_200)
        game.stats.lifetimeCoins = 1e14
        #expect(game.prestige(at: game.lastUpdate) > 0)
        #expect(game.activeBonus(at: game.lastUpdate) == 0.2)
        // Reopened within the two minutes, the game carries on where it was...
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.activeSince == game.activeSince && saved == game)
        // ...but the time in this device's app isn't part of a copy.
        #expect(game.withoutDeviceData.activeSince == nil)
        #expect(game.continuing(with: game.withoutDeviceData, at: game.lastUpdate).activeSince == game.activeSince)
    }

    @Test func theTestingToolAddsTime() {
        var game = GameState.make(miners: [.server: 100])
        game.debugStay(600)
        #expect(game.activeBonus(at: t0) == 0.05)
        game.debugStay(600)
        #expect(game.activeBonus(at: t0) == 0.2)
        game.debugStay(-5)
        #expect(game.timeActive(at: t0) == 1_200)
    }
}
