import Foundation
import Testing
@testable import CryptoClickerBridge
import CryptoClickerKit

/// The arcade games' play sessions, driven as the Android screens drive them. In the bridge's one
/// serialized suite, since the bridge keeps one game for the process.
extension BridgeTests {
    private func frame(_ response: [String: Any], _ game: String) throws -> [String: Any] {
        try response.object("play").object(game)
    }

    /// Slides each way until one moves the board; returns the frame after it.
    private func slideOnce(_ harness: Harness, slidesBefore: Int) throws -> [String: Any] {
        var latest: [String: Any] = [:]
        for direction in ["left", "right", "up", "down"] {
            latest = try frame(harness.send(["cmd": "play.slide", "kind": direction]), "merge2048")
            if latest["slides"] as? Int == slidesBefore + 1 { return latest }
        }
        Issue.record("No slide moved the board")
        return latest
    }

    @Test func playsTodaysMergePuzzle() throws {
        let harness = Harness()
        try harness.start()
        var merge = try frame(harness.send(["cmd": "play.open", "id": "merge2048", "options": ["mode": "daily"]]), "merge2048")
        #expect(try merge.object("state").string("phase") == "ready")
        #expect(merge.string("title") == "Daily Puzzle")
        #expect(merge["isDaily"] as? Bool == true)
        merge = try frame(harness.send(["cmd": "play.start"]), "merge2048")
        #expect(try merge.objects("tiles").count == 2)
        #expect(merge["movesLeft"] as? Int == Merge2048Game.dailyMoves)
        // Everyone's puzzle starts the same today.
        let start = Merge2048Game.daily(day: try #require(Bridge.session).today)
        #expect(try merge.objects("tiles").compactMap { $0["value"] as? Int }.sorted() == start.tiles.map(\.value).sorted())

        merge = try slideOnce(harness, slidesBefore: 0)
        #expect(merge["movesLeft"] as? Int == Merge2048Game.dailyMoves - 1)
        #expect(merge.string("starLine") == "Next star at 1,400")

        merge = try frame(harness.send(["cmd": "play.end"]), "merge2048")
        let state = try merge.object("state")
        #expect(state.string("phase") == "over")
        #expect(try state.object("over").string("title") == "Puzzle Ended")
        #expect(merge["resultStars"] as? Int == 0)
        #expect(merge["endedByPlayer"] as? Bool == true)
    }

    @Test func undoTakesAMergeSlideBack() throws {
        let harness = Harness()
        try harness.start()
        try harness.send(["cmd": "play.open", "id": "merge2048", "options": ["mode": "classic"]])
        var merge = try frame(harness.send(["cmd": "play.start"]), "merge2048")
        func board(_ frame: [String: Any]) throws -> [String] {
            try frame.objects("tiles").map { "\($0["row"] ?? "")-\($0["column"] ?? "")-\($0["value"] ?? "")" }.sorted()
        }
        let before = try board(merge)
        #expect(merge["undosLeft"] as? Int == Merge2048Game.undosPerGame)
        #expect(merge["canUndo"] as? Bool == false)
        merge = try slideOnce(harness, slidesBefore: 0)
        #expect(merge["canUndo"] as? Bool == true)
        merge = try frame(harness.send(["cmd": "play.undo"]), "merge2048")
        #expect(merge["undosLeft"] as? Int == Merge2048Game.undosPerGame - 1)
        #expect(try board(merge) == before)
        // Leaving the screen ends the game, which pays.
        try harness.send(["cmd": "play.close"])
        #expect(Bridge.session?.game.stats.merge2048Games == 1)
    }

    @Test func playsAPumpAndDumpRun() throws {
        let harness = Harness()
        try harness.start()
        var pump = try frame(harness.send(["cmd": "play.open", "id": "pumpDump", "options": ["board": "4", "speed": "normal"]]), "pumpDump")
        #expect(pump.string("readyTitle") == "4×4 Board")
        #expect(pump["side"] as? Int == 4)
        pump = try frame(harness.send(["cmd": "play.start"]), "pumpDump")
        #expect(pump["isRunning"] as? Bool == true)
        #expect(try pump.objects("holes").count == 16)
        // A few seconds of the round, a tenth at a time: coins list.
        var listed: Int?
        for _ in 0..<40 {
            pump = try frame(harness.send(["cmd": "play.advance", "seconds": 0.1]), "pumpDump")
            listed = try pump.objects("holes").firstIndex { $0["target"] != nil }
            if listed != nil { break }
        }
        let hole = try #require(listed)
        pump = try frame(harness.send(["cmd": "play.tap", "quantity": hole]), "pumpDump")
        #expect(try pump.objects("marks").count == 1)
        #expect((pump["time"] as? Double ?? 0) > 0)
        // Leaving pays the run.
        pump = try frame(harness.send(["cmd": "play.end"]), "pumpDump")
        #expect(try pump.object("state").string("phase") == "over")
        #expect(try pump.object("state").object("over").string("title") == "Run Over")
        #expect(Bridge.session?.game.stats.pumpDumpBestRound == 1)
    }

    @Test func playsTokenSwap() throws {
        let harness = Harness()
        try harness.start()
        var swap = try frame(harness.send(["cmd": "play.open", "id": "tokenSwap", "options": ["mode": "classic"]]), "tokenSwap")
        #expect(swap["isClassic"] as? Bool == true)
        swap = try frame(harness.send(["cmd": "play.start"]), "tokenSwap")
        #expect(try swap.objects("tiles").count == 64)
        // Tokens that aren't neighbors don't swap.
        swap = try frame(harness.send(["cmd": "play.swap", "options": ["from": "0,0", "to": "5,5"]]), "tokenSwap")
        #expect(swap["refusals"] as? Int == 1)
        #expect(swap["swaps"] as? Int == 0)
        // After six idle seconds a move is pointed out: make it, and clear wave after wave.
        for _ in 0..<35 { swap = try frame(harness.send(["cmd": "play.clock", "seconds": 0.2]), "tokenSwap") }
        let hint = try #require(swap["hint"] as? [Int])
        #expect(hint.count == 4)
        swap = try frame(harness.send(["cmd": "play.swap", "options": ["from": "\(hint[0]),\(hint[1])", "to": "\(hint[2]),\(hint[3])"]]), "tokenSwap")
        #expect(swap["swaps"] as? Int == 1)
        #expect(swap["isResolving"] as? Bool == true)
        var steps = 0
        while swap["isResolving"] as? Bool == true, steps < 60 {
            swap = try frame(harness.send(["cmd": "play.step"]), "tokenSwap")
            steps += 1
        }
        #expect(steps >= 1)
        #expect(swap["isResolving"] as? Bool == false)
        #expect((swap["score"] as? Int ?? 0) > 0)
        #expect((try swap.object("wave")["number"] as? Int ?? 0) >= 1)
        swap = try frame(harness.send(["cmd": "play.end"]), "tokenSwap")
        #expect(try swap.object("state").object("over").string("title") == "Time's Up")
        // A level waits on its start card with its goals, then plays with its moves.
        var level = try frame(harness.send(["cmd": "play.open", "id": "tokenSwap", "options": ["mode": "level.1"]]), "tokenSwap")
        #expect(level.string("title") == "Level 1")
        #expect(try level.object("intro").string("name")?.isEmpty == false)
        level = try frame(harness.send(["cmd": "play.start"]), "tokenSwap")
        #expect((level["movesLeft"] as? Int ?? 0) > 0)
        #expect(try !level.objects("goals").isEmpty)
    }

    @Test func playsBubbleMarket() throws {
        let harness = Harness()
        try harness.start()
        let options = ["mode": "todays", "speed": "normal", "aim": "full"]
        var bubble = try frame(harness.send(["cmd": "play.open", "id": "bubbleBlaster", "options": options]), "bubbleBlaster")
        #expect(bubble.string("title") == "Today's Market")
        // Today's market starts the same every time.
        func layout(_ frame: [String: Any]) throws -> [String] {
            try frame.objects("bubbles").map { "\($0["x"] ?? 0),\($0["y"] ?? 0),\($0["color"] ?? 0)" }
        }
        bubble = try frame(harness.send(["cmd": "play.start"]), "bubbleBlaster")
        let first = try layout(bubble)
        #expect(!first.isEmpty)
        bubble = try frame(harness.send(["cmd": "play.start"]), "bubbleBlaster")
        #expect(try layout(bubble) == first)
        // Aiming shows the guide and where the bubble will stick.
        bubble = try frame(harness.send(["cmd": "play.aim", "amount": Double.pi / 2]), "bubbleBlaster")
        #expect((bubble["guide"] as? [Double])?.count ?? 0 >= 4)
        #expect(bubble["landing"] as? [Double] != nil)
        // A swap trades the loaded and next bubbles.
        let loaded = bubble["current"] as? Int, next = bubble["next"] as? Int
        bubble = try frame(harness.send(["cmd": "play.swap"]), "bubbleBlaster")
        #expect(bubble["current"] as? Int == next)
        #expect(bubble["next"] as? Int == loaded)
        // Firing sends it up, puts the guide away, and the clock flies it until it sticks.
        bubble = try frame(harness.send(["cmd": "play.fire", "amount": Double.pi / 2]), "bubbleBlaster")
        #expect(bubble["shot"] != nil)
        #expect(bubble["shots"] as? Int == 1)
        #expect((bubble["guide"] as? [Double])?.isEmpty == true)
        for _ in 0..<40 { bubble = try frame(harness.send(["cmd": "play.frame", "seconds": 0.05]), "bubbleBlaster") }
        #expect(bubble["shot"] == nil)
        bubble = try frame(harness.send(["cmd": "play.end"]), "bubbleBlaster")
        #expect(try bubble.object("state").object("over").string("title") == "Market Crashed")
    }

    @Test func playsScamInvaders() throws {
        let harness = Harness()
        try harness.start()
        let options = ["waves": "classic", "start": "1", "difficulty": "regular"]
        var invaders = try frame(harness.send(["cmd": "play.open", "id": "invaders", "options": options]), "invaders")
        #expect(invaders.string("title") == "Scam Invaders")
        #expect(invaders.string("readyTitle") == "Wave 1")
        // The field behind the start card shows the first wave: the classic formation.
        #expect(try invaders.objects("invaders").count == InvadersGame.rows * InvadersGame.columns)
        invaders = try frame(harness.send(["cmd": "play.start"]), "invaders")
        #expect(invaders.string("phase") == "incoming")
        #expect(try invaders.object("banner").string("title") == "Wave 1")
        // Holding a finger down moves the ship to it and fires once the wave marches.
        for _ in 0..<60 {
            invaders = try frame(harness.send(["cmd": "play.frame", "seconds": 0.05, "amount": 0.3, "flag": true]), "invaders")
        }
        #expect(invaders.string("phase") == "playing")
        #expect(invaders["tick"] as? Int == 60)
        #expect(invaders["isFiring"] as? Bool == true)
        let ship = try #require(invaders["ship"] as? [Double])
        #expect(abs(ship[0] + ship[2] / 2 - 0.3) < 0.001)
        let shots = (invaders["shots"] as? [Double] ?? []).count / 2
        #expect(shots > 0 || (invaders["invadersDestroyed"] as? Int ?? 0) > 0)
        invaders = try frame(harness.send(["cmd": "play.end"]), "invaders")
        #expect(try invaders.object("state").object("over").string("title") == "Game Over")
        #expect(invaders["banner"] == nil || invaders["banner"] is NSNull)
    }

    @Test func playsHashSmash() throws {
        let harness = Harness()
        try harness.start()
        let options = ["levels": "classic", "start": "1", "difficulty": "regular"]
        var smash = try frame(harness.send(["cmd": "play.open", "id": "brickBreaker", "options": options]), "brickBreaker")
        #expect(smash.string("title") == "Hash Smash")
        #expect(smash.string("readyTitle") == "Level 1")
        smash = try frame(harness.send(["cmd": "play.start"]), "brickBreaker")
        #expect(smash.string("phase") == "serving")
        #expect(try smash.objects("bricks").isEmpty == false)
        // The paddle follows the finger, and a waiting ball rides along.
        smash = try frame(harness.send(["cmd": "play.move", "amount": 0.25]), "brickBreaker")
        let paddle = try #require(smash["paddle"] as? [Double])
        #expect(abs(paddle[0] + paddle[2] / 2 - 0.25) < 0.001)
        let ball = try #require(smash["balls"] as? [Double])
        #expect(abs(ball[0] - 0.25) < 0.001)
        // The clock leaves a waiting ball be; serving sends it up the field.
        smash = try frame(harness.send(["cmd": "play.frame", "seconds": 0.05]), "brickBreaker")
        #expect(smash["balls"] as? [Double] == ball)
        smash = try frame(harness.send(["cmd": "play.launch"]), "brickBreaker")
        #expect(smash.string("phase") == "playing")
        for _ in 0..<20 { smash = try frame(harness.send(["cmd": "play.frame", "seconds": 0.05]), "brickBreaker") }
        let moved = try #require(smash["balls"] as? [Double])
        #expect(moved[1] < ball[1])
        smash = try frame(harness.send(["cmd": "play.end"]), "brickBreaker")
        #expect(try smash.object("state").object("over").string("title") == "Game Over")
        // A start past the levels reached is held to them.
        let later = try frame(harness.send(["cmd": "play.open", "id": "brickBreaker", "options": ["levels": "classic", "start": "9"]]),
                              "brickBreaker")
        #expect(later.string("readyTitle") == "Level 1")
    }

    @Test func playsBlockChain() throws {
        let harness = Harness()
        try harness.start()
        var tetris = try frame(harness.send(["cmd": "play.open", "id": "tetris", "options": ["mode": "sprint", "speed": "normal"]]), "tetris")
        #expect(tetris.string("title") == "Block Rush")
        #expect(tetris["isSprint"] as? Bool == true)
        tetris = try frame(harness.send(["cmd": "play.start"]), "tetris")
        #expect(tetris["width"] as? Int == TetrisGame.width)
        #expect((tetris["board"] as? [Int])?.count == TetrisGame.width * (tetris["height"] as? Int ?? 0))
        #expect((tetris["queue"] as? [Int])?.count == 3)
        let piece = try tetris.object("piece")
        #expect((piece["cells"] as? [Int])?.count == 8)
        // A force drop settles the piece at its ghost and brings the next one.
        let ghost = try #require(tetris["ghost"] as? [Int])
        tetris = try frame(harness.send(["cmd": "play.hard"]), "tetris")
        #expect(tetris["hardDrops"] as? Int == 1)
        let board = try #require(tetris["board"] as? [Int])
        for index in stride(from: 0, to: ghost.count, by: 2) {
            #expect(board[ghost[index + 1] * TetrisGame.width + ghost[index]] == piece["kind"] as? Int)
        }
        // The clock runs the Block Rush timer.
        let clock = tetris.string("elapsed")
        for _ in 0..<10 { tetris = try frame(harness.send(["cmd": "play.clock", "seconds": 0.2]), "tetris") }
        #expect(tetris.string("elapsed") != clock)
        tetris = try frame(harness.send(["cmd": "play.end"]), "tetris")
        #expect(try tetris.object("state").object("over").string("title") == "Topped Out")
    }

    @Test func playsHashChain() throws {
        let harness = Harness()
        try harness.start()
        var snake = try frame(harness.send(["cmd": "play.open", "id": "snake", "options": ["mode": "classic", "arena": "open"]]), "snake")
        #expect(try snake.object("state").string("phase") == "ready")
        snake = try frame(harness.send(["cmd": "play.start"]), "snake")
        #expect(try snake.object("state").string("phase") == "playing")
        let body = try #require(snake["body"] as? [Int])
        #expect(body.count >= 2 && body.count % 2 == 0)
        snake = try frame(harness.send(["cmd": "play.step"]), "snake")
        #expect(snake["body"] as? [Int] != body)
        snake = try frame(harness.send(["cmd": "play.end"]), "snake")
        #expect(try snake.object("state").string("phase") == "over")
        #expect(try snake.object("state").object("over").string("title") == "Game Over")
    }
}
