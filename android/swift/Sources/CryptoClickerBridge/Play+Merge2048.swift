import Foundation
import CryptoClickerKit

// Merge Mining (2048), as iOS's Merge2048View and Merge2048PlayView play it: Classic goes on until
// the board locks up, with tile goals to climb and three undos; the Daily Puzzle gives everyone
// the same start and tiles for the day, in a fixed number of moves, with stars for the score.

/// Merge Mining's start screen: its two ways to play.
struct Merge2048StartView: Encodable {
    let classic: String
    let classicDetail: String
    let daily: String
    let dailyDetail: String
    /// Stars earned today.
    let dailyStars: Int
    let speeds: [ChoiceView]
}

extension GameSession {
    var merge2048StartView: Merge2048StartView {
        let game = state
        let stats = game.stats
        let today = self.today
        let stars = game.merge2048Daily.stars(on: today)
        return Merge2048StartView(
            classic: stats.merge2048Games == 0 ? "Start with a Chromebook or two"
                : "Best \(CoinFormat.grouped(stats.merge2048BestScore)) · top miner: \(Merge2048Game.miner(for: stats.merge2048BestTile).name)",
            classicDetail: "Merge miners as far as you can, with goals to climb and \(Merge2048Game.undosPerGame) undos. Building the Lunar Base (\(CoinFormat.grouped(Merge2048Game.winningValue))) reaches the Moon: a bonus of \(CoinFormat.short(game.merge2048TileBonus)) coins.",
            daily: stars == 0 ? "No stars yet today"
                : "\(stars) of 3 stars today · best \(CoinFormat.grouped(game.merge2048Daily.bestScore(on: today)))",
            dailyDetail: "The same start and miners for everyone today: \(Merge2048Game.dailyMoves) moves, stars at \(Merge2048Play.starScores). Each star pays \(CoinFormat.short(game.merge2048DailyStarReward)) coins the first time today.",
            dailyStars: stars,
            speeds: GameSpeed.allCases.map { ChoiceView(id: $0.rawValue, name: $0.name) })
    }
}

/// One miner tile, keeping its id as it slides so the app can move it.
struct Merge2048TileView: Encodable {
    let id: Int
    let value: Int
    let row: Int
    let column: Int
    let isNew: Bool
    let isMerged: Bool
    let emoji: String
    /// "2,048"
    let label: String
}

/// A tile goal, or the top miner: its picture, value and name.
struct Merge2048MinerView: Encodable {
    let value: Int
    let emoji: String
    let name: String
}

struct Merge2048FrameView: Encodable {
    let state: ArcadeStateView
    /// "Merge Mining", or "Daily Puzzle".
    let title: String
    let isDaily: Bool
    /// The start card's line under the best score.
    let introDetail: String
    /// Stars already earned today (the daily start card).
    let starsToday: Int
    let size: Int
    /// Every tile, then the ones that just merged away (sliding into their partners).
    let tiles: [Merge2048TileView]
    let mergedAway: [Merge2048TileView]
    let score: Int
    let movesLeft: Int?
    let undosLeft: Int
    let canUndo: Bool
    /// Counters the app watches for haptics and animations.
    let slides: Int
    let merges: Int
    let undosUsed: Int
    /// The board is locked: the game ends a moment later, once the last board has been seen.
    let isLocked: Bool
    let top: Merge2048MinerView
    let nextGoal: Merge2048MinerView?
    /// Daily: the stars the score earns now, and the line beside them.
    let stars: Int
    let starLine: String
    /// What ending now pays, and the confirmation's words.
    let worth: Double
    let worthText: String
    let endTitle: String
    let endMessage: String
    /// Points the last slide scored.
    let gained: Int
    /// A tile goal the last slide reached (other than the Lunar Base), with the goal after it.
    let goalReached: Merge2048MinerView?
    let goalAfter: Merge2048MinerView?
    /// The last slide built the first Lunar Base of the game.
    let justWon: Bool
    let tileBonus: String
    /// The stars the finished daily puzzle earned, for the game-over card, and whether the player
    /// ended the game (rather than running out of moves or room).
    let resultStars: Int?
    let endedByPlayer: Bool
    let accessibility: String
}

final class Merge2048Play: PlaySession {
    let game = MiniGame.merge2048
    private let day: String?
    private var engine: Merge2048Game
    private var isPlaying = false
    private var runs = 0
    private var over: GameOverView?
    private var resultStars: Int?
    private var endedByPlayer = false
    private var hasWon = false
    private var slides = 0
    private var gained = 0
    private var goalReached: Int?
    private var justWon = false

    static var starScores: String {
        let scores = Merge2048Game.dailyStarScores.map { CoinFormat.grouped($0) }
        return scores.dropLast().joined(separator: ", ") + " and " + (scores.last ?? "")
    }

    init(_ request: Request, session: GameSession) {
        day = request.options?["mode"] == "daily" ? session.today : nil
        engine = Self.newGame(day: day)
    }

    private static func newGame(day: String?) -> Merge2048Game {
        if let day { return .daily(day: day) }
        var rng = SystemRandomNumberGenerator()
        return Merge2048Game(using: &rng)
    }

    func handle(_ action: String, _ request: Request, session: GameSession) throws -> Bool {
        switch action {
        case "start":
            engine = Self.newGame(day: day)
            over = nil
            resultStars = nil
            hasWon = false
            gained = 0
            goalReached = nil
            justWon = false
            isPlaying = true
            runs += 1
        case "slide":
            guard isPlaying, !engine.isOver, let direction = request.kind.flatMap(Self.direction) else { return true }
            let goal = engine.nextGoal
            let before = engine.score
            guard engine.slide(direction) else { return true }
            slides += 1
            gained = engine.score - before
            goalReached = nil
            justWon = false
            if engine.hasWon && !hasWon {
                hasWon = true
                justWon = true
            } else if let goal, engine.bestTile >= goal, goal != Merge2048Game.winningValue {
                goalReached = goal
            }
        case "undo":
            guard isPlaying, engine.canUndo else { return true }
            _ = engine.undo()
            gained = 0
            goalReached = nil
            justWon = false
        case "end":
            // The player ends it (flag true or missing), or the app ends a locked board.
            endGame(session, byPlayer: request.flag ?? true)
        default:
            return false
        }
        return true
    }

    private static func direction(_ name: String) -> SlideDirection? {
        switch name {
        case "up": .up
        case "down": .down
        case "left": .left
        case "right": .right
        default: nil
        }
    }

    private func endGame(_ session: GameSession, byPlayer: Bool) {
        guard isPlaying else { return }
        isPlaying = false
        endedByPlayer = byPlayer
        goalReached = nil
        justWon = false
        let top = "top miner: \(Merge2048Game.miner(for: engine.bestTile).name)"
        if let day = engine.day {
            let daily = session.finishMerge2048Daily(day: day, score: engine.score, bestTile: engine.bestTile)
            var details = ["\(engine.moves) of \(Merge2048Game.dailyMoves) moves · " + top]
            if daily.newStars > 0 {
                details.append("Includes \(CoinFormat.short(daily.starCoins)) coins for \(daily.newStars) new \(daily.newStars == 1 ? "star" : "stars")")
            } else if daily.stars > 0 {
                details.append("Stars already earned today")
            }
            let title = byPlayer ? "Puzzle Ended" : engine.movesLeft == 0 ? "Out of Moves" : "Boxed In"
            resultStars = daily.stars
            over = gameOverView(title: title, score: engine.score, payout: daily.payout,
                                best: session.game.merge2048Daily.bestScore(on: day), details: details, xp: session.lastArcadeAward)
        } else {
            let payout = session.finishMerge2048(score: engine.score, bestTile: engine.bestTile)
            var details = [top.prefix(1).uppercased() + top.dropFirst()
                           + (engine.undosUsed > 0 ? " · \(engine.undosUsed) \(engine.undosUsed == 1 ? "undo" : "undos")" : "")]
            if payout.tileBonus > 0 {
                details.append("Includes \(CoinFormat.short(payout.tileBonus)) coins for reaching the Moon")
            }
            over = gameOverView(title: byPlayer ? "Well Played" : "Game Over", score: engine.score, payout: payout,
                                best: session.game.stats.merge2048BestScore, details: details, xp: session.lastArcadeAward)
        }
    }

    /// What ending the game now would pay.
    private func worth(_ session: GameSession) -> Double {
        let game = session.game
        if let day = engine.day {
            let stars = Merge2048Game.dailyStars(score: engine.score)
            let newStars = max(0, stars - game.merge2048Daily.stars(on: day))
            return game.arcadeReward(.merge2048, score: engine.score) + Double(newStars) * game.merge2048DailyStarReward
        }
        return game.merge2048Reward(score: engine.score, bestTile: engine.bestTile)
    }

    /// The game so far, held while the app is in the background.
    private var heldRun: ArcadeRun {
        ArcadeRun(game: .merge2048, score: engine.score, detail: engine.bestTile, stage: engine.isDaily ? ArcadeRun.dailyStage : 0)
    }

    func background(session: GameSession) {
        if isPlaying { session.holdArcadeRun(heldRun) }
    }

    func foreground(session: GameSession) {
        if isPlaying { session.releaseArcadeRun() }
    }

    func close(session: GameSession) { endGame(session, byPlayer: true) }

    private static func miner(_ value: Int) -> Merge2048MinerView {
        let miner = Merge2048Game.miner(for: value)
        return Merge2048MinerView(value: value, emoji: miner.emoji, name: miner.name)
    }

    private static func tile(_ tile: Merge2048Game.Tile) -> Merge2048TileView {
        Merge2048TileView(id: tile.id, value: tile.value, row: tile.row, column: tile.column, isNew: tile.isNew, isMerged: tile.isMerged,
                          emoji: Merge2048Game.miner(for: tile.value).emoji, label: CoinFormat.grouped(tile.value))
    }

    func view(session: GameSession) -> PlayView {
        let game = session.game
        let worth = worth(session)
        let stars = Merge2048Game.dailyStars(score: engine.score)
        let best = day.map { game.merge2048Daily.bestScore(on: $0) } ?? game.stats.merge2048BestScore
        let rows = engine.rows.enumerated().map { index, row in
            "Row \(index + 1): " + row.map { value in
                value == 0 ? "empty" : "\(Merge2048Game.miner(for: value).name) \(value)"
            }.joined(separator: ", ")
        }
        var lines = ["Score \(engine.score)"]
        if let left = engine.movesLeft { lines.append("\(left) moves left") }
        let endMessage: String
        if engine.isDaily {
            endMessage = "Your \(CoinFormat.grouped(engine.score)) points earn \(stars) \(stars == 1 ? "star" : "stars") and \(CoinFormat.short(worth)) coins."
        } else {
            endMessage = "You'll collect \(CoinFormat.short(worth)) coins for \(CoinFormat.grouped(engine.score)) points."
        }
        return PlayView(.merge2048, merge2048: Merge2048FrameView(
            state: ArcadeStateView(phase: isPlaying ? "playing" : over == nil ? "ready" : "over", run: runs, best: best, over: over),
            title: engine.isDaily ? "Daily Puzzle" : MiniGame.merge2048.name, isDaily: engine.isDaily,
            introDetail: engine.isDaily ? "\(Merge2048Game.dailyMoves) moves, stars at \(Self.starScores)."
                : "Build the Lunar Base to reach the Moon: +\(CoinFormat.short(game.merge2048TileBonus)) coins.",
            starsToday: day.map { game.merge2048Daily.stars(on: $0) } ?? 0,
            size: Merge2048Game.size, tiles: engine.tiles.map(Self.tile), mergedAway: engine.mergedAway.map(Self.tile),
            score: engine.score, movesLeft: engine.movesLeft, undosLeft: engine.undosLeft, canUndo: engine.canUndo,
            slides: slides, merges: engine.merges, undosUsed: engine.undosUsed, isLocked: isPlaying && engine.isOver,
            top: Self.miner(max(2, engine.bestTile)), nextGoal: engine.nextGoal.map(Self.miner),
            stars: stars,
            starLine: stars < 3 ? "Next star at \(CoinFormat.grouped(Merge2048Game.dailyStarScores[stars]))" : "All three stars!",
            worth: finite(worth), worthText: CoinFormat.short(worth),
            endTitle: engine.isDaily ? "End this puzzle?" : "End this game?", endMessage: endMessage,
            gained: gained, goalReached: goalReached.map(Self.miner),
            goalAfter: goalReached.flatMap { reached in Merge2048Game.goalTiles.first { $0 > reached } }.map(Self.miner),
            justWon: justWon, tileBonus: CoinFormat.short(game.merge2048TileBonus), resultStars: over == nil ? nil : resultStars,
            endedByPlayer: endedByPlayer,
            accessibility: (lines + rows).joined(separator: ". ")))
    }
}
