import Foundation
import CryptoClickerKit

// Block Chain (Tetris), as iOS's TetrisView and TetrisPlayView play it: Endless with gas spikes,
// Block Rush (40 rows against the clock), and Endless with the day's pieces. The app sends the
// controls as they're pressed and runs the clock with `clock`, which drops the piece at the
// level's pace.

/// Block Chain's start screen: its three ways to play and the speeds.
struct TetrisStartView: Encodable {
    let endless: String
    let endlessDetail: String
    let rush: String
    let rushDetail: String
    let todays: String
    let todaysDetail: String
    let speeds: [ChoiceView]
}

extension GameSession {
    var tetrisStartView: TetrisStartView {
        let game = state
        let stats = game.stats
        let blockDay = game.dailyChallenge(today: today).flatMap { $0.kind == .tetris && !$0.isComplete ? $0.goal : nil }
        return TetrisStartView(
            endless: stats.tetrisGames == 0 ? "Start at level 1"
                : "Best \(CoinFormat.grouped(stats.tetrisBestScore)) · level \(CoinFormat.grouped(stats.tetrisBestLevel))",
            endlessDetail: "Mine rows until the stack tops out, faster every 10 rows. Every \(TetrisGame.gasSpikeEvery) pieces a gas spike pushes the stack up a row from below: clear it to collect the fee.",
            rush: stats.tetrisBestSprint > 0
                ? "Fastest \(CoinFormat.stopwatch(stats.tetrisBestSprint)) · \(CoinFormat.grouped(stats.tetrisSprints)) finished"
                : "No run finished yet",
            rushDetail: "Mine \(TetrisGame.sprintLines) rows as fast as you can, with no gas: the record is your time.",
            todays: blockDay.map { "Block Day: \($0)" } ?? "The same pieces for everyone today",
            todaysDetail: "Endless with today's pieces, dealt the same to everyone all day. Scores count toward your Endless best.",
            speeds: GameSpeed.allCases.map { ChoiceView(id: $0.rawValue, name: $0.name) })
    }
}

/// The falling piece: its kind (1 to 7) and its cells, x, y, x, y…
struct TetrisPieceView: Encodable {
    let kind: Int
    let cells: [Int]
}

/// One of the gauges between the score and the well (iOS: GaugeReading).
struct TetrisGaugeView: Encodable {
    /// gas, level, rows or clock
    let id: String
    let text: String
    let short: String
    let progress: Double
    /// gas, danger, cyan or gold
    let tint: String
}

struct TetrisFrameView: Encodable {
    let state: ArcadeStateView
    /// "Block Chain", "Block Rush" or "Today's Pieces".
    let title: String
    let introNote: String?
    let introDetail: String
    let isSprint: Bool
    let width: Int
    let height: Int
    /// The well, row by row from the top: 0 empty, 1 to 7 a settled piece, 8 a gas block.
    let board: [Int]
    let piece: TetrisPieceView?
    /// Where the piece will land, x, y, x, y…
    let ghost: [Int]
    /// The next three pieces, and the held one.
    let queue: [Int]
    let held: Int?
    let canHold: Bool
    let score: Int
    let lines: Int
    let level: Int
    let linesLeft: Int
    /// The Block Rush clock, and the best to show beside the score.
    let elapsed: String
    let best: String?
    let gauges: [TetrisGaugeView]
    /// Rows just cleared, and the banner for a combo, four rows, a gas spike or a new level, each
    /// with a number that changes for each new one.
    let flashRows: [Int]
    let lockID: Int
    let banner: String?
    /// Counters the app watches for haptics.
    let hardDrops: Int
    let gasSpikes: Int
    let isComplete: Bool
}

final class TetrisPlay: PlaySession {
    let game = MiniGame.tetris
    /// endless, sprint or todays
    private let route: String
    private let day: String?
    private var speed: GameSpeed
    private var rng = SeededGenerator(seed: .random(in: 0...UInt64.max))
    private var engine: TetrisGame
    private var isPlaying = false
    private var runs = 0
    private var over: GameOverView?
    private var elapsed: TimeInterval = 0
    private var gravityClock: TimeInterval = 0
    private var hardDrops = 0
    private var flashRows: [Int] = []
    private var lockID = 0
    private var banner: String?

    init(_ request: Request, session: GameSession) {
        let mode = request.options?["mode"] ?? "endless"
        route = ["sprint", "todays"].contains(mode) ? mode : "endless"
        day = route == "todays" ? session.today : nil
        speed = request.options?["speed"].flatMap(GameSpeed.init(rawValue:)) ?? .normal
        var system = SystemRandomNumberGenerator()
        engine = TetrisGame(mode: route == "sprint" ? .sprint(lines: TetrisGame.sprintLines) : .endless, using: &system)
    }

    private var mode: TetrisGame.Mode { route == "sprint" ? .sprint(lines: TetrisGame.sprintLines) : .endless }

    func handle(_ action: String, _ request: Request, session: GameSession) throws -> Bool {
        switch action {
        case "start":
            speed = request.options?["speed"].flatMap(GameSpeed.init(rawValue:)) ?? speed
            rng = SeededGenerator(seed: day.map(GameState.dailyChallengeSeed(day:)) ?? .random(in: 0...UInt64.max))
            engine = TetrisGame(mode: mode, speed: speed, using: &rng)
            over = nil
            elapsed = 0
            gravityClock = 0
            hardDrops = 0
            flashRows = []
            banner = nil
            isPlaying = true
            runs += 1
        case "clock":
            // The app's clock: the Block Rush timer, and gravity at the level's pace.
            guard isPlaying else { return true }
            let delta = min(max(request.seconds ?? 0, 0), 0.25)
            elapsed += delta
            gravityClock += delta
            if gravityClock >= engine.gravityInterval {
                gravityClock = 0
                step(session) { $0.tick(using: &$1) }
            }
        case "left":
            step(session) { game, _ in _ = game.moveLeft() }
        case "right":
            step(session) { game, _ in _ = game.moveRight() }
        case "rotate":
            step(session) { game, _ in _ = game.rotate() }
        case "soft":
            step(session) { game, rng in game.softDrop(using: &rng) }
        case "hard":
            guard isPlaying else { return true }
            step(session) { game, rng in game.hardDrop(using: &rng) }
            hardDrops += 1
        case "hold":
            step(session) { game, rng in _ = game.hold(using: &rng) }
        case "end":
            endGame(session)
        default:
            return false
        }
        return true
    }

    private func step(_ session: GameSession, _ action: (inout TetrisGame, inout SeededGenerator) -> Void) {
        guard isPlaying else { return }
        let before = (lines: engine.lines, level: engine.level, pieces: engine.pieces, gas: engine.gasSpikes)
        action(&engine, &rng)
        if engine.pieces != before.pieces {
            noteLock(linesBefore: before.lines, levelBefore: before.level, gasBefore: before.gas)
        }
        if engine.isOver { endGame(session) }
    }

    /// Flashes cleared rows and calls out combos, four-row clears, gas spikes and new levels.
    private func noteLock(linesBefore: Int, levelBefore: Int, gasBefore: Int) {
        let cleared = engine.lines - linesBefore
        var text: String?
        if cleared > 0 {
            if engine.level > levelBefore && engine.mode == .endless {
                text = "Level \(engine.level)!"
            } else if cleared >= 4 {
                text = "FULL BLOCK!"
            } else if engine.combo >= 1 {
                text = "Combo ×\(engine.combo + 1)"
            }
        }
        if engine.gasSpikes > gasBefore && !engine.isOver {
            text = "Gas spike!"
        }
        guard text != nil || cleared > 0 else { return }
        flashRows = cleared > 0 ? engine.clearedRows : []
        banner = text
        lockID += 1
    }

    private func endGame(_ session: GameSession) {
        guard isPlaying else { return }
        isPlaying = false
        let sprintTime: TimeInterval? = engine.isComplete ? max(elapsed, 0.1) : nil
        let payout = session.finishTetris(score: engine.score, lines: engine.lines, rewardPoints: engine.rewardPoints,
                                          level: engine.level, bestCombo: engine.bestCombo, tetrises: engine.tetrises,
                                          sprintTime: sprintTime)
        var details: [String] = []
        if case .sprint(let lines) = engine.mode {
            details.append(engine.isComplete
                           ? "\(lines) rows in \(CoinFormat.stopwatch(elapsed))" + (payout.isNewBest ? " · fastest yet" : "")
                           : "\(engine.lines) of \(lines) rows in \(CoinFormat.stopwatch(elapsed))")
        } else {
            let gas = engine.gasRowsCleared
            details.append("\(CoinFormat.grouped(engine.lines)) rows · level \(engine.level)"
                           + (gas > 0 ? " · \(gas) gas row\(gas == 1 ? "" : "s")" : ""))
        }
        details.append("Best combo \(max(0, engine.bestCombo)) · \(engine.tetrises) Full Block\(engine.tetrises == 1 ? "" : "s")")
        let title: String
        if case .sprint = engine.mode { title = engine.isComplete ? "Rush Done" : "Topped Out" } else { title = "Game Over" }
        over = gameOverView(title: title, score: engine.score, payout: payout, best: session.game.stats.tetrisBestScore,
                            details: details, xp: session.lastArcadeAward)
    }

    /// The game so far, held while the app is in the background.
    private var heldRun: ArcadeRun {
        ArcadeRun(game: .tetris, score: engine.score, detail: engine.lines, extra: engine.rewardPoints,
                  records: .init(level: engine.level, bestCombo: engine.bestCombo, tetrises: engine.tetrises))
    }

    func background(session: GameSession) {
        if isPlaying { session.holdArcadeRun(heldRun) }
    }

    func foreground(session: GameSession) {
        if isPlaying { session.releaseArcadeRun() }
    }

    func close(session: GameSession) { endGame(session) }

    /// The gauges: the next gas spike and the next level in Endless, the rows to go and the clock
    /// against the best in Block Rush.
    private func gauges(_ session: GameSession) -> [TetrisGaugeView] {
        var gauges: [TetrisGaugeView] = []
        if engine.mode == .endless {
            if let left = engine.piecesUntilGasSpike {
                gauges.append(TetrisGaugeView(
                    id: "gas", text: left == 1 ? "Gas spike next piece" : "Gas spike in \(left) pieces", short: "\(left)",
                    progress: Double(TetrisGame.gasSpikeEvery - left) / Double(TetrisGame.gasSpikeEvery),
                    tint: left <= 3 ? "danger" : "gas"))
            }
            let rows = 10 - engine.lines % 10
            gauges.append(TetrisGaugeView(
                id: "level", text: rows == 1 ? "1 row to level \(engine.level + 1)" : "\(rows) rows to level \(engine.level + 1)",
                short: "Lv \(engine.level + 1)", progress: Double(engine.lines % 10) / 10, tint: "cyan"))
        } else {
            let total = engine.lines + engine.linesLeft
            let best = session.game.stats.tetrisBestSprint
            gauges.append(TetrisGaugeView(
                id: "rows", text: "\(engine.linesLeft) of \(total) rows to go", short: "\(engine.linesLeft)",
                progress: total > 0 ? Double(engine.lines) / Double(total) : 0, tint: "cyan"))
            gauges.append(TetrisGaugeView(
                id: "clock", text: best > 0 ? "Best Rush \(CoinFormat.stopwatch(best))" : "No Rush finished yet",
                short: best > 0 ? CoinFormat.stopwatch(best) : "–", progress: best > 0 ? min(1, elapsed / best) : 0,
                tint: best > 0 && elapsed > best ? "danger" : "gold"))
        }
        return gauges
    }

    func view(session: GameSession) -> PlayView {
        let stats = session.game.stats
        let isSprint = route == "sprint"
        let introDetail: String
        switch route {
        case "sprint":
            introDetail = "Mine \(TetrisGame.sprintLines) rows · \(speed.name) speed"
        case "todays":
            let goal = day.flatMap { session.game.dailyChallenge(today: $0) }.flatMap { $0.kind == .tetris ? $0.goal : nil }
            introDetail = "Everyone gets the same pieces today." + (goal.map { " Daily challenge: \($0)." } ?? "") + " \(speed.name) speed."
        default:
            introDetail = "Gas spikes every \(TetrisGame.gasSpikeEvery) pieces · \(speed.name) speed"
        }
        let best: String?
        if !isSprint {
            best = CoinFormat.grouped(stats.tetrisBestScore)
        } else {
            best = stats.tetrisBestSprint > 0 ? CoinFormat.stopwatch(stats.tetrisBestSprint) : nil
        }
        return PlayView(.tetris, tetris: TetrisFrameView(
            state: ArcadeStateView(phase: isPlaying ? "playing" : over == nil ? "ready" : "over", run: runs,
                                   best: isSprint ? 0 : stats.tetrisBestScore, over: over),
            title: route == "sprint" ? "Block Rush" : route == "todays" ? "Today's Pieces" : MiniGame.tetris.name,
            introNote: isSprint ? (stats.tetrisBestSprint > 0 ? "Fastest \(CoinFormat.stopwatch(stats.tetrisBestSprint))" : "No run finished yet") : nil,
            introDetail: introDetail, isSprint: isSprint, width: TetrisGame.width, height: engine.height,
            board: engine.board,
            piece: engine.piece.map { TetrisPieceView(kind: $0.kind.rawValue, cells: flat($0.cells.filter { $0.y >= 0 })) },
            ghost: engine.ghost.map { flat($0.cells.filter { $0.y >= 0 }) } ?? [],
            queue: engine.queue.prefix(3).map(\.rawValue), held: engine.held?.rawValue, canHold: engine.canHold,
            score: engine.score, lines: engine.lines, level: engine.level, linesLeft: engine.linesLeft,
            elapsed: CoinFormat.stopwatch(elapsed), best: best, gauges: gauges(session),
            flashRows: flashRows, lockID: lockID, banner: banner,
            hardDrops: hardDrops, gasSpikes: engine.gasSpikes, isComplete: engine.isComplete))
    }
}
