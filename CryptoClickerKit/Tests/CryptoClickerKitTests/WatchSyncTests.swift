import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Watch sync")
struct WatchSyncTests {
    func snapshot(coins: Double = 100, income: Double = 10, boostIncome: Double = 0, boostEndsAt: Date? = nil,
                  cap: TimeInterval = 7_200, applied: [UUID] = [], date: Date = t0) -> WatchSnapshot {
        WatchSnapshot(coins: coins, income: income, boostIncome: boostIncome, boostEndsAt: boostEndsAt, tapValue: 2,
                      offlineCap: cap, stepsConnected: true, stepsToday: 1_234, stepsDay: "2026-10-24", stepValue: 1,
                      appliedBatches: applied, date: date, anchor: date)
    }

    // MARK: Phone side

    @Test func eachBatchIsAppliedOnce() {
        var game = GameState.make(upgrades: [.coinClicker])
        let batch = WatchTapBatch(taps: 10, date: t0)
        #expect(game.applyWatchTaps(batch, at: t0) == 20)
        #expect(game.applyWatchTaps(batch, at: at(5)) == nil)
        #expect(game.coins == 20)
        #expect(game.stats.taps == 10)
    }

    @Test func batchSizesAreClamped() {
        var game = GameState.make()
        #expect(game.applyWatchTaps(WatchTapBatch(taps: 1_000_000, date: t0), at: t0) == 2_000)
        #expect(game.applyWatchTaps(WatchTapBatch(taps: -5, date: t0), at: t0) == 0)
        #expect(game.stats.taps == 2_000)
    }

    @Test func onlyRecentBatchIDsAreRemembered() {
        var game = GameState.make()
        let batches = (0..<70).map { _ in WatchTapBatch(taps: 1, date: t0) }
        for batch in batches { game.applyWatchTaps(batch, at: t0) }
        #expect(game.recentWatchBatches.count == 64)
        #expect(game.recentWatchBatches == batches.suffix(64).map(\.id))
    }

    @Test func snapshotsListTheNewestAppliedBatches() {
        var game = GameState.make()
        let batches = (0..<20).map { _ in WatchTapBatch(taps: 1, date: t0) }
        for batch in batches { game.applyWatchTaps(batch, at: t0) }
        #expect(game.watchSnapshot(at: t0).appliedBatches == batches.suffix(16).map(\.id))
    }

    @Test func numberedBatchesAreAppliedOnceHoweverManyArriveTogether() throws {
        // A hundred batches waiting at once: more than the ids the game remembers. If the phone
        // saves and then stops before clearing its inbox, applying the inbox again pays nothing.
        var game = GameState.make()
        var queue = WatchTapQueue()
        var batches: [WatchTapBatch] = []
        for _ in 0..<100 {
            queue.record()
            let sealed = queue.seal(at: t0)
            batches.append(try #require(sealed))
        }
        #expect(batches.map(\.sequence) == (1...100).map { Optional($0) })
        for batch in batches { game.applyWatchTaps(batch, at: t0) }
        #expect(game.stats.taps == 100)
        let loaded = try GameCoding.decoder().decode(GameState.self, from: try GameCoding.encoder().encode(game))
        var again = loaded
        for batch in batches { #expect(again.applyWatchTaps(batch, at: t0) == nil) }
        #expect(again.stats.taps == 100)
        // A later batch from the same watch still counts.
        queue.record(taps: 3)
        let sealedLater = queue.seal(at: t0)
        let later = try #require(sealedLater)
        #expect(again.applyWatchTaps(later, at: t0) != nil)
        #expect(again.stats.taps == 103)
    }

    @Test func eachWatchKeepsItsOwnCount() throws {
        var game = GameState.make()
        var first = WatchTapQueue(), second = WatchTapQueue()
        first.record()
        second.record()
        let sealedA = first.seal(at: t0), sealedB = second.seal(at: t0)
        let a = try #require(sealedA), b = try #require(sealedB)
        #expect(a.sequence == 1 && b.sequence == 1 && a.source != b.source)
        #expect(game.applyWatchTaps(a, at: t0) != nil)
        #expect(game.applyWatchTaps(b, at: t0) != nil)
        #expect(game.stats.taps == 2)
    }

    @Test func theWatchClearsEverythingUpToTheLastAppliedNumber() throws {
        var game = GameState.make()
        var queue = WatchTapQueue()
        for _ in 0..<3 {
            queue.record()
            let sealed = queue.seal(at: t0)
            let batch = try #require(sealed)
            if batch.sequence != 3 { game.applyWatchTaps(batch, at: t0) }
        }
        queue.acknowledge(game.watchSnapshot(at: t0))
        #expect(queue.sent.map(\.sequence) == [3])
        #expect(queue.pendingTaps == 1)
    }

    @Test func queuesAndBatchesFromEarlierVersionsStillLoad() throws {
        let queue = try GameCoding.decoder().decode(WatchTapQueue.self, from: Data(#"{"unsent":3,"sent":[]}"#.utf8))
        #expect(queue.unsent == 3 && queue.nextSequence == 1)
        // A batch without a number is remembered by id, as before.
        var game = GameState.make()
        let old = try GameCoding.decoder().decode(WatchTapBatch.self, from: try GameCoding.encoder().encode(WatchTapBatch(taps: 2, date: t0)))
        #expect(old.source == nil && old.sequence == nil)
        #expect(game.applyWatchTaps(old, at: t0) != nil)
        #expect(game.applyWatchTaps(old, at: t0) == nil)
        #expect(game.recentWatchBatches == [old.id])
    }

    // MARK: Projection

    @Test func theBalanceKeepsGrowingUpToTheOfflineCap() {
        let base = snapshot()
        #expect(base.projectedCoins(at: t0) == 100)
        #expect(base.projectedCoins(at: at(30)) == 400)
        #expect(base.projectedCoins(at: at(10_000)) == 100 + 72_000)
        #expect(base.projectedCoins(at: at(-50)) == 100) // Watch clock behind the phone's.
    }

    @Test func withoutOfflineMiningTheBalanceStopsAfterFiveMinutes() {
        let base = snapshot(cap: 0)
        #expect(base.projectedCoins(at: at(30)) == 400)
        #expect(base.projectedCoins(at: at(60)) == 700)
        #expect(base.projectedCoins(at: at(10_000)) == 100 + 3_000)
    }

    @Test func boostsOnlyCountUntilTheyEnd() {
        let boosted = snapshot(boostIncome: 60, boostEndsAt: at(20))
        #expect(boosted.projectedCoins(at: at(10)) == 100 + 100 + 600)
        #expect(boosted.projectedCoins(at: at(30)) == 100 + 300 + 1_200)
        #expect(boosted.income(at: at(10)) == 70)
        #expect(boosted.income(at: at(20)) == 10)
    }

    @Test func aSnapshotSentFromTheBackgroundProjectsFromTheGameClock() {
        var game = GameState.make(miners: minersEarning(20)) // 20 coins per second.
        game.setOfflineMining(hours: 2)
        game.powerUps[.offlineEfficiency] = 90 // Half of the income.
        game.coins = 1_000
        // The phone app went to the background at t0 and is woken by the watch 3 hours later.
        let snapshot = game.watchSnapshot(at: at(3 * 3_600))
        #expect(snapshot.date == at(3 * 3_600))
        #expect(snapshot.anchor == t0)
        // Projected from the anchor, so the 2-hour cap covers the whole absence...
        let paid = 7_200 * 0.5 * OfflineMilestone.autonomousOperation.bonus
        #expect(approx(snapshot.projectedCoins(at: at(4 * 3_600)), 1_000 + paid * 20))
        // ...which is what the phone credits when it opens.
        game.advance(to: at(4 * 3_600))
        #expect(approx(game.coins, snapshot.projectedCoins(at: at(4 * 3_600))))
    }

    @Test func theProjectionMatchesWhatThePhoneWillCredit() {
        var game = GameState.make(miners: [.server: 30, .desktop: 80],
                                  upgrades: [.automatedClicker, .upgradedClicker, .coinClicker])
        game.coins = 5_000
        game.boost = Boost(multiplier: 7, endsAt: at(25))
        // With the game open on the phone it earns in full between updates.
        let open = game.watchSnapshot(at: t0, isOpen: true)
        var live = game
        live.advance(to: at(40)) // Crosses the end of the boost.
        #expect(approx(open.projectedCoins(at: at(40)), live.coins))
        // An update that never comes never makes the balance drop.
        #expect((0..<400).allSatisfy { open.projectedCoins(at: at(Double($0))) <= open.projectedCoins(at: at(Double($0 + 1))) })

        // Closed, it earns the share from the first second.
        let snapshot = game.watchSnapshot(at: t0)
        var brief = game
        brief.advance(to: at(40), wasAway: true)
        #expect(approx(snapshot.projectedCoins(at: at(40)), brief.coins) && brief.coins < live.coins)

        var away = game
        away.advance(to: at(5 * 3_600)) // Longer than the offline cap.
        #expect(approx(snapshot.projectedCoins(at: at(5 * 3_600)), away.coins))

        for level in [3, 111] {
            for efficiency in [0, 1, 90, 190] {
                var mining = game
                mining.offlineMiningLevel = level
                mining.powerUps[.offlineEfficiency] = efficiency
                let snapshot = mining.watchSnapshot(at: t0)
                mining.advance(to: at(30 * 3_600))
                #expect(approx(snapshot.projectedCoins(at: at(30 * 3_600)), mining.coins),
                        "level \(level), efficiency \(efficiency)")
            }
        }
    }

    @Test func snapshotsCarryRatesAndSteps() {
        var game = GameState.make(miners: minersEarning(20), upgrades: [.coinClicker])
        game.stats.taps = Tuning.stepsUnlockTaps
        game.connectUnlockedSteps(today: "2026-10-24")
        game.creditSteps([StepDay(key: "2026-10-24", steps: 321)], today: "2026-10-24", at: t0)
        let snapshot = game.watchSnapshot(at: at(1))
        #expect(snapshot.income == 20)
        #expect(snapshot.boostIncome == 0)
        #expect(snapshot.boostEndsAt == nil)
        #expect(snapshot.tapValue == 2)
        #expect(snapshot.offlineCap == 0)
        #expect(snapshot.offlineEfficiency == 0.05)
        #expect(snapshot.stepsConnected)
        #expect(snapshot.stepsToday == 321)
        #expect(snapshot.stepsDay == "2026-10-24")
        #expect(snapshot.stepValue == 1) // 0.05 × 20, a coin.
        #expect(snapshot.date == at(1))
        #expect(snapshot.anchor == t0)
    }

    // MARK: Watch side

    @Test func tapsAreCollectedThenSealedIntoBatches() throws {
        var queue = WatchTapQueue()
        #expect(queue.seal(at: t0) == nil)
        queue.record()
        queue.record(taps: 2)
        queue.record(taps: -4)
        #expect(queue.pendingTaps == 3)
        let result = queue.seal(at: t0)
        let first = try #require(result)
        #expect(first.taps == 3)
        #expect(queue.unsent == 0)
        queue.record(taps: 2)
        #expect(queue.pendingTaps == 5)
        #expect(queue.sent == [first])
    }

    @Test func hugeBurstsAreSplitAcrossBatches() throws {
        var queue = WatchTapQueue()
        queue.record(taps: 2_500)
        let full = queue.seal(at: t0)
        #expect(try #require(full).taps == 2_000)
        let rest = queue.seal(at: t0)
        #expect(try #require(rest).taps == 500)
        #expect(queue.seal(at: t0) == nil)
        #expect(queue.pendingTaps == 2_500)
    }

    @Test func confirmingABatchAlsoConfirmsEarlierOnes() throws {
        var queue = WatchTapQueue()
        var batches: [WatchTapBatch] = []
        for taps in 1...4 {
            queue.record(taps: taps)
            let sealed = queue.seal(at: t0)
            batches.append(try #require(sealed))
        }
        queue.acknowledge(snapshot(applied: [UUID(), batches[2].id]))
        #expect(queue.sent == [batches[3]])
        #expect(queue.pendingTaps == 4)
        queue.acknowledge(snapshot(applied: [UUID()]))
        #expect(queue.sent == [batches[3]])
    }

    @Test func unconfirmedBatchesExpireAfterADay() throws {
        var queue = WatchTapQueue()
        queue.record(taps: 3)
        _ = queue.seal(at: t0)
        queue.acknowledge(snapshot(date: at(3_600)))
        #expect(queue.pendingTaps == 3)
        queue.acknowledge(snapshot(date: at(25 * 3_600)))
        #expect(queue.pendingTaps == 0)
    }

    @Test func payloadsRoundTrip() throws {
        let original = snapshot(boostIncome: 5, boostEndsAt: at(9), applied: [UUID()])
        let payload = try #require(WatchPayload.make(original, key: WatchPayload.snapshotKey))
        #expect(WatchPayload.read(WatchSnapshot.self, key: WatchPayload.snapshotKey, from: payload) == original)
        #expect(WatchPayload.read(WatchSnapshot.self, key: WatchPayload.tapBatchKey, from: payload) == nil)
        #expect(WatchPayload.read(WatchTapBatch.self, key: WatchPayload.snapshotKey, from: payload) == nil)
        #expect(WatchPayload.read(WatchSnapshot.self, key: "x", from: ["x": "not data"]) == nil)

        let batch = WatchTapBatch(taps: 12, date: t0)
        let batchPayload = try #require(WatchPayload.make(batch, key: WatchPayload.tapBatchKey))
        #expect(WatchPayload.read(WatchTapBatch.self, key: WatchPayload.tapBatchKey, from: batchPayload) == batch)
    }
}
