import Foundation
import CryptoClickerKit

// Token Swap, as iOS's TokenSwapView and TokenSwapPlayView play it: Classic (a minute on the clock,
// paid per point), the levels (goals in a limited number of moves, up to three stars), the daily
// puzzle, and random levels. The app sends swaps (`swap`, with `from` and `to` as "row,column"),
// then asks for each wave of clearing with `step`, pausing between them so each can be seen; it
// runs the clock with `clock`.

/// A level on the levels page: its number, name and difficulty, and the stars earned.
struct SwapLevelTileView: Encodable {
    let id: Int
    let name: String
    /// easy, medium or hard
    let difficulty: String
    let difficultyName: String
    let stars: Int
    let isOpen: Bool
}

struct SwapChapterView: Encodable {
    let title: String
    let detail: String
    let levels: [SwapLevelTileView]
}

/// Token Swap's hub: Levels, the daily puzzle, random levels and Classic, and the levels page.
struct TokenSwapStartView: Encodable {
    let levels: String
    let levelsDetail: String
    let levelsNote: String
    let nextLevel: Int
    let allWon: Bool
    let daily: String
    let dailyDetail: String
    let dailyNote: String?
    let dailyWon: Bool
    let random: String
    /// What a random level pays, by difficulty (in the order of `difficulties`).
    let randomDetails: [String]
    let difficulties: [ChoiceView]
    let classic: String
    let classicDetail: String
    /// "12 of 108 stars", and the chapters' levels.
    let stars: String
    let chapters: [SwapChapterView]
}

extension GameSession {
    var tokenSwapStartView: TokenSwapStartView {
        let game = state
        let progress = game.tokenSwap
        let all = TokenSwapLevel.all
        let next = TokenSwapLevel.number(progress.nextLevel) ?? all[0]
        let daily = TokenSwapLevel.daily(day: today)
        let allWon = progress.levelsWon == all.count
        let dailyWon = progress.hasWonDaily(day: today)
        let difficulties: [TokenSwapLevel.Difficulty] = [.easy, .medium, .hard]
        let randomWins = game.stats.tokenSwapRandomWins
        return TokenSwapStartView(
            levels: "\(progress.levelsWon) of \(all.count) won · \(progress.totalStars) of \(all.count * 3) stars",
            levelsDetail: allWon ? "Every level won. Replay any of them for three stars."
                : "Next: Level \(next.id), \(next.name). \(next.goals.map(\.description).joined(separator: ", ")) in \(next.moves) moves.",
            levelsNote: "Stars pay coins the first time you earn them.",
            nextLevel: next.id, allWon: allWon,
            daily: dailyWon ? "Solved today" : "Win for \(CoinFormat.short(game.tokenSwapDailyReward)) coins",
            dailyDetail: "\(daily.name): \(daily.goals.map(\.description).joined(separator: ", ")) in \(daily.moves) moves. The same board for everyone today.",
            dailyNote: dailyWon ? "Play again for fun; the reward is once a day." : nil, dailyWon: dailyWon,
            random: randomWins > 0 ? "\(CoinFormat.grouped(randomWins)) won" : "A new level every time",
            randomDetails: difficulties.map {
                "A level made up for you: a random goal, board and obstacles, never the same twice. Every point pays coins, and a win pays \(CoinFormat.short(game.tokenSwapRandomWinBonus($0))) more."
            },
            difficulties: difficulties.map { ChoiceView(id: "\($0.rawValue)", name: $0.name) },
            classic: game.stats.tokenSwapBestScore > 0 ? "Best \(CoinFormat.grouped(game.stats.tokenSwapBestScore))" : "A minute on the clock",
            classicDetail: "Score as much as you can in a minute. Every point pays coins.",
            stars: "\(progress.totalStars) of \(all.count * 3) stars",
            chapters: TokenSwapLevel.chapters.map { chapter in
                let stars = chapter.levels.reduce(0) { $0 + progress.stars(for: $1.id) }
                return SwapChapterView(
                    title: "Chapter \(chapter.number)",
                    detail: "Levels \(chapter.levels.first?.id ?? 0)–\(chapter.levels.last?.id ?? 0) · \(stars) of \(chapter.levels.count * 3) stars",
                    levels: chapter.levels.map {
                        SwapLevelTileView(id: $0.id, name: $0.name, difficulty: TokenSwapPlay.name($0.difficulty), difficultyName: $0.difficulty.name,
                                          stars: progress.stars(for: $0.id), isOpen: progress.isUnlocked($0.id))
                    })
            })
    }
}

/// A tile on the board: its identity (so the app can slide it from cell to cell), where it is, and
/// what it is. A Color Clear and a gold bar have no kind.
struct SwapTileView: Encodable {
    let id: Int
    let row: Int
    let column: Int
    let kind: Int?
    /// rocketAcross, rocketDown, bomb, propeller or colorClear
    let power: String?
    let isGold: Bool
}

/// A cell with an obstacle: ice over its tile (1 or 2 layers), a chain, or a crate (1 to 3 layers).
struct SwapCellView: Encodable {
    let row: Int
    let column: Int
    let ice: Int
    let chained: Bool
    let crate: Int
}

/// A goal, and how far it has come.
struct SwapGoalView: Encodable {
    let description: String
    let target: Int
    let done: Int
    let isScore: Bool
    /// token (with `token`, its id), gold, ice, chain, crate, rocket, bomb, propeller, colorClear,
    /// special or score
    let icon: String
    let token: String?
}

/// A special going off in a wave.
struct SwapBlastView: Encodable {
    let power: String
    let row: Int
    let column: Int
    /// Where a propeller landed.
    let target: [Int]?
    /// Rows (or columns) either side a rocket also cleared, and how far a bomb reached.
    let band: Int
    let radius: Int
    /// Every cell it reached, row, column, row, column…
    let reach: [Int]
}

/// One wave of clearing, numbered within the game, for the board's effects and floating points.
struct SwapWaveView: Encodable {
    let number: Int
    let chain: Int
    let points: Int
    let cleared: [Int]
    let blasts: [SwapBlastView]
    let made: [Int]
    let obstacles: [Int]
    let gold: [Int]
}

/// The start card of a level, the daily puzzle or a random level.
struct SwapIntroView: Encodable {
    let name: String
    /// The level's best stars so far (levels only).
    let stars: Int
    let goals: [SwapGoalView]
    let moves: String
    let difficulty: String
    let difficultyName: String
    let tip: String
    let reward: String
    let isRandom: Bool
}

/// How a level, the daily puzzle or a random level ended.
struct SwapOutcomeView: Encodable {
    let won: Bool
    let title: String
    let button: String
    /// What the button does: next (the next level), another (a new random level) or start.
    let action: String
    let stars: Int
    let score: String
    let bonusLine: String?
    let isNewBest: Bool
    /// "New star", "Today's reward" or "You earned", with the coins; or a note when it paid none.
    let coinsLabel: String?
    let coins: String?
    let note: String?
    /// The goals' progress, shown when it was lost.
    let goals: [SwapGoalView]
    let xp: XPView?
    /// The secondary buttons: Replay, and Levels or Done; a random level has Retry and Done.
    let replay: Bool
    let leave: String
    let isRandom: Bool
}

struct TokenSwapFrameView: Encodable {
    let state: ArcadeStateView
    let title: String
    let readyTitle: String
    let isClassic: Bool
    let intro: SwapIntroView?
    let outcome: SwapOutcomeView?
    let tiles: [SwapTileView]
    let cells: [SwapCellView]
    /// The tokens' ids in kind order, for their pictures.
    let tokens: [String]
    let isResolving: Bool
    let score: Int
    /// The wave on screen while more are coming, for the chain counter; 0 between moves.
    let chain: Int
    let timeLeft: Double
    let timeText: String
    let roundLength: Double
    let movesLeft: Int
    let starScores: [Int]
    let goals: [SwapGoalView]
    /// The move pointed out after a few idle seconds: row, column, row, column.
    let hint: [Int]
    let wave: SwapWaveView?
    /// Swaps made, and swaps refused (not a move), for the app's animations and haptics.
    let swaps: Int
    let refusals: Int
    let accessibility: String
}

final class TokenSwapPlay: PlaySession {
    typealias Position = TokenSwapGame.Position

    enum Route: Equatable {
        case classic
        case level(Int)
        case daily(String)
        case random(UInt64, TokenSwapLevel.Difficulty)
    }

    let game = MiniGame.tokenSwap
    private var route: Route
    private var engine: TokenSwapGame
    private var isPlaying = false
    private var runs = 0
    private var over: GameOverView?
    private var outcome: SwapOutcomeView?
    private var chain = 0
    private var waves = 0
    private var lastWave: SwapWaveView?
    private var idle: TimeInterval = 0
    private var hint: [Position] = []
    private var swaps = 0
    private var refusals = 0

    init(_ request: Request, session: GameSession) {
        let mode = request.options?["mode"] ?? "classic"
        if mode.hasPrefix("level."), let id = Int(mode.dropFirst(6)), TokenSwapLevel.number(id) != nil {
            route = .level(id)
        } else if mode == "daily" {
            route = .daily(session.today)
        } else if mode.hasPrefix("random."), let raw = Int(mode.dropFirst(7)), let difficulty = TokenSwapLevel.Difficulty(rawValue: raw) {
            route = .random(.random(in: 0...UInt64.max), difficulty)
        } else {
            route = .classic
        }
        engine = Self.newGame(route)
    }

    static func name(_ difficulty: TokenSwapLevel.Difficulty) -> String {
        switch difficulty {
        case .easy: "easy"
        case .medium: "medium"
        case .hard: "hard"
        }
    }

    private static func newGame(_ route: Route) -> TokenSwapGame {
        switch route {
        case .level(let id):
            TokenSwapGame(level: TokenSwapLevel.number(id) ?? TokenSwapLevel.all[0], refillSeed: .random(in: 0...UInt64.max))
        case .daily(let day):
            TokenSwapGame(level: TokenSwapLevel.daily(day: day), mode: .daily(day), refillSeed: TokenSwapLevel.dailyRefillSeed(day: day))
        case .random(let seed, let difficulty):
            TokenSwapGame(level: TokenSwapLevel.generated(seed: seed, difficulty: difficulty), refillSeed: .random(in: 0...UInt64.max))
        case .classic:
            TokenSwapGame(seed: .random(in: 0...UInt64.max))
        }
    }

    private var level: TokenSwapLevel? {
        switch route {
        case .level(let id): TokenSwapLevel.number(id)
        case .daily(let day): TokenSwapLevel.daily(day: day)
        case .random(let seed, let difficulty): TokenSwapLevel.generated(seed: seed, difficulty: difficulty)
        case .classic: nil
        }
    }

    /// Resets the board for a new game, waiting on its start card unless `playing`.
    private func reset(playing: Bool) {
        engine = Self.newGame(route)
        over = nil
        outcome = nil
        chain = 0
        lastWave = nil
        idle = 0
        hint = []
        isPlaying = playing
        if playing { runs += 1 }
    }

    private static func position(_ text: String?) -> Position? {
        guard let parts = text?.split(separator: ","), parts.count == 2, let row = Int(parts[0]), let column = Int(parts[1]) else { return nil }
        let position = Position(row: row, column: column)
        return position.isOnBoard ? position : nil
    }

    func handle(_ action: String, _ request: Request, session: GameSession) throws -> Bool {
        switch action {
        case "start":
            reset(playing: true)
        case "swap":
            guard isPlaying, !engine.isResolving, let from = Self.position(request.options?["from"]),
                  let to = Self.position(request.options?["to"]) else { return true }
            idle = 0
            hint = []
            if engine.isValidSwap(from, to) {
                _ = engine.swap(from, to)
                swaps += 1
            } else {
                refusals += 1
            }
        case "step":
            // One wave of clearing; when the last one lands, the game is decided.
            guard isPlaying, engine.isResolving else { return true }
            if let step = engine.resolveStep() {
                waves += 1
                lastWave = wave(step)
                chain = step.chain
            }
            if !engine.isResolving { settle(session) }
        case "clock":
            guard isPlaying else { return true }
            let seconds = min(max(request.seconds ?? 0, 0), 0.2)
            engine.advance(by: seconds)
            idle += seconds
            if idle >= 6, hint.isEmpty, !engine.isResolving, let (a, b) = engine.hint { hint = [a, b] }
            if engine.isClassic && engine.isOver { endClassic(session) }
        case "end":
            end(session)
        case "next":
            // The next level, waiting on its start card.
            guard !isPlaying, case .level(let id) = route, TokenSwapLevel.number(id + 1) != nil else { return true }
            route = .level(id + 1)
            reset(playing: false)
        case "another":
            // A fresh random level at the same difficulty, waiting on its start card.
            guard case .random(_, let difficulty) = route else { return true }
            route = .random(.random(in: 0...UInt64.max), difficulty)
            reset(playing: false)
        default:
            return false
        }
        return true
    }

    /// After the last wave of a move: no chain on screen, and a finished game paid.
    private func settle(_ session: GameSession) {
        chain = 0
        if engine.isClassic {
            if engine.isOver { endClassic(session) }
        } else if engine.phase != .playing {
            finishLevel(session)
        }
    }

    /// The screen went away: a Classic round pays what it scored; a level's falling waves finish,
    /// and one they win (or lose) is settled, while one left halfway just ends.
    private func end(_ session: GameSession) {
        guard isPlaying else { return }
        if engine.isClassic {
            endClassic(session)
        } else {
            _ = engine.resolveAll()
            chain = 0
            if engine.phase != .playing { finishLevel(session) } else { isPlaying = false }
        }
    }

    private func endClassic(_ session: GameSession) {
        guard isPlaying else { return }
        _ = engine.resolveAll() // Waves still falling count.
        isPlaying = false
        chain = 0
        let payout = session.finishTokenSwap(score: engine.score, tokens: engine.tokensCleared, bestChain: engine.bestChain,
                                             blasts: engine.specialsSetOff)
        over = gameOverView(title: "Time's Up", score: engine.score, payout: payout, best: session.game.stats.tokenSwapBestScore,
                            details: ["\(CoinFormat.grouped(engine.tokensCleared)) tokens · \(engine.specialsSetOff) specials · longest chain \(engine.bestChain)"],
                            xp: session.lastArcadeAward)
    }

    /// Pays a finished level, daily puzzle or random level, once.
    private func finishLevel(_ session: GameSession) {
        guard isPlaying, let level else { return }
        isPlaying = false
        let won = engine.phase == .won
        let goals = goalViews(engine.goals)
        let score = CoinFormat.grouped(engine.score)
        let bonusLine = engine.bonusPoints > 0 ? "Includes \(CoinFormat.grouped(engine.bonusPoints)) for moves left" : nil
        switch route {
        case .daily(let day):
            let coins = session.finishTokenSwapDaily(day: day, game: engine)
            outcome = SwapOutcomeView(
                won: won, title: won ? "Puzzle Solved!" : "Out of Moves", button: won ? "Play Again" : "Try Again", action: "start",
                stars: level.stars(won: won, score: engine.score), score: score, bonusLine: bonusLine, isNewBest: false,
                coinsLabel: coins > 0 ? "Today's reward" : nil, coins: coins > 0 ? CoinFormat.short(coins) : nil,
                note: coins > 0 ? nil : won ? "Today's reward was already paid." : nil, goals: goals, xp: xpView(session.lastArcadeAward),
                replay: false, leave: "Done", isRandom: false)
        case .random:
            let coins = session.finishTokenSwapRandom(level, game: engine)
            outcome = SwapOutcomeView(
                won: won, title: won ? "Level Complete!" : "Out of Moves", button: "New Level", action: "another",
                stars: level.stars(won: won, score: engine.score), score: score, bonusLine: nil, isNewBest: false,
                coinsLabel: "You earned", coins: CoinFormat.short(coins), note: nil, goals: goals, xp: xpView(session.lastArcadeAward),
                replay: true, leave: "Done", isRandom: true)
        default:
            let payout = session.finishTokenSwapLevel(level, game: engine)
            let hasNext = TokenSwapLevel.number(level.id + 1) != nil
            outcome = SwapOutcomeView(
                won: won, title: won ? "Level Complete!" : "Out of Moves",
                button: won ? (hasNext ? "Next Level" : "Play Again") : "Try Again", action: won && hasNext ? "next" : "start",
                stars: payout.stars, score: score, bonusLine: bonusLine, isNewBest: payout.isNewBest,
                coinsLabel: payout.coins > 0 ? (payout.newStars == 1 ? "New star" : "New stars") : nil,
                coins: payout.coins > 0 ? CoinFormat.short(payout.coins) : nil,
                note: payout.coins > 0 || !won ? nil : payout.stars < 3 ? "Score more for another star." : "Every star earned.",
                goals: goals, xp: xpView(session.lastArcadeAward), replay: won && hasNext, leave: "Levels", isRandom: false)
        }
    }

    // MARK: Views

    private func goalViews(_ goals: [TokenSwapGame.Goal]) -> [SwapGoalView] {
        goals.map { goal in
            var icon = "score"
            var token: String?
            switch goal {
            case .tokens(let kind, _):
                icon = "token"
                token = TokenSwapGame.tokens[((kind % TokenSwapGame.tokens.count) + TokenSwapGame.tokens.count) % TokenSwapGame.tokens.count].rawValue
            case .ice: icon = "ice"
            case .chains: icon = "chain"
            case .crates: icon = "crate"
            case .gold: icon = "gold"
            case .specials(let kind, _):
                switch kind {
                case .any: icon = "special"
                case .rocket: icon = "rocket"
                case .bomb: icon = "bomb"
                case .propeller: icon = "propeller"
                case .colorClear: icon = "colorClear"
                }
            case .score: icon = "score"
            }
            var isScore = false
            if case .score = goal { isScore = true }
            return SwapGoalView(description: goal.description, target: goal.target, done: engine.progress(goal), isScore: isScore,
                                icon: icon, token: token)
        }
    }

    private func flat(_ positions: some Sequence<Position>) -> [Int] {
        positions.flatMap { [$0.row, $0.column] }
    }

    private func wave(_ step: TokenSwapGame.Step) -> SwapWaveView {
        SwapWaveView(
            number: waves, chain: step.chain, points: step.points, cleared: flat(step.cleared),
            blasts: step.blastList.map { blast in
                let rows = Set(blast.reach.map(\.row)), columns = Set(blast.reach.map(\.column))
                let band: Int
                switch blast.power {
                case .rocketAcross: band = (rows.count - 1) / 2
                case .rocketDown: band = (columns.count - 1) / 2
                default: band = 0
                }
                let radius = blast.reach.map { max(abs($0.row - blast.origin.row), abs($0.column - blast.origin.column)) }.max() ?? 2
                return SwapBlastView(power: blast.power.rawValue, row: blast.origin.row, column: blast.origin.column,
                                     target: blast.target.map { [$0.row, $0.column] }, band: band, radius: radius, reach: flat(blast.reach))
            },
            made: flat(step.madeSpecials), obstacles: flat(step.obstacles.map(\.position)), gold: step.goldCollected)
    }

    private var title: String {
        switch route {
        case .level(let id): "Level \(id)"
        case .daily: "Daily Puzzle"
        case .random: "Random Level"
        case .classic: "Token Swap"
        }
    }

    private func intro(_ session: GameSession) -> SwapIntroView? {
        guard let level else { return nil }
        let game = session.game
        let reward: String
        var stars = 0
        switch route {
        case .random:
            reward = "Every point pays coins, and a win pays \(CoinFormat.short(game.tokenSwapRandomWinBonus(level.difficulty))) more."
        case .daily(let day):
            reward = game.tokenSwap.hasWonDaily(day: day)
                ? "Solved today: this one's for fun." : "Win for \(CoinFormat.short(game.tokenSwapDailyReward)) coins, once today."
        default:
            let earned = game.tokenSwap.stars(for: level.id)
            stars = earned
            if earned >= 3 {
                reward = "All three stars earned."
            } else {
                let left = ((earned + 1)...3).reduce(0.0) { $0 + game.tokenSwapStarReward(level, star: $1) }
                reward = "\(3 - earned) star\(3 - earned == 1 ? "" : "s") left to earn: \(CoinFormat.short(left)) coins."
            }
        }
        var isRandom = false
        if case .random = route { isRandom = true }
        return SwapIntroView(name: level.name, stars: stars, goals: goalViews(level.goals).map {
            SwapGoalView(description: $0.description, target: $0.target, done: 0, isScore: $0.isScore, icon: $0.icon, token: $0.token)
        }, moves: "\(level.moves) moves", difficulty: Self.name(level.difficulty), difficultyName: level.difficulty.name,
                             tip: level.tip, reward: reward, isRandom: isRandom)
    }

    func background(session: GameSession) {
        // Only Classic rounds pay for their points, so only they are held in the background.
        guard isPlaying, engine.isClassic else { return }
        session.holdArcadeRun(ArcadeRun(game: .tokenSwap, score: engine.score, detail: engine.tokensCleared, extra: engine.bestChain,
                                        records: .init(specials: engine.specialsSetOff)))
    }

    func foreground(session: GameSession) {
        if isPlaying && engine.isClassic { session.releaseArcadeRun() }
    }

    func close(session: GameSession) { end(session) }

    func view(session: GameSession) -> PlayView {
        var tiles: [SwapTileView] = []
        var cells: [SwapCellView] = []
        for position in TokenSwapGame.allPositions {
            let cell = engine.cell(at: position)
            if let tile = cell.tile {
                tiles.append(SwapTileView(id: tile.id, row: position.row, column: position.column, kind: tile.kind,
                                          power: tile.power?.rawValue, isGold: tile.isGold))
            }
            if cell.ice > 0 || cell.isChained || cell.crate > 0 {
                cells.append(SwapCellView(row: position.row, column: position.column, ice: cell.ice, chained: cell.isChained, crate: cell.crate))
            }
        }
        let stats = session.game.stats
        var parts = ["Score \(engine.score)"]
        if engine.isClassic {
            parts.append("\(Int(engine.timeLeft.rounded(.up))) seconds left")
        } else {
            parts.append("\(engine.movesLeft ?? 0) moves left")
        }
        return PlayView(.tokenSwap, tokenSwap: TokenSwapFrameView(
            state: ArcadeStateView(phase: isPlaying ? "playing" : over == nil && outcome == nil ? "ready" : "over", run: runs,
                                   best: engine.isClassic ? stats.tokenSwapBestScore : 0, over: over),
            title: title, readyTitle: level == nil ? "Classic" : title, isClassic: engine.isClassic, intro: intro(session), outcome: outcome,
            tiles: tiles, cells: cells, tokens: TokenSwapGame.tokens.map(\.rawValue), isResolving: engine.isResolving,
            score: engine.score, chain: chain, timeLeft: engine.timeLeft, timeText: "\(Int(engine.timeLeft.rounded(.up)))s",
            roundLength: TokenSwapGame.roundLength, movesLeft: engine.movesLeft ?? 0, starScores: level?.starScores ?? [],
            goals: goalViews(engine.goals), hint: isPlaying && !engine.isResolving ? flat(hint) : [], wave: lastWave,
            swaps: swaps, refusals: refusals, accessibility: parts.joined(separator: ", ")))
    }
}
