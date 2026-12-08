import Foundation
import CryptoClickerKit

// Scam Invaders, as iOS's InvadersView and InvadersPlayView play it: the classic waves from any
// wave reached, or random formations, at a difficulty. The app runs the game with `frame` on the
// display's clock, carrying where the finger put the ship (`amount`, 0 to 1 across) and whether
// it's down (`flag`: the ship fires while it is).

/// Scam Invaders' start screen.
struct InvadersStartView: Encodable {
    let waves: String
    let wavesDetail: String
    /// The best classic wave, the furthest a game can start, and how often the Bear comes.
    let bestWave: Int
    let startWaves: Int
    let bossEvery: Int
    let random: String
    let randomDetail: String
    let difficulties: [ChoiceView]
    /// What each difficulty does, and the hits a ship takes on it, in the same order.
    let summaries: [String]
    let hits: [Int]
    /// A game started at wave `n` pays `1 / (1 + slope × (n − 1))` of its points.
    let startPaySlope: Double
}

extension GameSession {
    var invadersStartView: InvadersStartView {
        let game = state
        let stats = game.stats
        let bosses = stats.invadersBosses
        return InvadersStartView(
            waves: stats.invadersClassicBestWave == 0 ? "Start at wave 1"
                : "Best: wave \(CoinFormat.grouped(stats.invadersClassicBestWave)) · \(CoinFormat.grouped(bosses)) Bear\(bosses == 1 ? "" : "s") beaten",
            wavesDetail: "The classic formation: rug pullers on top, then pump bots and meme coins, marching a little faster and lower every wave. The Bear comes every fifth wave.",
            bestWave: stats.invadersClassicBestWave, startWaves: game.invadersStartWaves.upperBound, bossEvery: InvadersGame.bossEvery,
            random: "A new formation every wave",
            randomDetail: "New formations and server racks every wave, with golden invaders from the first. The Bear still comes every fifth wave.",
            difficulties: ArcadeDifficulty.allCases.map { ChoiceView(id: $0.rawValue, name: $0.name) },
            summaries: ArcadeDifficulty.allCases.map(\.invadersSummary),
            hits: ArcadeDifficulty.allCases.map(\.hitsPerShip),
            startPaySlope: Tuning.invadersStartPaySlope)
    }
}

/// An invader: where it is (its top-left, in field units) and what it is.
struct InvaderView: Encodable {
    let id: Int
    /// memeCoin, pumpBot or rugPuller
    let kind: String
    let isGolden: Bool
    let x: Double
    let y: Double
}

/// A server rack between the ship and the invaders: its frame, and which blocks still stand.
struct FirewallView: Encodable {
    let id: Int
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let rows: Int
    let columns: Int
    let blocks: [Bool]
}

/// The bonus whale crossing the top.
struct InvadersWhaleView: Encodable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let facingRight: Bool
}

/// The Bear, every fifth wave.
struct InvadersBossView: Encodable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let hitsLeft: Int
    let maxHits: Int
}

/// An invader's or the Bear's shot.
struct EnemyShotView: Encodable {
    let x: Double
    let y: Double
    /// memeCoin, pumpBot, rugPuller, or boss
    let shooter: String
}

/// A falling power-up.
struct InvadersCapsuleView: Encodable {
    let id: Int
    /// rapidFire, spreadShot, laser or shield
    let kind: String
    let x: Double
    let y: Double
}

/// A timed power-up running, with the share of its time left.
struct InvadersEffectView: Encodable {
    let id: String
    let name: String
    let share: Double
}

/// Something that happened in the frame numbered `tick`, for bursts, floating points and haptics.
struct InvadersEventView: Encodable {
    /// invader, whale, bossHit, bossDefeated, firewall, shield, damaged, shipHit or caught
    let kind: String
    /// Where, in field units.
    let x: Double
    let y: Double
    let points: Int
    /// The invader's kind for its burst, or the power-up caught.
    let detail: String?
    let isGolden: Bool
}

/// The banner over the field: the next wave, a cleared wave or a lost ship.
struct InvadersBannerView: Encodable {
    let title: String
    let detail: String?
    /// invaders, boss, gain or loss
    let tint: String
}

struct InvadersFrameView: Encodable {
    let state: ArcadeStateView
    /// "Scam Invaders" or "Random Waves", and the start card's "Wave 3".
    let title: String
    let readyTitle: String
    let introDetail: String
    /// The field, in field units: 1 across, 1.5 down, and the sizes of what's in it.
    let width: Double
    let height: Double
    let invaderSize: [Double]
    let shotSize: [Double]
    let enemyShotSize: [Double]
    let capsuleSize: [Double]
    /// The dashed line the invaders must not reach.
    let groundY: Double
    let invaders: [InvaderView]
    let marchPose: Int
    let firewalls: [FirewallView]
    let whale: InvadersWhaleView?
    let boss: InvadersBossView?
    /// The ship's shots, x, y, x, y…, and its laser beams the same way.
    let shots: [Double]
    let lasers: [Double]
    let enemyShots: [EnemyShotView]
    let capsules: [InvadersCapsuleView]
    /// The ship: x, y, width, height. It blinks while `invulnerable` is above 0.
    let ship: [Double]
    let invulnerable: Double
    /// incoming, playing, shipLost, waveCleared or over
    let phase: String
    let health: Int
    let maxHealth: Int
    let hasShield: Bool
    let lives: Int
    let totalLives: Int
    let isFiring: Bool
    let score: Int
    let wave: Int
    let isBossWave: Bool
    let enemiesLeft: Int
    /// The streak's points multiplier: shown from two hits in a row.
    let streak: Int
    let multiplier: Double
    let multiplierText: String
    let effects: [InvadersEffectView]
    let banner: InvadersBannerView?
    /// The frames run so far, and what happened in the last of them.
    let tick: Int
    let events: [InvadersEventView]
    /// Counters the app watches for haptics.
    let invadersDestroyed: Int
    let hitsTaken: Int
    let shipsLost: Int
    let powerUpsCaught: Int
    let bossesDefeated: Int
    let accessibility: String
}

final class InvadersPlay: PlaySession {
    let game = MiniGame.invaders
    private let waves: InvadersGame.WaveStyle
    private let startWave: Int
    private var difficulty: ArcadeDifficulty
    /// The next game's seed: the field behind the start card shows that game's first wave.
    private var seed = UInt64.random(in: 0...UInt64.max)
    private var engine: InvadersGame
    private var isPlaying = false
    private var runs = 0
    private var ticks = 0
    private var events: [InvadersGame.Event] = []
    private var over: GameOverView?

    init(_ request: Request, session: GameSession) {
        waves = request.options?["waves"].flatMap(InvadersGame.WaveStyle.init(rawValue:)) ?? .classic
        let asked = request.options?["start"].flatMap(Int.init) ?? 1
        startWave = waves == .generated ? 1 : min(max(asked, 1), session.game.invadersStartWaves.upperBound)
        difficulty = request.options?["difficulty"].flatMap(ArcadeDifficulty.init(rawValue:)) ?? .regular
        engine = InvadersGame(seed: seed, difficulty: difficulty, waves: waves, startWave: startWave)
    }

    func handle(_ action: String, _ request: Request, session: GameSession) throws -> Bool {
        switch action {
        case "start":
            difficulty = request.options?["difficulty"].flatMap(ArcadeDifficulty.init(rawValue:)) ?? difficulty
            engine = InvadersGame(seed: seed, difficulty: difficulty, waves: waves, startWave: startWave)
            seed = .random(in: 0...UInt64.max)
            events = []
            over = nil
            isPlaying = true
            runs += 1
        case "frame":
            guard isPlaying else { return true }
            steer(request)
            engine.update(by: min(max(request.seconds ?? 0, 0), 0.05))
            ticks += 1
            events = engine.events
            if engine.phase == .over { endGame(session) }
        case "move":
            guard isPlaying else { return true }
            steer(request)
        case "end":
            endGame(session)
        default:
            return false
        }
        return true
    }

    /// `amount` moves the ship (0 at the field's left edge, 1 at its right), and `flag` is whether
    /// the finger is down: the ship fires while it is.
    private func steer(_ request: Request) {
        if let x = request.amount, x.isFinite { engine.moveShip(to: x * InvadersGame.width) }
        if let firing = request.flag { engine.isFiring = firing }
    }

    private func endGame(_ session: GameSession) {
        guard isPlaying else { return }
        isPlaying = false
        engine.isFiring = false
        let payout = session.finishInvaders(score: engine.score, destroyed: engine.invadersDestroyed, wave: engine.wave,
                                            whales: engine.whalesHit, bosses: engine.bossesDefeated, powerUps: engine.powerUpsCaught,
                                            bestStreak: engine.bestStreak, volleys: engine.volleysFired, volleysHit: engine.volleysHit,
                                            startWave: startWave, waves: waves, difficulty: engine.difficulty)
        let accuracy = Int((engine.accuracy * 100).rounded())
        let whales = engine.whalesHit, bosses = engine.bossesDefeated
        var second = "\(whales) whale\(whales == 1 ? "" : "s") · best streak \(engine.bestStreak) · \(accuracy)% accuracy"
        if bosses > 0 { second = "\(bosses) boss\(bosses == 1 ? "" : "es") beaten · " + second }
        over = gameOverView(title: "Game Over", score: engine.score, payout: payout, best: session.game.stats.invadersBestScore,
                            details: ["\(CoinFormat.grouped(engine.invadersDestroyed)) invaders · reached wave \(engine.wave)", second],
                            xp: session.lastArcadeAward)
    }

    /// The game so far, held while the app is in the background.
    private var heldRun: ArcadeRun {
        ArcadeRun(game: .invaders, score: engine.score, detail: engine.invadersDestroyed, extra: engine.wave,
                  records: .init(powerUps: engine.powerUpsCaught, bosses: engine.bossesDefeated, bestStreak: engine.bestStreak,
                                 bonuses: engine.whalesHit, volleys: engine.volleysFired, volleysHit: engine.volleysHit,
                                 mode: waves == .generated ? 1 : 0, start: startWave, difficulty: engine.difficulty))
    }

    func background(session: GameSession) {
        if isPlaying {
            engine.isFiring = false
            session.holdArcadeRun(heldRun)
        }
    }

    func foreground(session: GameSession) {
        if isPlaying { session.releaseArcadeRun() }
    }

    func close(session: GameSession) { endGame(session) }

    private static func name(_ kind: InvadersGame.InvaderKind) -> String { kind.rawValue }

    private static func event(_ event: InvadersGame.Event) -> InvadersEventView {
        switch event {
        case .invaderDestroyed(let at, let kind, let golden, let points):
            InvadersEventView(kind: "invader", x: at.x, y: at.y, points: points, detail: kind.rawValue, isGolden: golden)
        case .whaleHit(let at, let points):
            InvadersEventView(kind: "whale", x: at.x, y: at.y, points: points, detail: nil, isGolden: false)
        case .bossHit(let at):
            InvadersEventView(kind: "bossHit", x: at.x, y: at.y, points: 0, detail: nil, isGolden: false)
        case .bossDefeated(let at, let points):
            InvadersEventView(kind: "bossDefeated", x: at.x, y: at.y, points: points, detail: nil, isGolden: false)
        case .firewallHit(let at):
            InvadersEventView(kind: "firewall", x: at.x, y: at.y, points: 0, detail: nil, isGolden: false)
        case .shieldHit(let at):
            InvadersEventView(kind: "shield", x: at.x, y: at.y, points: 0, detail: nil, isGolden: false)
        case .shipDamaged(let at, let healthLeft):
            InvadersEventView(kind: "damaged", x: at.x, y: at.y, points: healthLeft, detail: nil, isGolden: false)
        case .shipHit(let at):
            InvadersEventView(kind: "shipHit", x: at.x, y: at.y, points: 0, detail: nil, isGolden: false)
        case .caught(let kind):
            InvadersEventView(kind: "caught", x: 0, y: 0, points: 0, detail: kind.rawValue, isGolden: false)
        }
    }

    private var banner: InvadersBannerView? {
        guard isPlaying else { return nil }
        switch engine.phase {
        case .incoming:
            return InvadersBannerView(title: engine.isBossWave ? "Boss Wave" : "Wave \(engine.wave)",
                                      detail: engine.isBossWave ? "The Bear is coming" : engine.wave == 1 ? "Hold to fire" : nil,
                                      tint: engine.isBossWave ? "boss" : "invaders")
        case .waveCleared:
            return InvadersBannerView(title: "Wave Cleared", detail: "+\(CoinFormat.grouped(engine.lastWaveBonus)) bonus", tint: "gain")
        case .shipLost:
            return InvadersBannerView(title: "Ship Lost", detail: engine.lives == 1 ? "Last ship" : "\(engine.lives) ships left", tint: "loss")
        case .playing, .over:
            return nil
        }
    }

    private var accessibility: String {
        var parts = ["Wave \(engine.wave)", "\(engine.invaders.count) invaders left", "\(engine.lives) ships",
                     "\(engine.health) hit\(engine.health == 1 ? "" : "s") left on this one"]
        if let boss = engine.boss { parts.append("the Bear, \(boss.hitsLeft) of \(boss.maxHits) hits left") }
        if engine.whale != nil { parts.append("a whale overhead") }
        if !engine.capsules.isEmpty { parts.append("a power-up falling") }
        if !engine.enemyShots.isEmpty { parts.append("\(engine.enemyShots.count) shots incoming") }
        return parts.joined(separator: ", ")
    }

    func view(session: GameSession) -> PlayView {
        let stats = session.game.stats
        let phase: String
        switch engine.phase {
        case .incoming: phase = "incoming"
        case .playing: phase = "playing"
        case .shipLost: phase = "shipLost"
        case .waveCleared: phase = "waveCleared"
        case .over: phase = "over"
        }
        let ship = engine.ship
        let multiplier = engine.streak >= 2 ? engine.streakMultiplier : 1
        let pay = Int((Tuning.startPayShare(level: startWave, slope: Tuning.invadersStartPaySlope) * 100).rounded())
        return PlayView(.invaders, invaders: InvadersFrameView(
            state: ArcadeStateView(phase: isPlaying ? "playing" : over == nil ? "ready" : "over", run: runs,
                                   best: stats.invadersBestScore, over: over),
            title: waves == .generated ? "Random Waves" : "Scam Invaders", readyTitle: "Wave \(startWave)",
            introDetail: "\(waves == .generated ? "Random formations" : "Classic formation") · \(difficulty.name)"
                + (startWave > 1 ? " · from wave \(startWave), points pay \(pay)%" : ""),
            width: InvadersGame.width, height: InvadersGame.height,
            invaderSize: [InvadersGame.invaderSize.width, InvadersGame.invaderSize.height],
            shotSize: [InvadersGame.shotSize.width, InvadersGame.shotSize.height],
            enemyShotSize: [InvadersGame.enemyShotSize.width, InvadersGame.enemyShotSize.height],
            capsuleSize: [InvadersGame.capsuleSize.width, InvadersGame.capsuleSize.height],
            groundY: InvadersGame.shipTop + InvadersGame.shipSize.height + 0.02,
            invaders: engine.invaders.map {
                let frame = engine.frame(of: $0)
                return InvaderView(id: $0.id, kind: Self.name($0.kind), isGolden: $0.isGolden, x: frame.minX, y: frame.minY)
            },
            marchPose: engine.marchPose,
            firewalls: engine.firewalls.map {
                FirewallView(id: $0.id, x: $0.frame.minX, y: $0.frame.minY, width: $0.frame.width, height: $0.frame.height,
                             rows: $0.rows, columns: $0.columns, blocks: $0.blocks)
            },
            whale: engine.whale.map {
                let frame = $0.frame
                return InvadersWhaleView(x: frame.minX, y: frame.minY, width: frame.width, height: frame.height, facingRight: $0.speedX > 0)
            },
            boss: engine.boss.map {
                InvadersBossView(x: $0.frame.minX, y: $0.frame.minY, width: $0.frame.width, height: $0.frame.height,
                                 hitsLeft: $0.hitsLeft, maxHits: $0.maxHits)
            },
            shots: engine.shots.filter { !$0.isLaser }.flatMap { [$0.position.x, $0.position.y] },
            lasers: engine.shots.filter(\.isLaser).flatMap { [$0.position.x, $0.position.y] },
            enemyShots: engine.enemyShots.map { EnemyShotView(x: $0.position.x, y: $0.position.y, shooter: $0.shooter?.rawValue ?? "boss") },
            capsules: engine.capsules.map { InvadersCapsuleView(id: $0.id, kind: $0.kind.rawValue, x: $0.position.x, y: $0.position.y) },
            ship: [ship.minX, ship.minY, ship.width, ship.height], invulnerable: engine.invulnerableFor, phase: phase,
            health: engine.health, maxHealth: engine.maxHealth, hasShield: engine.hasShield,
            lives: engine.lives, totalLives: InvadersGame.startingLives, isFiring: engine.isFiring,
            score: engine.score, wave: engine.wave, isBossWave: engine.isBossWave,
            enemiesLeft: engine.invaders.count + (engine.boss == nil ? 0 : 1),
            streak: engine.streak, multiplier: multiplier, multiplierText: "×" + CoinFormat.compact(multiplier),
            effects: InvadersGame.PowerUp.allCases.compactMap { kind in
                guard let duration = kind.duration, let left = engine.effects[kind], left > 0 else { return nil }
                return InvadersEffectView(id: kind.rawValue, name: kind.name, share: clamped(left / duration))
            },
            banner: banner, tick: ticks, events: events.map(Self.event),
            invadersDestroyed: engine.invadersDestroyed, hitsTaken: engine.hitsTaken, shipsLost: engine.shipsLost,
            powerUpsCaught: engine.powerUpsCaught, bossesDefeated: engine.bossesDefeated,
            accessibility: accessibility))
    }
}
