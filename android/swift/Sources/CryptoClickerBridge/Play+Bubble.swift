import Foundation
import CryptoClickerKit

// Bubble Market (Bubble Blaster), as iOS's BubbleBlasterView and BubblePlayView play it: Waves,
// Flash Market on a two-minute clock, and Waves from the day's market. The app sends the aim as
// the finger moves (`aim`, an angle in radians, for the guide), fires with `fire`, swaps the
// loaded and next bubbles with `swap`, and runs the clock with `frame` while a shot flies or
// Flash Market's clock runs.

/// Bubble Market's start screen: its three ways to play, and the settings' choices.
struct BubbleStartView: Encodable {
    let waves: String
    let wavesDetail: String
    let flash: String
    let flashDetail: String
    let todays: String
    let todaysDetail: String
    let speeds: [ChoiceView]
    /// The aiming guide: the full path, or only up to the first bounce.
    let aims: [ChoiceView]
}

extension GameSession {
    var bubbleStartView: BubbleStartView {
        let game = state
        let stats = game.stats
        let minutes = Int(BubbleShooterGame.flashLength / 60)
        let popDay = game.dailyChallenge(today: today).flatMap { $0.kind == .bubbleBlaster && !$0.isComplete ? $0.goal : nil }
        return BubbleStartView(
            waves: stats.bubbleBestScore > 0
                ? "Best \(CoinFormat.grouped(stats.bubbleBestScore)) · wave \(stats.bubbleBestWave)" : "Start at wave 1",
            wavesDetail: "Pop three of a kind and clear the market for the next wave, with another token each time. Every \(BubbleShooterGame.missesPerRow) shots that pop nothing push a new row down; the game ends at the crash line.",
            flash: stats.bubbleFlashBestScore > 0 ? "Best \(CoinFormat.grouped(stats.bubbleFlashBestScore))" : "\(minutes) minutes on the clock",
            flashDetail: "\(minutes) minutes to score all you can. A new row drops every \(Int(BubbleShooterGame.flashRowEvery)) seconds whatever you shoot, a second sooner each wave, and a miss only costs the streak.",
            todays: popDay.map { "Pop Day: \($0)" } ?? "The same market for everyone today",
            todaysDetail: "Waves from today's market: everyone starts with the same bubbles, all day. Scores count toward your Waves best.",
            speeds: GameSpeed.allCases.map { ChoiceView(id: $0.rawValue, name: $0.name) },
            aims: [ChoiceView(id: "full", name: "Full path"), ChoiceView(id: "short", name: "First bounce")])
    }
}

/// A bubble in the field, a flying one, or one just cleared: where (bubble units), its colour (1 to
/// 6) and whether it's a gold bonus bubble.
struct BubbleView: Encodable {
    let x: Double
    let y: Double
    let color: Int
    let isBonus: Bool
}

/// The bubble in flight.
struct BubbleShotView: Encodable {
    let x: Double
    let y: Double
    let color: Int
    /// rainbow (a Stablecoin) or bomb (a Flash Crash)
    let special: String?
}

struct BubbleFrameView: Encodable {
    let state: ArcadeStateView
    /// "Bubble Market", "Flash Market" or "Today's Market".
    let title: String
    let introDetail: String
    /// waves or flash
    let mode: String
    /// The field in bubble units, where the launcher and the next bubble sit, and the crash line.
    let width: Double
    let height: Double
    let launcher: [Double]
    let nextSpot: [Double]
    let crashY: Double
    let bubbles: [BubbleView]
    let shot: BubbleShotView?
    let current: Int
    let currentSpecial: String?
    let next: Int
    let nextSpecial: String?
    let isOver: Bool
    /// The aiming guide while the finger aims: the path, x, y, x, y… up to the third bounce, and
    /// where the bubble will stick.
    let guide: [Double]
    let landing: [Double]?
    let score: Int
    let wave: Int
    /// Flash Market's clock ("1:42"), red under ten seconds, and when its next row comes ("5s").
    let timeLeft: String
    let timeLow: Bool
    let rowIn: String
    /// Waves: the misses left before a new row.
    let newRowIn: Int
    /// The streak, what the next pop is worth ("1.3"), and the special it's working toward.
    let streak: Int
    let nextMultiplier: String
    let nextSpecialEarned: String
    let nextSpecialName: String
    let shotsToSpecial: Int
    /// What the last shot cleared (numbered by `clears`), and where its Flash Crash went off.
    let cleared: [BubbleView]
    let clears: Int
    let bomb: [Double]?
    let bombRadius: Double
    /// Counters the app watches: shots fired, and specials earned with the last one's name.
    let shots: Int
    let specialsEarned: Int
    let lastEarned: String?
    let accessibility: String
}

final class BubblePlay: PlaySession {
    let game = MiniGame.bubbleBlaster
    /// waves, flash or todays
    private let route: String
    private let day: String
    private let aimShort: Bool
    private var speed: GameSpeed
    private var rng: SeededGenerator
    private var engine: BubbleShooterGame
    private var isPlaying = false
    private var runs = 0
    private var shots = 0
    private var aim: Double?
    private var over: GameOverView?

    init(_ request: Request, session: GameSession) {
        let mode = request.options?["mode"] ?? "waves"
        route = ["waves", "flash", "todays"].contains(mode) ? mode : "waves"
        day = session.today
        aimShort = request.options?["aim"] == "short"
        speed = request.options?["speed"].flatMap(GameSpeed.init(rawValue:)) ?? .normal
        rng = Self.generator(route, day: day)
        engine = BubbleShooterGame(mode: route == "flash" ? .flash : .waves, speed: speed, using: &rng)
    }

    /// Today's Market draws from the day's seed; the other games at random.
    private static func generator(_ route: String, day: String) -> SeededGenerator {
        SeededGenerator(seed: route == "todays" ? GameState.dailyChallengeSeed(day: day) : .random(in: 0...UInt64.max))
    }

    func handle(_ action: String, _ request: Request, session: GameSession) throws -> Bool {
        switch action {
        case "start":
            speed = request.options?["speed"].flatMap(GameSpeed.init(rawValue:)) ?? speed
            rng = Self.generator(route, day: day)
            engine = BubbleShooterGame(mode: route == "flash" ? .flash : .waves, speed: speed, using: &rng)
            shots = 0
            aim = nil
            over = nil
            isPlaying = true
            runs += 1
        case "frame":
            guard isPlaying else { return true }
            let seconds = min(max(request.seconds ?? 0, 0), 0.1)
            engine.tick(by: seconds, using: &rng)
            engine.update(by: seconds, using: &rng)
            if engine.isOver { endGame(session) }
        case "aim":
            // The guide follows the finger; no angle puts it away.
            guard isPlaying, engine.shot == nil else { return true }
            aim = request.amount.map(BubbleShooterGame.clampAngle)
        case "fire":
            guard isPlaying, engine.shot == nil, let angle = request.amount ?? aim else { return true }
            engine.fire(angle: BubbleShooterGame.clampAngle(angle), using: &rng)
            shots += 1
            aim = nil
        case "swap":
            guard isPlaying else { return true }
            engine.swapBubbles()
        case "end":
            endGame(session)
        default:
            return false
        }
        return true
    }

    /// The best this mode counts toward: Flash Market's own, or Waves' (Today's Market included).
    private func best(_ session: GameSession) -> Int {
        let stats = session.game.stats
        return engine.mode == .flash ? stats.bubbleFlashBestScore : stats.bubbleBestScore
    }

    private func endGame(_ session: GameSession) {
        guard isPlaying else { return }
        isPlaying = false
        aim = nil
        let payout = session.finishBubbleBlaster(score: engine.score, popped: engine.popped, bestShot: engine.bestClear,
                                                 wave: engine.wave, bestStreak: engine.bestStreak,
                                                 bonuses: engine.bonusesCollected, mode: engine.mode)
        var lines = ["\(CoinFormat.grouped(engine.popped)) bubbles popped · wave \(engine.wave)"]
        if engine.bestStreak > 1 { lines.append("Best streak: \(engine.bestStreak) pops in a row") }
        let bonuses = engine.bonusesCollected
        if bonuses > 0 { lines.append("\(bonuses) blue \(bonuses == 1 ? "chip" : "chips")") }
        over = gameOverView(title: engine.isTimeUp ? "Time's Up" : "Market Crashed", score: engine.score, payout: payout,
                            best: best(session), details: lines, xp: session.lastArcadeAward)
    }

    /// The game so far, held while the app is in the background.
    private var heldRun: ArcadeRun {
        ArcadeRun(game: .bubbleBlaster, score: engine.score, detail: engine.popped, extra: engine.bestClear, stage: engine.wave,
                  records: .init(bestStreak: engine.bestStreak, bonuses: engine.bonusesCollected, mode: engine.mode == .flash ? 1 : 0))
    }

    func background(session: GameSession) {
        if isPlaying { session.holdArcadeRun(heldRun) }
    }

    func foreground(session: GameSession) {
        if isPlaying { session.releaseArcadeRun() }
    }

    func close(session: GameSession) { endGame(session) }

    private var title: String {
        switch route {
        case "flash": "Flash Market"
        case "todays": "Today's Market"
        default: MiniGame.bubbleBlaster.name
        }
    }

    private func introDetail(_ session: GameSession) -> String {
        let speedText = "\(speed.name) shots · \(aimShort ? "First bounce" : "Full path")"
        switch route {
        case "flash":
            return "\(Int(BubbleShooterGame.flashLength / 60)) minutes · a row every \(Int(BubbleShooterGame.flashRowEvery)) seconds · \(speedText)"
        case "todays":
            let goal = session.game.dailyChallenge(today: day).flatMap { $0.kind == .bubbleBlaster ? $0.goal : nil }
            return "Everyone starts with the same market today." + (goal.map { " Daily challenge: \($0)." } ?? "") + " \(speedText)."
        default:
            return "A new row every \(BubbleShooterGame.missesPerRow) misses · \(speedText)"
        }
    }

    /// Time as "1:42".
    private static func clock(_ seconds: TimeInterval) -> String {
        let whole = Int(seconds.rounded(.up))
        return "\(whole / 60):" + (whole % 60 < 10 ? "0" : "") + "\(whole % 60)"
    }

    private var accessibility: String {
        var parts = ["Score \(engine.score)", "wave \(engine.wave)"]
        if engine.mode == .flash { parts.append("\(Int(engine.timeLeft.rounded(.up))) seconds left") }
        if let special = engine.currentSpecial { parts.append("\(special.name) loaded") }
        if let special = engine.nextSpecial { parts.append("\(special.name) next") }
        return parts.joined(separator: ", ")
    }

    func view(session: GameSession) -> PlayView {
        var bubbles: [BubbleView] = []
        for row in 0...BubbleShooterGame.deadRow {
            for column in 0..<BubbleShooterGame.columns {
                guard let color = engine.color(row: row, column: column) else { continue }
                let center = engine.center(row: row, column: column)
                bubbles.append(BubbleView(x: center.x, y: center.y, color: color, isBonus: engine.isBonus(row: row, column: column)))
            }
        }
        // The guide: the path up to the third bounce and where the bubble will stick, or only up
        // to the first bounce with the short guide.
        var guide: [Double] = []
        var landing: [Double]?
        if let aim, engine.shot == nil, !engine.isOver {
            let path = engine.trajectory(angle: aim, maxBounces: 60)
            guide = path.prefix(aimShort ? 2 : 4).flatMap { [$0.x, $0.y] }
            if !aimShort, let end = path.last, let spot = engine.landingSpot(for: end) { landing = [spot.x, spot.y] }
        }
        let tenths = engine.nextMultiplierTenths
        let launcher = BubbleShooterGame.launcher
        let lastSafeRow = Double(BubbleShooterGame.deadRow - 1)
        return PlayView(.bubbleBlaster, bubbleBlaster: BubbleFrameView(
            state: ArcadeStateView(phase: isPlaying ? "playing" : over == nil ? "ready" : "over", run: runs, best: best(session), over: over),
            title: title, introDetail: introDetail(session), mode: engine.mode.rawValue,
            width: BubbleShooterGame.width, height: BubbleShooterGame.height, launcher: [launcher.x, launcher.y],
            nextSpot: [1.1, launcher.y], crashY: 0.5 + lastSafeRow * BubbleShooterGame.rowHeight + 0.52,
            bubbles: bubbles,
            shot: engine.shot.map { BubbleShotView(x: $0.position.x, y: $0.position.y, color: $0.color, special: $0.special?.rawValue) },
            current: engine.current, currentSpecial: engine.currentSpecial?.rawValue, next: engine.next,
            nextSpecial: engine.nextSpecial?.rawValue, isOver: engine.isOver, guide: guide, landing: landing,
            score: engine.score, wave: engine.wave, timeLeft: Self.clock(engine.timeLeft), timeLow: isPlaying && engine.timeLeft < 10,
            rowIn: "\(Int(engine.rowClock.rounded(.up)))s", newRowIn: engine.missesBeforeRow - engine.misses,
            streak: engine.streak, nextMultiplier: tenths % 10 == 0 ? "\(tenths / 10)" : "\(tenths / 10).\(tenths % 10)",
            nextSpecialEarned: engine.nextSpecialEarned.rawValue, nextSpecialName: engine.nextSpecialEarned.name,
            shotsToSpecial: engine.shotsToSpecial,
            cleared: engine.lastCleared.map { BubbleView(x: $0.position.x, y: $0.position.y, color: $0.color, isBonus: $0.isBonus) },
            clears: engine.clears, bomb: engine.lastBomb.map { [$0.x, $0.y] }, bombRadius: BubbleShooterGame.bombRadius,
            shots: shots, specialsEarned: engine.specialsEarned, lastEarned: engine.lastEarned?.name,
            accessibility: accessibility))
    }
}
