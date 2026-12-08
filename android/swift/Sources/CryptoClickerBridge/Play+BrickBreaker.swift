import Foundation
import CryptoClickerKit

// Hash Smash (Brick Breaker), as iOS's BrickBreakerView and BrickBreakerPlayView play it: the
// classic levels or random walls, from any level reached, at a difficulty. The app runs the
// physics with `frame` on the display's clock, moves the paddle with `move` (in field units, 0 to
// 1 across) and serves with `launch`.

/// Hash Smash's start screen.
struct BrickBreakerStartView: Encodable {
    let levels: String
    let levelsDetail: String
    /// The best classic level, the furthest a game can start, and how often the whale comes.
    let bestLevel: Int
    let startLevels: Int
    let bossEvery: Int
    let random: String
    let randomDetail: String
    let difficulties: [ChoiceView]
    /// What each difficulty does, in the same order.
    let summaries: [String]
    /// A game started at level `n` pays `1 / (1 + slope × (n − 1))` of its points.
    let startPaySlope: Double
}

extension GameSession {
    var brickBreakerStartView: BrickBreakerStartView {
        let game = state
        let stats = game.stats
        let bosses = stats.brickBreakerBosses
        return BrickBreakerStartView(
            levels: stats.brickBreakerClassicBestLevel == 0 ? "Start at level 1"
                : "Best: level \(CoinFormat.grouped(stats.brickBreakerClassicBestLevel)) · \(CoinFormat.grouped(bosses)) whale\(bosses == 1 ? "" : "s") beaten",
            levelsDetail: "The classic walls: cold storage, liquidation and airdrop blocks, and the whale every fifth level.",
            bestLevel: stats.brickBreakerClassicBestLevel, startLevels: game.brickBreakerStartLevels.upperBound,
            bossEvery: BrickBreakerGame.bossEvery,
            random: "A new wall every level",
            randomDetail: "A new wall every level, never the same twice. The whale still comes every fifth level.",
            difficulties: ArcadeDifficulty.allCases.map { ChoiceView(id: $0.rawValue, name: $0.name) },
            summaries: ArcadeDifficulty.allCases.map(\.brickBreakerSummary),
            startPaySlope: Tuning.brickBreakerStartPaySlope)
    }
}

/// A block on the wall: where it is (field units), its row for its colour, and what it is.
struct BrickView: Encodable {
    let id: Int
    let row: Int
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    /// normal, armored, explosive or bonus
    let kind: String
    let hitsLeft: Int
}

/// The whale every fifth level.
struct BrickBossView: Encodable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let hitsLeft: Int
    let maxHits: Int
}

/// A falling power-up capsule.
struct BrickCapsuleView: Encodable {
    let id: Int
    /// multiBall, widePaddle, slowBall or laser
    let kind: String
    let x: Double
    let y: Double
}

/// A power-up running: extra balls (with their count), or a timed one with the share left.
struct BrickEffectView: Encodable {
    /// multiBall, widePaddle, slowBall, laser, or shrunk for the shrunk paddle
    let id: String
    let name: String
    let share: Double?
    let label: String?
}

struct BrickFrameView: Encodable {
    let state: ArcadeStateView
    /// "Hash Smash" or "Random Walls", and the start card's "Level 3".
    let title: String
    let readyTitle: String
    let introDetail: String
    /// The field, in field units: 1 across, 1.5 down.
    let width: Double
    let height: Double
    let bricks: [BrickView]
    let boss: BrickBossView?
    let capsules: [BrickCapsuleView]
    /// Laser bolts and the whale's dumps, x, y, x, y…
    let bolts: [Double]
    let debris: [Double]
    /// The paddle: x, y, width, height.
    let paddle: [Double]
    let isShrunk: Bool
    let laser: Bool
    /// The balls, x, y, x, y…, and their radius.
    let balls: [Double]
    let ballRadius: Double
    /// serving, playing or over
    let phase: String
    let score: Int
    let level: Int
    let isBossLevel: Bool
    let lives: Int
    let totalLives: Int
    let effects: [BrickEffectView]
    /// Where blocks just blew up (0 to 1 across and down the field), for confetti.
    let explosions: [Double]
    /// Counters the app watches for haptics.
    let bricksBroken: Int
    let paddleHits: Int
    let explosionCount: Int
    let bossHits: Int
    let powerUpsCaught: Int
    let bossesDefeated: Int
    let accessibility: String
}

final class BrickBreakerPlay: PlaySession {
    let game = MiniGame.brickBreaker
    private let levels: BrickBreakerGame.LevelStyle
    private let startLevel: Int
    private var difficulty: ArcadeDifficulty
    private var engine: BrickBreakerGame
    private var isPlaying = false
    private var runs = 0
    private var over: GameOverView?

    init(_ request: Request, session: GameSession) {
        levels = request.options?["levels"].flatMap(BrickBreakerGame.LevelStyle.init(rawValue:)) ?? .classic
        let asked = request.options?["start"].flatMap(Int.init) ?? 1
        startLevel = levels == .generated ? 1 : min(max(asked, 1), session.game.brickBreakerStartLevels.upperBound)
        difficulty = request.options?["difficulty"].flatMap(ArcadeDifficulty.init(rawValue:)) ?? .regular
        engine = BrickBreakerGame(difficulty: difficulty, levels: levels, startLevel: startLevel)
    }

    func handle(_ action: String, _ request: Request, session: GameSession) throws -> Bool {
        switch action {
        case "start":
            difficulty = request.options?["difficulty"].flatMap(ArcadeDifficulty.init(rawValue:)) ?? difficulty
            engine = BrickBreakerGame(difficulty: difficulty, levels: levels, startLevel: startLevel)
            over = nil
            isPlaying = true
            runs += 1
        case "frame":
            // The app's frame clock, carrying where the finger last moved the paddle. The ball
            // only moves once it's served (iOS pauses its clock while a ball waits).
            guard isPlaying else { return true }
            movePaddle(request)
            if engine.phase == .playing { engine.update(by: min(max(request.seconds ?? 0, 0), 0.05)) }
            if engine.phase == .over { endGame(session) }
        case "move":
            guard isPlaying else { return true }
            movePaddle(request)
        case "launch":
            guard isPlaying else { return true }
            movePaddle(request)
            engine.launch()
        case "end":
            endGame(session)
        default:
            return false
        }
        return true
    }

    /// `amount` is where the paddle goes: 0 at the field's left edge, 1 at its right.
    private func movePaddle(_ request: Request) {
        guard let x = request.amount, x.isFinite else { return }
        engine.movePaddle(to: x * BrickBreakerGame.width)
    }

    private func endGame(_ session: GameSession) {
        guard isPlaying else { return }
        isPlaying = false
        let payout = session.finishBrickBreaker(score: engine.score, bricks: engine.bricksBroken, level: engine.level,
                                                bosses: engine.bossesDefeated, powerUps: engine.powerUpsCaught,
                                                bestStreak: engine.bestLevelStreak, startLevel: startLevel, levels: levels,
                                                difficulty: engine.difficulty)
        let bosses = engine.bossesDefeated
        over = gameOverView(title: "Game Over", score: engine.score, payout: payout, best: session.game.stats.brickBreakerBestScore, details: [
            "\(CoinFormat.grouped(engine.bricksBroken)) blocks · reached level \(engine.level)",
            "\(engine.powerUpsCaught) power-up\(engine.powerUpsCaught == 1 ? "" : "s")"
                + (bosses > 0 ? " · \(bosses) whale\(bosses == 1 ? "" : "s") beaten" : "")
                + " · best streak \(engine.bestLevelStreak)",
        ], xp: session.lastArcadeAward)
    }

    /// The game so far, held while the app is in the background.
    private var heldRun: ArcadeRun {
        ArcadeRun(game: .brickBreaker, score: engine.score, detail: engine.bricksBroken, extra: engine.level,
                  records: .init(powerUps: engine.powerUpsCaught, bosses: engine.bossesDefeated, bestStreak: engine.bestLevelStreak,
                                 mode: levels == .generated ? 1 : 0, start: startLevel, difficulty: engine.difficulty))
    }

    func background(session: GameSession) {
        if isPlaying { session.holdArcadeRun(heldRun) }
    }

    func foreground(session: GameSession) {
        if isPlaying { session.releaseArcadeRun() }
    }

    func close(session: GameSession) { endGame(session) }

    private static func kind(_ kind: BrickBreakerGame.BrickKind) -> String {
        switch kind {
        case .normal: "normal"
        case .armored: "armored"
        case .explosive: "explosive"
        case .bonus: "bonus"
        }
    }

    func view(session: GameSession) -> PlayView {
        let stats = session.game.stats
        let paddle = engine.paddle
        var effects: [BrickEffectView] = BrickBreakerGame.PowerUp.allCases.filter(engine.isActive).map { kind in
            guard let duration = kind.duration else {
                return BrickEffectView(id: kind.rawValue, name: kind.name, share: nil, label: "×\(engine.balls.count)")
            }
            return BrickEffectView(id: kind.rawValue, name: kind.name, share: clamped((engine.effects[kind] ?? 0) / duration), label: nil)
        }
        if engine.shrunkFor > 0 {
            effects.append(BrickEffectView(id: "shrunk", name: "Paddle shrunk", share: clamped(engine.shrunkFor / BrickBreakerGame.shrinkTime),
                                           label: nil))
        }
        var parts = ["\(engine.bricks.count) blocks left", "\(engine.lives) lives"]
        if let boss = engine.boss { parts.append("whale \(boss.hitsLeft) of \(boss.maxHits)") }
        if !engine.capsules.isEmpty { parts.append("a power-up falling") }
        let phase: String
        switch engine.phase {
        case .serving: phase = "serving"
        case .playing: phase = "playing"
        case .over: phase = "over"
        }
        let pay = Int((Tuning.startPayShare(level: startLevel, slope: Tuning.brickBreakerStartPaySlope) * 100).rounded())
        return PlayView(.brickBreaker, brickBreaker: BrickFrameView(
            state: ArcadeStateView(phase: isPlaying ? "playing" : over == nil ? "ready" : "over", run: runs,
                                   best: stats.brickBreakerBestScore, over: over),
            title: levels == .generated ? "Random Walls" : MiniGame.brickBreaker.name, readyTitle: "Level \(startLevel)",
            introDetail: "\(levels == .generated ? "Random walls" : "Classic walls") · \(difficulty.name)"
                + (startLevel > 1 ? " · from level \(startLevel), points pay \(pay)%" : ""),
            width: BrickBreakerGame.width, height: BrickBreakerGame.height,
            bricks: engine.bricks.map {
                BrickView(id: $0.id, row: $0.row, x: $0.frame.minX, y: $0.frame.minY, width: $0.frame.width, height: $0.frame.height,
                          kind: Self.kind($0.kind), hitsLeft: $0.hitsLeft)
            },
            boss: engine.boss.map {
                BrickBossView(x: $0.frame.minX, y: $0.frame.minY, width: $0.frame.width, height: $0.frame.height,
                              hitsLeft: $0.hitsLeft, maxHits: $0.maxHits)
            },
            capsules: engine.capsules.map { BrickCapsuleView(id: $0.id, kind: $0.kind.rawValue, x: $0.position.x, y: $0.position.y) },
            bolts: engine.bolts.flatMap { [$0.position.x, $0.position.y] },
            debris: engine.debris.flatMap { [$0.position.x, $0.position.y] },
            paddle: [paddle.minX, paddle.minY, paddle.width, paddle.height], isShrunk: engine.shrunkFor > 0,
            laser: engine.isActive(.laser),
            balls: engine.phase == .over ? [] : engine.balls.flatMap { [$0.position.x, $0.position.y] },
            ballRadius: BrickBreakerGame.ballRadius, phase: phase,
            score: engine.score, level: engine.level, isBossLevel: engine.isBossLevel, lives: engine.lives,
            totalLives: BrickBreakerGame.startingLives, effects: effects,
            explosions: engine.lastExplosions.flatMap { [$0.midX / BrickBreakerGame.width, $0.midY / BrickBreakerGame.height] },
            bricksBroken: engine.bricksBroken, paddleHits: engine.paddleHits, explosionCount: engine.explosions,
            bossHits: engine.bossHits, powerUpsCaught: engine.powerUpsCaught, bossesDefeated: engine.bossesDefeated,
            accessibility: parts.joined(separator: ", ")))
    }
}
