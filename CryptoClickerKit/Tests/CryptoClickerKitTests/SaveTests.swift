import Foundation
import Testing
@testable import CryptoClickerKit

@Suite("Saving")
struct SaveTests {
    func decode(_ json: String) throws -> GameState {
        try GameCoding.decoder().decode(GameState.self, from: Data(json.utf8))
    }

    func richState() -> GameState {
        var state = GameState.make(coins: 123_456.75, miners: [.chromebook: 30, .server: 4],
                                   upgrades: [.coinClicker, .overclocking, .hapticEngine])
        state.offlineMiningLevel = 9
        state.tokens = [.dogecoin: 3, .bitcoin: 1]
        state.placeBlackjackBet(.dogecoin, amount: 2)
        state.prestigePoints = 7
        state.prestigePointsSpent = 3
        state.prestigePotentialClaimed = 9
        state.perks = [.headStart, .strongFingers]
        state.minerUpgrades = [.chromebook: 2]
        state.difficulty = .hard
        state.runPrestigeMultiplier = 1
        state.boost = Boost(multiplier: 7, endsAt: at(45))
        state.unlockedGames = [.blackjack, .tetris]
        state.achievementTiers = ["miner": 2, "own-server": 1]
        state.stats.lifetimeCoins = 9e12
        state.stats.maxOwned = [.chromebook: 31]
        state.stats.tokensBought = [.dogecoin: 5]
        state.stats.tetrisBestScore = 4_200
        state.stats.slotsWins = 12
        state.stats.snakeBestScore = 340
        state.stats.bricksBroken = 77
        state.stats.bubblesPopped = 410
        state.unlockedGames.insert(.bubbleBlaster)
        state.stats.taps = 3_000
        state.connectUnlockedSteps(today: "2026-10-20")
        state.creditSteps([StepDay(key: "2026-10-24", steps: 4_000)], today: "2026-10-24", at: at(10))
        state.applyWatchTaps(WatchTapBatch(taps: 5, date: t0), at: t0)
        state.advance(to: at(20))
        state.refreshDaily(today: "2026-10-24", canWalk: true, at: at(20))
        state.claimDailyReward(today: "2026-10-24", yesterday: "2026-10-23", at: at(20))
        state.recordIncomeSample(at: at(20))
        state.holdArcadeRun(ArcadeRun(game: .brickBreaker, score: 700, detail: 30, extra: 2))
        state.moonRound = MoonRound(token: .cardano, bet: 3, crashPoint: 2.5, autoCashOut: 2)
        state.stats.bestCombo = 44
        state.stats.whaleAirdrops = 2
        return state
    }

    @Test func aSaveRoundTripsExactly() throws {
        let state = richState()
        #expect(state.steps.isConnected)
        let data = try GameCoding.encoder().encode(state)
        let decoded = try GameCoding.decoder().decode(GameState.self, from: data)
        #expect(decoded == state)
        #expect(decoded.stats.bubblesPopped == 410)
        #expect(decoded.isUnlocked(.bubbleBlaster))
        #expect(decoded.daily.quests.count == 3)
        #expect(decoded.daily.streak == 1)
        #expect(decoded.incomeHistory.count == 1)
        #expect(decoded.unfinishedRun == ArcadeRun(game: .brickBreaker, score: 700, detail: 30, extra: 2))
        #expect(decoded.moonRound == MoonRound(token: .cardano, bet: 3, crashPoint: 2.5, autoCashOut: 2))
        #expect(decoded.daily.challenge != nil)
    }

    @Test func enumKeyedValuesAreWrittenAsReadableJSON() throws {
        let data = try GameCoding.encoder().encode(richState())
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["version"] as? Int == GameState.saveVersion)
        #expect((json["miners"] as? [String: Int]) == ["chromebook": 30, "server": 4])
        #expect((json["upgrades"] as? [String]) == ["coinClicker", "hapticEngine", "overclocking"])
        #expect(json["offlineMiningLevel"] as? Int == 9)
        #expect((json["tokens"] as? [String: Int]) == ["bitcoin": 1, "dogecoin": 1])
        #expect((json["blackjackStake"] as? [String: Any])?["token"] as? String == "dogecoin")
        #expect(json["difficulty"] as? String == "hard")
        // Prestige values keep the names they had as Hard Forks, so older builds can still read them.
        #expect(json["forks"] as? Int == 7)
        #expect(json["forkPointsClaimed"] as? Int == 9)
        #expect((json["perks"] as? [String]) == ["headStart", "strongFingers"])
        #expect((json["minerUpgrades"] as? [String: Int]) == ["chromebook": 2])
    }

    @Test func anOpenBlackjackStakeSurvivesASave() throws {
        let data = try GameCoding.encoder().encode(richState())
        var reloaded = try GameCoding.decoder().decode(GameState.self, from: data)
        #expect(reloaded.blackjackStake == BlackjackStake(token: .dogecoin, amount: 2))
        reloaded.refundBlackjackStake()
        #expect(reloaded.tokenCount(.dogecoin) == 3)
    }

    @Test func anEmptySaveLoadsAsANewGame() throws {
        let state = try decode("{}")
        #expect(state.coins == 0)
        #expect(state.miners.isEmpty)
        #expect(state.difficulty == .normal)
        #expect(state.runPrestigeMultiplier == 1)
        #expect(state.prestigePoints == 0)
        #expect(state.perks.isEmpty)
        #expect(state.daily == DailyProgress())
        #expect(state.stats == Stats())
        #expect(state.steps == StepLedger())
    }

    @Test func unknownItemsAreDroppedAndTheRestIsKept() throws {
        let state = try decode("""
            {"miners": {"chromebook": 2, "warpDrive": 5},
             "upgrades": ["coinClicker", "timeMachine"],
             "tokens": {"pepe": 9, "xrp": 1},
             "unlockedGames": ["blackjack", "chess"],
             "difficulty": "nightmare",
             "perks": ["headStart", "timeTravel"],
             "minerUpgrades": {"desktop": 2, "toaster": 1},
             "forks": 3}
            """)
        #expect(state.miners == [.chromebook: 2])
        #expect(state.upgrades == [.coinClicker])
        #expect(state.tokens == [.xrp: 1])
        #expect(state.unlockedGames == [.blackjack])
        #expect(state.difficulty == .normal)
        #expect(state.prestigePoints == 3)
        #expect(state.perks == [.headStart])
        #expect(state.minerUpgrades == [.desktop: 2])
    }

    @Test func offlineUpgradesFromEarlierVersionsBecomeOfflineMiningLevels() throws {
        // Cloud Backup gave 4 hours, Server Lease 8 and the Always-On Rig a day.
        #expect(try decode(#"{"upgrades": ["coinClicker", "cloudBackup"]}"#).offlineMiningLevel == 103)
        #expect(try decode(#"{"upgrades": ["cloudBackup", "serverLease"]}"#).offlineCap == 8 * 3_600)
        let rig = try decode(#"{"upgrades": ["alwaysOnRig", "overclocking"]}"#)
        #expect(rig.offlineCap == 24 * 3_600)
        #expect(rig.upgrades == [.overclocking])
        // A saved level wins when it pays for longer, and nothing goes past the maximum.
        #expect(try decode(#"{"upgrades": ["cloudBackup"], "offlineMiningLevel": 20}"#).offlineCap == 10 * 3_600)
        #expect(try decode(#"{"offlineMiningLevel": 5000}"#).offlineMiningLevel == Tuning.offlineMiningMaxLevel)
        #expect(try decode(#"{"offlineMiningLevel": -2}"#).offlineMiningLevel == 0)
        #expect(try decode("{}").offlineCap == 0)
    }

    @Test func offlineMiningLevelsFromBeforeVersionElevenKeepTheirTimeAway() throws {
        // Levels used to add half an hour each up to a day, then an hour each.
        #expect(try decode(#"{"version": 5, "offlineMiningLevel": 1}"#).offlineCap == 30 * 60)
        #expect(try decode(#"{"version": 5, "offlineMiningLevel": 2}"#).offlineMiningLevel == 55)
        #expect(try decode(#"{"version": 5, "offlineMiningLevel": 20}"#).offlineCap == 10 * 3_600)
        #expect(try decode(#"{"version": 5, "offlineMiningLevel": 48}"#).offlineMiningLevel == 211)
        #expect(try decode(#"{"version": 5, "offlineMiningLevel": 50}"#).offlineCap == 26 * 3_600)
        #expect(try decode(#"{"version": 5, "offlineMiningLevel": 96}"#).offlineMiningLevel == Tuning.offlineMiningMaxLevel)
        // Version 6's levels were five minutes to an hour, then half an hour.
        // (Five minutes is what the game starts with now, so that level is the starting level.)
        #expect(try decode(#"{"version": 6, "offlineMiningLevel": 1}"#).offlineMiningLevel == 0)
        #expect(try decode(#"{"version": 6, "offlineMiningLevel": 2}"#).offlineCap == 10 * 60)
        #expect(try decode(#"{"version": 6, "offlineMiningLevel": 12}"#).offlineMiningLevel == 55)
        #expect(try decode(#"{"version": 6, "offlineMiningLevel": 30}"#).offlineCap == 10 * 3_600)
        #expect(try decode(#"{"version": 6, "offlineMiningLevel": 154}"#).offlineMiningLevel == Tuning.offlineMiningMaxLevel)
        // Version 7 had no free first minute under its levels: a minute a level up to 10 minutes.
        #expect(try decode(#"{"version": 7, "offlineMiningLevel": 1}"#).offlineMiningLevel == 0) // A minute: the start.
        #expect(try decode(#"{"version": 7, "offlineMiningLevel": 5}"#).offlineMiningLevel == 0)
        #expect(try decode(#"{"version": 7, "offlineMiningLevel": 6}"#).offlineMiningLevel == 1) // Six minutes.
        #expect(try decode(#"{"version": 7, "offlineMiningLevel": 7}"#).offlineCap == 7 * 60)
        #expect(try decode(#"{"version": 7, "offlineMiningLevel": 20}"#).offlineMiningLevel == 55)
        #expect(try decode(#"{"version": 7, "offlineMiningLevel": 70}"#).offlineCap == 24 * 3_600)
        #expect(try decode(#"{"version": 7, "offlineMiningLevel": 900}"#).offlineMiningLevel == Tuning.offlineMiningMaxLevel)
        // Version 8 had the whole table, from two minutes: up to five minutes is the start now, six
        // to ten minutes the first level, and the rest keep their time.
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 1}"#).offlineMiningLevel == 0)
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 4}"#).offlineMiningLevel == 0)
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 5}"#).offlineMiningLevel == 1)
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 6}"#).offlineMiningLevel == 2)
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 20}"#).offlineMiningLevel == 61) // 75 minutes.
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 69}"#).offlineCap == 24 * 3_600)
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 165}"#).offlineMiningLevel == Tuning.offlineMiningMaxLevel)
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 0}"#).offlineMiningLevel == 0)
        // Version 9 had five minutes for its first level: the start now.
        #expect(try decode(#"{"version": 9, "offlineMiningLevel": 1}"#).offlineMiningLevel == 0)
        #expect(try decode(#"{"version": 9, "offlineMiningLevel": 2}"#).offlineMiningLevel == 1)
        #expect(try decode(#"{"version": 9, "offlineMiningLevel": 3}"#).offlineMiningLevel == 2)
        #expect(try decode(#"{"version": 9, "offlineMiningLevel": 17}"#).offlineMiningLevel == 61) // 75 minutes.
        // Version 10 had six minutes for its first level: ten now.
        #expect(try decode(#"{"version": 10, "offlineMiningLevel": 1}"#).offlineMiningLevel == 1)
        #expect(try decode(#"{"version": 10, "offlineMiningLevel": 2}"#).offlineMiningLevel == 2)
        #expect(try decode(#"{"version": 10, "offlineMiningLevel": 16}"#).offlineMiningLevel == 61) // 75 minutes.
        // Offline Efficiency was in levels of 10% before version 11: the same share is twice the level.
        #expect(try decode(#"{"version": 10, "powerUps": {"offlineEfficiency": 4}}"#).powerUpLevel(.offlineEfficiency) == 90)
        #expect(try decode(#"{"version": 10, "powerUps": {"offlineEfficiency": 4}}"#).offlineEfficiency == 0.5)
        #expect(try decode(#"{"version": 9, "powerUps": {"offlineEfficiency": 9}}"#).offlineEfficiency == 1)
        // Versions 11 and 12 had the same levels up to 3 hours, then half an hour a level.
        #expect(try decode(#"{"version": 11, "offlineMiningLevel": 20}"#).offlineMiningLevel == 85) // 2.5 hours.
        #expect(try decode(#"{"version": 11, "powerUps": {"offlineEfficiency": 4}}"#).offlineEfficiency == 0.3)
        // A save from before Offline Efficiency has none of it: a tenth of the income.
        #expect(try decode(#"{"version": 8, "offlineMiningLevel": 20}"#).offlineEfficiency == 0.1)
        var game = GameState.make()
        game.offlineMiningLevel = 7
        let saved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(game))
        #expect(saved.offlineMiningLevel == 7)
    }

    @Test func version12GamesKeepTheirTimeAwayShareAndCombo() throws {
        // Offline Mining went half an hour a level from 3 hours: the same time away is a later
        // level now.
        let v12 = { (level: Int) in try decode(#"{"version": 12, "offlineMiningLevel": \#(level)}"#) }
        #expect(try v12(1).offlineCap == 7 * 60)
        #expect(try v12(22).offlineMiningLevel == 91) // 3 hours.
        #expect(try v12(23).offlineMiningLevel == 97) // 3.5 hours.
        #expect(try v12(23).offlineCap == 3.5 * 3_600)
        #expect(try v12(36).offlineMiningLevel == 151) // 10 hours.
        #expect(try v12(64).offlineMiningLevel == 211) // A day.
        #expect(try v12(65).offlineCap == 24.5 * 3_600)
        #expect(try v12(160).offlineMiningLevel == Tuning.offlineMiningMaxLevel) // Three days.
        for level in 0...160 {
            #expect(try v12(level).offlineCap == kept(GameState.version12OfflineCap(level: level)), "level \(level)")
        }
        // Offline Efficiency was 10% and 5% a level; the same share is ten times the level and ten more.
        #expect(try decode(#"{"version": 12}"#).powerUpLevel(.offlineEfficiency) == 10)
        #expect(try decode(#"{"version": 12}"#).offlineEfficiency == 0.1)
        for level in 0...18 {
            let game = try decode(#"{"version": 12, "powerUps": {"offlineEfficiency": \#(level)}}"#)
            #expect(game.powerUpLevel(.offlineEfficiency) == 10 * level + 10)
            #expect(approx(game.offlineEfficiency, Double(10 + 5 * level) / 100), "level \(level)")
        }
        // Combo Overdrive's levels carry on Combo Booster's.
        let combo = try decode(#"{"version": 12, "powerUps": {"comboBooster": 6, "comboOverdrive": 3, "quickCombos": 2}}"#)
        #expect(combo.powerUpLevel(.comboBooster) == 9)
        #expect(combo.comboMaxMultiplier == 8)
        #expect(combo.powerUpLevel(.quickCombos) == 2)
        #expect(try decode(#"{"version": 12, "powerUps": {"comboBooster": 6, "comboOverdrive": 5}}"#).comboMaxMultiplier == 10)
        #expect(try decode(#"{"version": 12, "powerUps": {"comboBooster": 4}}"#).powerUpLevel(.comboBooster) == 4)
        // Saved again, it reads back as it is.
        let resaved = try GameCoding.decoder().decode(GameState.self, from: GameCoding.encoder().encode(combo))
        #expect(resaved.powerUps == combo.powerUps)
        #expect(resaved.offlineMiningLevel == combo.offlineMiningLevel)
        // Versions 13 to 15 went from six minutes, a minute a level to 10 minutes, 5 minutes to an
        // hour, then a quarter hour to a day and half an hour to three days.
        #expect(try decode(#"{"version": 13, "offlineMiningLevel": 23}"#).offlineCap == 3.25 * 3_600)
        let v15 = { (level: Int) in try decode(#"{"version": 15, "offlineMiningLevel": \#(level)}"#) }
        #expect(try v15(1).offlineCap == 7 * 60)
        #expect(try v15(14).offlineMiningLevel == 55) // An hour.
        #expect(try v15(23).offlineMiningLevel == 94) // 3.25 hours.
        #expect(try v15(106).offlineMiningLevel == 211) // A day.
        #expect(try v15(107).offlineCap == 24.5 * 3_600)
        #expect(try v15(201).offlineMiningLevel == Tuning.offlineMiningMaxLevel) // 71.5 hours: three days now.
        for level in 0...202 {
            #expect(try v15(level).offlineCap == kept(GameState.version15OfflineCap(level: level)), "level \(level)")
        }
        // Version 16 went from 10 minutes, 5 minutes a level to 6 hours.
        let v16 = { (level: Int) in try decode(#"{"version": 16, "offlineMiningLevel": \#(level)}"#) }
        #expect(try v16(1).offlineMiningLevel == 5) // 10 minutes.
        #expect(try v16(2).offlineMiningLevel == 10) // 15 minutes.
        #expect(try v16(238).offlineMiningLevel == Tuning.offlineMiningMaxLevel)
        for level in 0...238 {
            #expect(try v16(level).offlineCap == kept(GameState.version16OfflineCap(level: level)), "level \(level)")
        }
        // Version 17 went 2 minutes a level from 10 minutes to 20, then 5 to 6 hours and 15 to a day.
        let v17 = { (level: Int) in try decode(#"{"version": 17, "offlineMiningLevel": \#(level)}"#) }
        #expect(try v17(10).offlineMiningLevel == 15) // 20 minutes.
        #expect(try v17(18).offlineMiningLevel == 55) // An hour.
        #expect(try v17(79).offlineCap == 380 * 60) // 6 hours 15 minutes: 20 now.
        #expect(try v17(245).offlineMiningLevel == Tuning.offlineMiningMaxLevel)
        for level in 0...245 {
            #expect(try v17(level).offlineCap == kept(GameState.version17OfflineCap(level: level)), "level \(level)")
        }
        // From version 18 on, Offline Mining's levels are saved as they are.
        #expect(try decode(#"{"version": 18, "offlineMiningLevel": 30}"#).offlineCap == 35 * 60)
        #expect(try decode(#"{"version": 13}"#).offlineEfficiency == 0.05)
        #expect(try decode(#"{"version": 13, "powerUps": {"comboBooster": 11, "comboOverdrive": 5}}"#).powerUpLevel(.comboBooster) == 11)
        // Version 13's Offline Efficiency levels were 2.5% each: the same share is five times the level.
        #expect(try decode(#"{"version": 13, "powerUps": {"offlineEfficiency": 2}}"#).offlineEfficiency == 0.1)
        #expect(try decode(#"{"version": 13, "powerUps": {"offlineEfficiency": 3}}"#).offlineEfficiency == 0.125)
        #expect(try decode(#"{"version": 13, "powerUps": {"offlineEfficiency": 29}}"#).offlineEfficiency == 0.775)
        #expect(try decode(#"{"version": 13, "powerUps": {"offlineEfficiency": 38}}"#).offlineEfficiency == 1)
        // Versions 14 to 17 had 1% a level: the same share is twice the level.
        for version in 14...17 {
            #expect(try decode(#"{"version": \#(version), "powerUps": {"offlineEfficiency": 29}}"#).offlineEfficiency == 0.34)
            #expect(try decode(#"{"version": \#(version), "powerUps": {"offlineEfficiency": 95}}"#).offlineEfficiency == 1)
        }
        // From version 18 on, levels are saved as they are.
        #expect(try decode(#"{"version": 18, "powerUps": {"offlineEfficiency": 29}}"#).offlineEfficiency == 0.195)
        #expect(GameState.saveVersion == 19)
    }

    /// The time away an earlier version's limit becomes: the same, or a little more where the levels
    /// no longer stop there (they go up 10 minutes from 6 hours to 12, and an hour from two days).
    private func kept(_ cap: TimeInterval) -> TimeInterval {
        guard cap > Tuning.baseAwayTime else { return 0 }
        if cap > 70 * 3_600 { return 72 * 3_600 } // The last level adds two hours.
        let step: TimeInterval = (6 * 3_600...12 * 3_600).contains(cap) ? 600 : cap > 48 * 3_600 ? 3_600 : 1
        return (cap / step).rounded(.up) * step
    }

    @Test func corruptFieldsFallBackToDefaults() throws {
        let state = try decode("""
            {"coins": "lots", "forks": 2.5, "boost": {"multiplier": 7}, "stats": {"taps": 12, "lifetimeCoins": []},
             "steps": {"isConnected": true, "credited": {"2026-10-24": "many"}},
             "prestigePointsSpent": 50, "daily": {"quests": "none", "questDay": "2026-10-24", "streak": 4}}
            """)
        #expect(state.coins == 0)
        #expect(state.prestigePoints == 0)
        #expect(state.prestigePointsSpent == 0) // Never more than the points earned.
        #expect(state.daily.quests.isEmpty)
        #expect(state.daily.questDay == nil) // Unreadable quests are issued again.
        #expect(state.daily.streak == 4)
        #expect(state.boost == nil)
        #expect(state.stats.taps == 12)
        #expect(state.stats.lifetimeCoins == 0)
        #expect(state.steps.isConnected)
        #expect(state.steps.credited.isEmpty)
    }

    @Test func nonFiniteNumbersNeverPoisonTheBalance() throws {
        #expect(try decode(#"{"coins": "nan"}"#).coins == 0)
        #expect(try decode(#"{"coins": "inf"}"#).coins == 0)
        var state = GameState.make()
        state.stats.peakIncome = .infinity
        let data = try GameCoding.encoder().encode(state)
        #expect(try GameCoding.decoder().decode(GameState.self, from: data).stats.peakIncome == .infinity)
    }

    @Test func aBrokenFileStillThrows() {
        #expect(throws: (any Error).self) { try decode("not json") }
        #expect(throws: (any Error).self) { try decode("[]") }
    }
}
