import Foundation
import CryptoClickerKit

// Pump and Dump, as iOS's PumpDumpView and PumpDumpPlayView play it: coins list in a grid of
// slots; tap them before they're delisted. A run is a series of 30-second rounds, each with a
// score goal and a bonus objective; it ends when a round falls short. The app runs the clock with
// `advance` and sends every finger the moment it lands with `tap`.

/// Pump and Dump's start screen: the three boards with their bests, and the speeds.
struct PumpDumpStartView: Encodable {
    let boards: [PumpBoardView]
    let furthestRound: Int
    let detail: String
    let speeds: [ChoiceView]
}

struct PumpBoardView: Encodable {
    /// "3", "4" or "5"
    let id: String
    /// "3×3"
    let name: String
    let side: Int
    let best: Int
}

extension GameSession {
    var pumpDumpStartView: PumpDumpStartView {
        let game = state
        return PumpDumpStartView(
            boards: PumpDumpGame.Board.allCases.map {
                PumpBoardView(id: String($0.rawValue), name: $0.name, side: $0.side, best: game.pumpDumpBest(on: $0))
            },
            furthestRound: game.stats.pumpDumpBestRound,
            detail: "Tap coins as they list and reach each \(Int(PumpDumpGame.roundLength))-second round's goal. Bigger boards list coins faster and more at once, with bigger goals; their points pay a little less each, so every board pays about the same.",
            speeds: GameSpeed.allCases.map { ChoiceView(id: $0.rawValue, name: $0.name) })
    }
}

/// One slot on the board: what's listed in it, and a red flash after a scam was tapped there.
struct PumpHoleView: Encodable {
    let target: PumpTargetView?
    /// From 1 down to 0.
    let flash: Double
    let label: String
}

struct PumpTargetView: Encodable {
    let id: Int
    /// coin, golden, scam, rug (still a coin, red rim) or rugPulled
    let look: String
    /// A rug pull about to turn: it shakes.
    let warning: Bool
    /// How far it has sunk once its time is up, from 0 to 1.
    let sink: Double
}

/// What a tap or an escape left at a hole for a moment.
struct PumpMarkView: Encodable {
    let id: Int
    let hole: Int
    let text: String
    /// points, golden, penalty, miss or escaped
    let style: String
    /// Seconds since it appeared (it fades over 0.8).
    let age: Double
}

/// A cleared round: what it scored and what comes next.
struct PumpClearedView: Encodable {
    let title: String
    let button: String
    let scored: String
    /// The bonus objective: met (with its bonus), or missed.
    let bonus: String
    let bonusMet: Bool
    let total: String
    let nextGoal: String
    let nextBonus: String
}

struct PumpDumpFrameView: Encodable {
    let state: ArcadeStateView
    /// "Pump and Dump 3×3", and the start card's "3×3 Board".
    let title: String
    let readyTitle: String
    let introNote: String?
    let introDetail: String
    let side: Int
    let holes: [PumpHoleView]
    let marks: [PumpMarkView]
    let score: Int
    /// "×1.3", or "–" without a combo.
    let combo: String
    let timeLeft: Int
    /// A round is running (not the break after one).
    let isRunning: Bool
    let round: Int
    let roundScore: Int
    let goal: Int
    let goalReached: Bool
    let goalText: String
    let objective: String
    /// "2/3", "Done", "Missed" or "Clean so far", and open, done or failed.
    let objectiveStatus: String
    let objectiveState: String
    let objectiveBonus: Int
    /// "5 in a row · ×1.4 points", or "Combo of 7 lost" for a moment after one ends.
    let comboLine: String?
    let comboLost: Bool
    let cleared: PumpClearedView?
    /// Counters the app watches for haptics.
    let hits: Int
    let goldenHits: Int
    let mistakes: Int
    let roundsCleared: Int
    /// The round's clock, for the warning shake.
    let time: Double
}

final class PumpDumpPlay: PlaySession {
    let game = MiniGame.pumpDump
    private let board: PumpDumpGame.Board
    private var speed: GameSpeed
    private var engine: PumpDumpGame
    private var isPlaying = false
    private var runs = 0
    private var over: GameOverView?
    private var rng = SeededGenerator(seed: .random(in: 0...UInt64.max))
    private struct Mark {
        let id: Int
        let hole: Int
        let text: String
        let style: String
        let time: TimeInterval
    }
    private var marks: [Mark] = []
    private var nextMark = 0
    private var lostCombo: (length: Int, time: TimeInterval)?
    private var hits = 0
    private var goldenHits = 0
    private var mistakes = 0
    private var roundsCleared = 0

    init(_ request: Request, session: GameSession) {
        board = request.options?["board"].flatMap(Int.init).flatMap(PumpDumpGame.Board.init(rawValue:)) ?? .three
        speed = request.options?["speed"].flatMap(GameSpeed.init(rawValue:)) ?? .normal
        engine = PumpDumpGame(board: board, speed: speed)
    }

    func handle(_ action: String, _ request: Request, session: GameSession) throws -> Bool {
        switch action {
        case "start":
            speed = request.options?["speed"].flatMap(GameSpeed.init(rawValue:)) ?? speed
            engine = PumpDumpGame(board: board, speed: speed)
            rng = SeededGenerator(seed: .random(in: 0...UInt64.max))
            marks = []
            lostCombo = nil
            over = nil
            isPlaying = true
            runs += 1
        case "advance":
            guard isPlaying, engine.phase == .playing else { return true }
            let breaks = engine.comboBreaks
            engine.advance(by: min(max(request.seconds ?? 0, 0), 0.1), using: &rng)
            for hole in engine.escapedHoles { addMark(hole, "Delisted", "escaped") }
            noteLostCombo(since: breaks)
            marks.removeAll { engine.time - $0.time > 0.8 }
            switch engine.phase {
            case .playing: break
            case .roundCleared: roundsCleared += 1
            case .over: endGame(session)
            }
        case "tap":
            guard isPlaying, engine.phase == .playing, let hole = request.quantity, hole >= 0, hole < engine.holes else { return true }
            let breaks = engine.comboBreaks
            switch engine.tap(hole: hole) {
            case .coin(let points):
                hits += 1
                addMark(hole, "+\(points)", "points")
            case .golden(let points):
                goldenHits += 1
                addMark(hole, "+\(points)", "golden")
            case .scam(let penalty):
                mistakes += 1
                addMark(hole, "−\(penalty)", "penalty")
            case .miss:
                addMark(hole, "✕", "miss")
            }
            noteLostCombo(since: breaks)
        case "nextRound":
            guard isPlaying, engine.phase == .roundCleared else { return true }
            engine.startNextRound()
            marks = []
            lostCombo = nil
        case "end":
            endGame(session)
        default:
            return false
        }
        return true
    }

    private func addMark(_ hole: Int, _ text: String, _ style: String) {
        marks.append(Mark(id: nextMark, hole: hole, text: text, style: style, time: engine.time))
        nextMark += 1
    }

    private func noteLostCombo(since breaks: Int) {
        guard engine.comboBreaks > breaks else { return }
        lostCombo = (engine.lastLostCombo, engine.time)
    }

    private func endGame(_ session: GameSession) {
        guard isPlaying else { return }
        isPlaying = false
        let payout = session.finishPumpDump(score: engine.score, coinsHit: engine.coinsHit, bestCombo: engine.bestCombo,
                                            scamsHit: engine.scamsHit, rounds: engine.round, board: board)
        let accuracy = Int((engine.accuracy * 100).rounded())
        over = gameOverView(title: "Run Over", score: engine.score, payout: payout, best: session.game.pumpDumpBest(on: board), details: [
            "Round \(engine.round): \(CoinFormat.grouped(engine.roundScore)) of \(CoinFormat.grouped(engine.goal)) needed",
            "\(CoinFormat.grouped(engine.coinsHit)) coins · \(engine.goldenHit) golden · \(engine.scamsHit) scam\(engine.scamsHit == 1 ? "" : "s")",
            "Best combo \(engine.bestCombo) · \(accuracy)% accurate · \(engine.escaped) got away",
        ], xp: session.lastArcadeAward)
    }

    /// The game so far, held while the app is in the background.
    private var heldRun: ArcadeRun {
        ArcadeRun(game: .pumpDump, score: engine.score, detail: engine.coinsHit, extra: engine.bestCombo, stage: engine.round,
                  records: .init(scamsHit: engine.scamsHit, board: board.rawValue))
    }

    func background(session: GameSession) {
        if isPlaying { session.holdArcadeRun(heldRun) }
    }

    func foreground(session: GameSession) {
        if isPlaying { session.releaseArcadeRun() }
    }

    func close(session: GameSession) { endGame(session) }

    private func look(_ target: PumpDumpGame.Target) -> String {
        switch target.kind {
        case .coin: "coin"
        case .golden: "golden"
        case .scam: "scam"
        case .rug: target.isScam(at: engine.time) ? "rugPulled" : "rug"
        }
    }

    private func label(_ hole: Int) -> String {
        let place = "Row \(hole / board.side + 1), column \(hole % board.side + 1)"
        guard let target = engine.target(inHole: hole) else { return "\(place): empty" }
        if target.isScam(at: engine.time) { return "\(place): scam token, don't tap" }
        if target.kind == .rug { return target.isWarning(at: engine.time) ? "\(place): rug pull, shaking" : "\(place): coin with a red rim" }
        return "\(place): " + (target.kind == .golden ? "golden coin" : "coin")
    }

    func view(session: GameSession) -> PlayView {
        let game = session.game
        let time = engine.time
        let holes = (0..<engine.holes).map { hole -> PumpHoleView in
            let target = engine.target(inHole: hole).map { target -> PumpTargetView in
                let sink = engine.isSinking(target) ? min(1, (time - target.leavesAt) / PumpDumpGame.sinkTime) : 0
                return PumpTargetView(id: target.id, look: look(target), warning: target.isWarning(at: time), sink: finite(sink))
            }
            let flash = marks.last { $0.hole == hole && $0.style == "penalty" }.map { max(0, 1 - (time - $0.time) / 0.45) } ?? 0
            return PumpHoleView(target: target, flash: finite(flash), label: label(hole))
        }
        let goalReached = engine.roundScore >= engine.goal
        let met = engine.isObjectiveMet && engine.objective != .noMistakes
        let objectiveStatus: String
        if engine.isObjectiveFailed {
            objectiveStatus = "Missed"
        } else if engine.objective == .noMistakes {
            objectiveStatus = "Clean so far"
        } else if engine.isObjectiveMet {
            objectiveStatus = "Done"
        } else {
            let progress = engine.objectiveProgress
            objectiveStatus = "\(progress.current)/\(progress.target)"
        }
        var comboLine: String?
        var comboLost = false
        if let lost = lostCombo, time >= lost.time, time - lost.time < 1.2 {
            comboLine = "Combo of \(lost.length) lost"
            comboLost = true
        } else if engine.combo > 1 {
            comboLine = "\(engine.combo) in a row · \(CoinFormat.multiplier(engine.comboMultiplier)) points"
        }
        var cleared: PumpClearedView?
        if isPlaying && engine.phase == .roundCleared {
            let next = engine.round + 1
            cleared = PumpClearedView(
                title: "Round \(engine.round) Cleared!", button: "Round \(next)",
                scored: "\(CoinFormat.grouped(engine.roundScore)) of \(CoinFormat.grouped(engine.goal)) needed",
                bonus: engine.lastBonus > 0 ? "\(engine.objective.description): +\(engine.lastBonus)" : "Missed: \(engine.objective.description)",
                bonusMet: engine.lastBonus > 0,
                total: "Run total \(CoinFormat.grouped(engine.score)) · best combo \(engine.bestCombo)",
                nextGoal: "Next goal: \(CoinFormat.grouped(engine.goal(forRound: next)))",
                nextBonus: "Bonus: \(PumpDumpGame.objective(for: next).description)")
        }
        let furthest = game.stats.pumpDumpBestRound
        return PlayView(.pumpDump, pumpDump: PumpDumpFrameView(
            state: ArcadeStateView(phase: isPlaying ? "playing" : over == nil ? "ready" : "over", run: runs,
                                   best: game.pumpDumpBest(on: board), over: over),
            title: "\(MiniGame.pumpDump.name) \(board.name)", readyTitle: "\(board.name) Board",
            introNote: furthest > 0 ? "Furthest: round \(furthest)" : nil,
            introDetail: "\(board.holes) slots · \(speed.name) speed · first goal \(CoinFormat.grouped(engine.goal(forRound: 1)))",
            side: board.side, holes: holes,
            marks: marks.map { PumpMarkView(id: $0.id, hole: $0.hole, text: $0.text, style: $0.style, age: finite(time - $0.time)) },
            score: engine.score, combo: engine.combo > 1 ? CoinFormat.multiplier(engine.comboMultiplier) : "–",
            timeLeft: Int(engine.timeLeft.rounded(.up)), isRunning: isPlaying && engine.phase == .playing,
            round: engine.round, roundScore: engine.roundScore, goal: engine.goal, goalReached: goalReached,
            goalText: goalReached ? "Goal reached" : "\(CoinFormat.grouped(engine.roundScore)) / \(CoinFormat.grouped(engine.goal))",
            objective: engine.objective.description, objectiveStatus: objectiveStatus,
            objectiveState: engine.isObjectiveFailed ? "failed" : met ? "done" : "open",
            objectiveBonus: PumpDumpGame.objectiveBonus(round: engine.round),
            comboLine: comboLine, comboLost: comboLost, cleared: cleared,
            hits: hits, goldenHits: goldenHits, mistakes: mistakes, roundsCleared: roundsCleared, time: finite(time)))
    }
}
