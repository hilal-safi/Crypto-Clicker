import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Save transfer")
struct SaveTransferTests {
    /// A game that has walked with Apple Health and taken taps from a watch.
    func walker() -> GameState {
        var game = GameState.make(coins: 5_000, miners: [.chromebook: 4, .desktop: 2])
        game.stats.lifetimeCoins = 1e6
        game.stats.taps = Tuning.stepsUnlockTaps
        _ = game.connectUnlockedSteps(today: "2026-11-01")
        _ = game.creditSteps([StepDay(key: "2026-11-01", steps: 4_000)], today: "2026-11-01", at: t0)
        game.watchSequences = ["watch": 12]
        return game
    }

    @Test func aCopyLeavesHealthAndWatchDataBehind() throws {
        let game = walker()
        #expect(game.steps.isConnected && game.stats.lifetimeSteps > 0)
        let copy = try SaveTransfer.game(from: SaveTransfer.data(of: game))
        #expect(copy.steps == StepLedger())
        #expect(copy.stats.lifetimeSteps == 0 && copy.stats.bestDaySteps == 0)
        #expect(copy.watchSequences.isEmpty && copy.recentWatchBatches.isEmpty)
        // Everything else comes across.
        #expect(copy.coins == game.coins && copy.miners == game.miners)
        #expect(copy.stats.lifetimeCoins == game.stats.lifetimeCoins && copy.stats.earnedFromSteps == game.stats.earnedFromSteps)
        // The steps never appear in the file.
        let text = String(decoding: try SaveTransfer.data(of: game), as: UTF8.self)
        #expect(!text.contains("2026-11-01"))
    }

    /// A game in its second week with 4,321 steps counted, paid and part of today's walking quest:
    /// none of those counts is anywhere in a copy.
    @Test func aCopyHoldsNoStepCountsAnywhere() throws {
        var game = walker()
        game.miners = [.server: 10] // A step pays more than a coin, so coins aren't step counts.
        game.creditSteps([StepDay(key: "2026-11-01", steps: 4_000), StepDay(key: "2026-11-02", steps: 4_321)], today: "2026-11-02", at: at(86_400))
        #expect(game.stats.stepsPaid == 8_321 && game.stats.lifetimeSteps == 8_321)
        game.daily.quests = [Quest(kind: .walkSteps, target: 6_000, baseline: 7_123, reward: .coins(seconds: 600)),
                             Quest(kind: .tapCoin, target: 200, baseline: 55, reward: .coins(seconds: 600))]
        let copy = try SaveTransfer.game(from: SaveTransfer.data(of: game))
        #expect(copy.stats.stepsPaid == 0 && copy.stats.lifetimeSteps == 0 && copy.stats.bestWeekSteps == 0)
        #expect(copy.daily.quests.map(\.baseline) == [0, 55])
        let text = String(decoding: try SaveTransfer.data(of: game), as: UTF8.self)
        for count in ["8321", "4321", "7123"] { #expect(!text.contains(count), "\(count)") }
    }

    @Test func aWalkingQuestCanBeFinishedOnANewPhone() throws {
        var old = walker()
        old.daily.quests = [Quest(kind: .walkSteps, target: 2_000, baseline: 3_000, reward: .coins(seconds: 600))]
        #expect(old.progress(of: old.daily.quests[0]) == 1_000)
        let copy = try SaveTransfer.game(from: SaveTransfer.data(of: old))
        // A new phone has counted nothing yet; one with a game of its own keeps its counts.
        for here in [GameState.make(), walker()] {
            var game = here.continuing(with: copy, at: at(100))
            #expect(game.stats.stepsPaid == here.stats.stepsPaid && game.stats.lifetimeSteps == here.stats.lifetimeSteps)
            #expect(game.progress(of: game.daily.quests[0]) == 0) // It starts again from here...
            game.stats.lifetimeSteps += 2_000
            #expect(game.isComplete(game.daily.quests[0])) // ...and can be finished today.
        }
        // One that was finished and not claimed stays finished; one claimed stays claimed.
        old.daily.quests[0].completedIncome = 5
        let done = GameState.make().continuing(with: try SaveTransfer.game(from: SaveTransfer.data(of: old)), at: at(100))
        #expect(done.isComplete(done.daily.quests[0]) && done.claimableQuestCount == 1)
        old.daily.quests[0].isClaimed = true
        let claimed = GameState.make().continuing(with: try SaveTransfer.game(from: SaveTransfer.data(of: old)), at: at(100))
        #expect(claimed.daily.quests[0].isClaimed && claimed.claimableQuestCount == 0)
    }

    @Test func anImportKeepsThisDevicesHealthLedgerAndStartsTheClockNow() throws {
        let here = walker()
        var other = GameState.make(coins: 1e9, miners: [.server: 3])
        other.stats.lifetimeCoins = 5e9
        let copy = try SaveTransfer.game(from: SaveTransfer.data(of: other))
        let game = here.continuing(with: copy, at: at(86_400))
        #expect(game.coins == 1e9 && game.miners == [.server: 3] && game.stats.lifetimeCoins == 5e9)
        #expect(game.steps == here.steps && game.stats.lifetimeSteps == here.stats.lifetimeSteps)
        #expect(game.watchSequences == here.watchSequences)
        #expect(game.lastUpdate == at(86_400))
        // Already-paid days aren't paid again.
        var after = game
        let credit = after.creditSteps([StepDay(key: "2026-11-01", steps: 4_000)], today: "2026-11-02", at: at(86_400))
        #expect(credit.steps == 0)
        // It goes on as a game of its own, remembering the copy it came from.
        #expect(game.gameID != copy.gameID && game.gameID != here.gameID)
        #expect(game.copiedFrom == copy.lineage && game.revision == copy.revision)
    }

    // MARK: Which backups a game may replace

    /// What a copy of `game`, saved on `device`, says about itself.
    func header(_ game: GameState, device: String? = "phone") throws -> SaveTransfer.Header {
        try #require(SaveTransfer.header(of: SaveTransfer.data(of: game, device: device)))
    }

    /// `game`, saved `times` more times.
    func saved(_ game: GameState, times: Int = 1) -> GameState {
        var game = game
        for _ in 0..<times { game.countSave() }
        return game
    }

    @Test func aCopySaysWhichGameItIsAndHowFarOn() throws {
        var game = saved(GameState.make(), times: 7)
        game.stats.lifetimeCoins = 1e6
        let copy = try header(game)
        #expect(copy.lineage == SaveLineage(gameID: game.gameID, revision: 7))
        #expect(copy.device == "phone" && copy.lifetimeCoins == 1e6)
        #expect(copy == SaveTransfer.Header(of: game, device: "phone"))
        // Saved and read back, the game keeps both; a save from before them gets an id of its own.
        let loaded = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(loaded.lineage == game.lineage)
        var json = try JSONSerialization.jsonObject(with: SaveTransfer.data(of: game)) as! [String: Any]
        json["gameID"] = nil
        json["revision"] = nil
        let old = try JSONSerialization.data(withJSONObject: json)
        #expect(SaveTransfer.header(of: old)?.lineage == nil)
        #expect(try SaveTransfer.game(from: old).revision == 0)
        // A prestige keeps the game's id.
        var prestiged = game
        prestiged.stats.lifetimeCoins = 1e11
        #expect(prestiged.prestige(at: t0) > 0)
        #expect(prestiged.gameID == game.gameID)
    }

    @Test func aBackupReplacesOnlyEarlierCopiesOfTheSameGame() throws {
        var game = saved(GameState.make(), times: 10)
        game.stats.lifetimeCoins = 1e9
        let earlier = try header(saved(GameState.make()).withLineage(of: game, revision: 4))
        // Nothing there yet, or an earlier copy of this game made here: replaced.
        #expect(SaveTransfer.conflict(replacing: nil, with: game, device: "phone") == nil)
        #expect(SaveTransfer.conflict(replacing: earlier, with: game, device: "phone") == nil)
        #expect(SaveTransfer.conflict(replacing: try header(game), with: game, device: "phone") == nil)
        // The same game further on (it was saved more times than this one has been): kept.
        let further = try header(saved(game, times: 3))
        #expect(SaveTransfer.conflict(replacing: further, with: game, device: "phone") == .furtherOn)
        // The same game saved on another device (the iPhone itself copied to a new one): only
        // replaced while this one has mined as much.
        var other = game
        other.stats.lifetimeCoins = 2e9
        #expect(SaveTransfer.conflict(replacing: try header(other, device: "old phone"), with: game, device: "phone") == .furtherOn)
        #expect(SaveTransfer.conflict(replacing: try header(game, device: "old phone"), with: saved(game), device: "phone") == nil)
    }

    @Test func aResetOrAnotherGameNeverReplacesACopyWithProgress() throws {
        var played = saved(GameState.make(), times: 50)
        played.stats.lifetimeCoins = 1e12
        let backup = try header(played)
        // After a reset: a new game, even one saved more times, leaves the old game's copy alone.
        var fresh = saved(GameState.make(), times: 80)
        fresh.stats.lifetimeCoins = 5e12
        #expect(SaveTransfer.conflict(replacing: backup, with: fresh, device: "phone") == .otherGame)
        // A copy of a game with nothing in it can go.
        #expect(SaveTransfer.conflict(replacing: try header(saved(GameState.make())), with: fresh, device: "phone") == nil)
        // A copy from before games had ids: only by what was mined.
        var json = try JSONSerialization.jsonObject(with: SaveTransfer.data(of: played)) as! [String: Any]
        json["gameID"] = nil
        let legacy = try #require(SaveTransfer.header(of: JSONSerialization.data(withJSONObject: json)))
        #expect(SaveTransfer.conflict(replacing: legacy, with: fresh, device: "phone") == nil)
        #expect(SaveTransfer.conflict(replacing: legacy, with: saved(GameState.make()), device: "phone") == .furtherOn)
        // One from a newer version of the game is never replaced by this one, even an empty one.
        json["version"] = GameState.saveVersion + 1
        let newer = try #require(SaveTransfer.header(of: JSONSerialization.data(withJSONObject: json)))
        #expect(SaveTransfer.conflict(replacing: newer, with: fresh, device: "phone") == .newerVersion)
    }

    /// Restoring an older copy on the same iPhone: the game carried on from it never replaces the
    /// copy further on, however many times it's saved, until the player chooses.
    @Test func aGameRestoredFromAnOlderCopyNeverReplacesTheNewerOne() throws {
        var played = saved(GameState.make(), times: 30)
        played.stats.lifetimeCoins = 1e9
        let daily = try SaveTransfer.game(from: SaveTransfer.data(of: played))
        var later = saved(played, times: 20)
        later.stats.lifetimeCoins = 5e9
        let latest = try header(later)
        let restored = later.continuing(with: daily, at: at(60))
        #expect(SaveTransfer.conflict(replacing: latest, with: restored, device: "phone") == .furtherOn)
        #expect(SaveTransfer.conflict(replacing: latest, with: saved(restored, times: 500), device: "phone") == .furtherOn)
        // But the copy it came from, or an earlier one, is replaced: carrying on from a backup on a
        // new iPhone takes over that backup.
        #expect(SaveTransfer.conflict(replacing: try header(played, device: "old phone"), with: saved(restored), device: "phone") == nil)
        let older = try header(saved(GameState.make()).withLineage(of: played, revision: 3))
        #expect(SaveTransfer.conflict(replacing: older, with: saved(restored), device: "phone") == nil)
        // Once it has, the backups that follow are of the restored game itself.
        let taken = try header(saved(restored))
        #expect(SaveTransfer.conflict(replacing: taken, with: saved(restored, times: 2), device: "phone") == nil)
    }

    @Test func onlyReadableSavesFromThisVersionOrOlderAreRead() throws {
        #expect(throws: SaveTransfer.ReadError.unreadable) { try SaveTransfer.game(from: Data("hello".utf8)) }
        #expect(throws: SaveTransfer.ReadError.unreadable) { try SaveTransfer.game(from: Data(#"{"name":"not a save"}"#.utf8)) }
        var json = try JSONSerialization.jsonObject(with: SaveTransfer.data(of: GameState.make())) as! [String: Any]
        json["version"] = GameState.saveVersion + 1
        let newer = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: SaveTransfer.ReadError.newerVersion) { try SaveTransfer.game(from: newer) }
        json["version"] = 8 // An older save is read, and migrated like any other.
        #expect(throws: Never.self) { try SaveTransfer.game(from: JSONSerialization.data(withJSONObject: json)) }
    }

    @Test func theSummaryShowsWhatACopyHolds() {
        var game = GameState.make(miners: [.chromebook: 3, .desktop: 1])
        game.stats.lifetimeCoins = 12_345
        game.debugCountPrestiges(2)
        let summary = SaveTransfer.Summary(of: game)
        #expect(summary.lifetimeCoins == 12_345 && summary.prestiges == 2 && summary.totalMiners == 4)
        #expect(summary.savedAt == game.lastUpdate)
    }
}

@Suite("Backup rotation")
struct BackupRotationTests {
    @Test func eachPeriodHasAFileNamedForIt() {
        // Monday 30 November 2026.
        #expect(BackupRotation.fileName(.daily, day: "2026-11-30") == "Daily 2026-11-30.json")
        #expect(BackupRotation.fileName(.weekly, day: "2026-12-03") == "Weekly 2026-11-30.json")
        #expect(BackupRotation.fileName(.monthly, day: "2026-12-03") == "Monthly 2026-12.json")
        #expect(BackupRotation.fileName(.yearly, day: "2026-12-03") == "Yearly 2026.json")
        #expect(BackupRotation.period(ofFileName: "Weekly 2026-11-30.json") == .weekly)
        #expect(BackupRotation.period(ofFileName: "Latest.json") == nil)
        #expect(BackupRotation.period(ofFileName: "Daily notes.txt") == nil)
        // A day keeps its latest copy; a week, month and year their first.
        #expect(BackupRotation.overwrites(.daily))
        #expect(!BackupRotation.overwrites(.weekly) && !BackupRotation.overwrites(.yearly))
    }

    /// A backup every day for four years: never more than three of each period, twelve in all.
    @Test func atMostTwelveAreKept() throws {
        var names: Set<String> = []
        let calendar = StepDay.calendar(in: try #require(TimeZone(identifier: "UTC")))
        var date = try #require(calendar.date(from: DateComponents(year: 2026, month: 1, day: 1)))
        for _ in 0..<(4 * 365) {
            let day = StepDay.key(for: date, in: try #require(TimeZone(identifier: "UTC")))
            for period in BackupRotation.Period.allCases {
                names.insert(BackupRotation.fileName(period, day: day))
            }
            names.subtract(BackupRotation.surplus(in: Array(names)))
            #expect(names.count <= 12)
            date = try #require(calendar.date(byAdding: .day, value: 1, to: date))
        }
        let last = StepDay.key(for: calendar.date(byAdding: .day, value: -1, to: date)!, in: try #require(TimeZone(identifier: "UTC")))
        #expect(last == "2029-12-30")
        #expect(names == ["Daily 2029-12-30.json", "Daily 2029-12-29.json", "Daily 2029-12-28.json",
                          "Weekly 2029-12-24.json", "Weekly 2029-12-17.json", "Weekly 2029-12-10.json",
                          "Monthly 2029-12.json", "Monthly 2029-11.json", "Monthly 2029-10.json",
                          "Yearly 2029.json", "Yearly 2028.json", "Yearly 2027.json"])
    }

    @Test func copiesFromBeforeAreRenamedOrCleared() {
        #expect(BackupRotation.renamedFromBefore("2026-11-24.json") == "Daily 2026-11-24.json")
        #expect(BackupRotation.renamedFromBefore("Latest.json") == nil)
        #expect(BackupRotation.renamedFromBefore("2026-11-24 copy.json") == nil)
        #expect(BackupRotation.renamedFromBefore("Daily 2026-11-24.json") == nil)
        // The old latest copy goes (today's daily copy has taken its place); anything else stays.
        #expect(BackupRotation.surplus(in: ["Latest.json", "Daily 2026-11-30.json", "notes.txt"]) == ["Latest.json"])
    }
}
