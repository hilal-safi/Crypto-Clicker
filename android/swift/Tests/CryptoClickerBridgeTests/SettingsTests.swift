import Foundation
import Testing
@testable import CryptoClickerBridge
import CryptoClickerKit

/// Settings and its pages: the difficulties and steps, Statistics and its income chart, Your
/// Journey, How to Play, the coin's looks, the Testing Tools, and the widget's timeline. In the
/// bridge's one serialized suite, since the bridge keeps one game for the process.
extension BridgeTests {
    @Test func buildsSettingsAndItsPages() throws {
        let harness = Harness()
        let game = try harness.start().object("game")

        let settings = try game.object("settings")
        let difficulties = try settings.objects("difficulties")
        #expect(difficulties.map { $0.string("id") } == Difficulty.allCases.map(\.rawValue))
        #expect(difficulties.filter { $0["isSelected"] as? Bool == true }.count == 1)
        #expect(settings["difficultyNote"] == nil)
        // A new game hasn't tapped enough for steps (or has no Health Connect on the test machine).
        let steps = try settings.object("steps")
        #expect(["unavailable", "locked"].contains(steps.string("state")))

        let stats = try game.object("stats")
        let ranges = try stats.object("income").objects("ranges")
        #expect(ranges.map { $0.string("id") } == ["day", "week", "month", "all"])
        // No history yet: nothing to draw.
        #expect(ranges.allSatisfy { $0["isDrawable"] as? Bool == false })
        #expect(try stats.objects("rightNow").first?.string("title") == "Balance")
        // Dates go to the app to write in the phone's language.
        let started = try #require(try stats.objects("thisRun").first)
        #expect(started.string("kind") == "dateTime")
        #expect(started["date"] as? Double != nil)
        #expect(try stats.objects("casinoUnplayed").count + stats.objects("arcadeUnplayed").count == MiniGame.allCases.count)
        #expect(try stats.objects("miners").isEmpty)

        let journey = try game.object("journey")
        #expect(try !journey.objects("entries").isEmpty)

        let howToPlay = try game.object("howToPlay")
        #expect(try howToPlay.objects("chapters").map { $0.string("title") } == ["Mining", "Rewards", "Tokens and Games", "Progress", "Beyond the App"])
        #expect(try howToPlay.objects("games").count == MiniGame.allCases.count)
        // Written for Android: nothing about the iPhone's own features.
        let text = String(decoding: try JSONSerialization.data(withJSONObject: howToPlay), as: UTF8.self)
        for word in ["iPhone", "Apple Watch", "Siri", "Live Activity", "iCloud", "Apple Health"] {
            #expect(!text.contains(word), "How to Play mentions \(word)")
        }

        let looks = try game.object("coinLooks")
        let finishes = try looks.objects("finishes")
        #expect(finishes.count == CoinFinish.allCases.count)
        #expect(finishes.first { $0.string("id") == "gold" }?["isUnlocked"] as? Bool == true)
        #expect(finishes.first { $0.string("id") == "aurora" }?.string("requirement") == "50 prestiges")
        #expect(try looks.objects("rims").count == CoinRim.allCases.count)
        #expect(try looks.objects("tapEffects").count == CoinTapEffect.allCases.count)

        let tools = try game.object("testingTools")
        #expect(tools.string("prestigeReady") == "Not yet")
        #expect(tools["hasIncome"] as? Bool == false)
        #expect((tools["games"] as? [String])?.count == MiniGame.allCases.count)
    }

    @Test func picksADifficultyAndChartsIncome() throws {
        let harness = Harness()
        try harness.start()
        try harness.send(["cmd": "foreground"])
        try harness.send(["cmd": "debugAddCoins", "amount": 1_000_000])
        try harness.send(["cmd": "buyMiner", "id": "chromebook", "quantity": 10])
        // An hour of play, sampled every minute.
        for _ in 0..<60 {
            harness.now += 60
            try harness.send(["cmd": "tick", "noGame": true])
        }
        let game = try harness.send(["cmd": "setDifficulty", "id": "easy"]).object("game")
        let difficulties = try game.object("settings").objects("difficulties")
        #expect(difficulties.first { $0["isSelected"] as? Bool == true }?.string("id") == "easy")

        let ranges = try game.object("stats").object("income").objects("ranges")
        let day = try #require(ranges.first { $0.string("id") == "day" })
        #expect(day["isDrawable"] as? Bool == true)
        let points = try #require(day["points"] as? [Double])
        #expect(points.count >= 4 && points.count % 2 == 0)
        // The line ends now, at the coin axis's top or below it.
        let end = try #require(day["end"] as? Double)
        #expect(points[points.count - 2] == end)
        let top = try #require(day["top"] as? Double)
        #expect(points.enumerated().filter { $0.offset % 2 == 1 }.allSatisfy { $0.element <= top })
        #expect(try game.object("stats").objects("miners").first?.string("id") == "chromebook")
    }

    @Test func linearTicksAreRound() {
        #expect(GameSession.linearTicks(top: 115) == [0, 50, 100])
        #expect(GameSession.linearTicks(top: 9) == [0, 5])
        #expect(GameSession.linearTicks(top: 4_000) == [0, 1_000, 2_000, 3_000, 4_000])
        #expect(GameSession.linearTicks(top: 0) == [0])
    }

    @Test func sharesTheWidgetsTimeline() throws {
        let harness = Harness()
        try harness.start()
        try harness.send(["cmd": "foreground"])
        try harness.send(["cmd": "debugAddCoins", "amount": 1_000_000])
        try harness.send(["cmd": "buyMiner", "id": "chromebook", "quantity": 10])
        try harness.send(["cmd": "debugAddOfflineMining", "seconds": 3_600])
        try harness.send(["cmd": "background"])
        let widget = try harness.send(["cmd": "widget", "id": "aurora"]).object("widget")
        // Aurora is locked, so the widget's coin is gold.
        #expect(widget.string("finish") == "gold")
        let moments = try widget.objects("moments")
        #expect(moments.count >= 3)
        #expect(moments.first?["at"] as? Double == harness.now.timeIntervalSince1970)
        #expect(moments.last?["at"] as? Double == widget["miningEndsAt"] as? Double)
        #expect(moments.first?.string("balance") == widget.string("balance"))
        #expect(moments.first?["isMining"] as? Bool == true)
        // The balance grows from moment to moment while the miners earn.
        #expect(moments.first?.string("balance") != moments.last?.string("balance"))
    }

    @Test func unlocksEveryLookForTesting() throws {
        let harness = Harness()
        try harness.start()
        let game = try harness.send(["cmd": "debugUnlockEveryLook"]).object("game")
        #expect(try game.object("coinLooks").objects("finishes").allSatisfy { $0["isUnlocked"] as? Bool == true })
        #expect(try game.object("testingTools")["hasEveryLook"] as? Bool == true)
    }
}
