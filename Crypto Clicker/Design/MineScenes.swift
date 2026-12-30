import SwiftUI
import CryptoClickerKit

// The backgrounds (`MineBackdrop` in the kit), for the Mine tab and the other main pages (see
// `PageBackground`): the original Bitcoin wallpaper and lighter scenes that follow the theme, and
// night scenes that keep their page dark. Each is centered on the coin (the middle of the page
// elsewhere), fades at the top and bottom so the balance and cards stay readable, and holds still
// with Reduce Motion on.

extension MineBackdrop {
    /// Night scenes keep their page dark whatever the theme, so its text stays readable on them.
    var keepsPageDark: Bool {
        switch self {
        case .bitcoin, .clean, .candlesticks, .goldRush: false
        case .codeRain, .synthwave, .neonCity, .nightShift, .lunarSurface, .deepSpace, .blackHole, .multiverse: true
        }
    }
}

/// The Mine tab's backdrop, full screen and behind the safe areas: the background picked in
/// Settings, centered on the coin.
struct MineBackground: View {
    var backdrop = MineBackdrop.bitcoin
    /// The coin's frame in global coordinates, for the scenes centered on it.
    var coin: CGRect? = nil

    var body: some View {
        GeometryReader { proxy in
            let frame = proxy.frame(in: .global)
            MineScene(backdrop: backdrop, coin: coin.map { $0.offsetBy(dx: -frame.minX, dy: -frame.minY) })
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// A background, filling its frame.
struct MineScene: View {
    let backdrop: MineBackdrop
    /// Where the coin is in this view (see `previewCoin` for the previews and the other pages, which
    /// have none: the scene centers there instead).
    var coin: CGRect? = nil
    /// The color of the Clean background's gradient: the page's.
    var tint: Color = Theme.bitcoin
    /// Whether a glow sits where the coin is (not on the pages without one).
    var showsCoinGlow = true
    /// Holds a moving scene still, for the small previews.
    var isStill = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let stage = SceneStage(size: proxy.size, coin: coin ?? Self.previewCoin(in: proxy.size), tint: tint,
                                   showsCoinGlow: showsCoinGlow,
                                   isDark: backdrop.keepsPageDark || colorScheme == .dark, isStill: isStill || reduceMotion)
            scene(stage)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    /// Where a preview puts the coin: 40% of the width across, centered 42% of the way down.
    static func previewCoin(in size: CGSize) -> CGRect {
        let side = size.width * 0.4
        return CGRect(x: (size.width - side) / 2, y: size.height * 0.42 - side / 2, width: side, height: side)
    }

    @ViewBuilder
    private func scene(_ stage: SceneStage) -> some View {
        switch backdrop {
        case .bitcoin: BitcoinScene(stage: stage)
        case .clean: CleanScene(stage: stage)
        case .candlesticks: CandlestickScene(stage: stage)
        case .goldRush: GoldRushScene(stage: stage)
        case .codeRain: CodeRainScene(stage: stage)
        case .synthwave: SynthwaveScene(stage: stage)
        case .neonCity: NeonCityScene(stage: stage)
        case .nightShift: NightShiftScene(stage: stage)
        case .lunarSurface: LunarScene(stage: stage)
        case .deepSpace: DeepSpaceScene(stage: stage)
        case .blackHole: BlackHoleScene(stage: stage)
        case .multiverse: MultiverseScene(stage: stage)
        }
    }
}

/// What a scene is drawn for: its size, where the coin is (or the middle of a page without one), the
/// page's color, light or dark, and whether it moves.
struct SceneStage {
    let size: CGSize
    let coin: CGRect
    var tint: Color = Theme.bitcoin
    var showsCoinGlow = true
    let isDark: Bool
    let isStill: Bool

    var center: CGPoint { CGPoint(x: coin.midX, y: coin.midY) }
    var radius: CGFloat { coin.width / 2 }
    /// The coin's center as a share of the size, for gradients.
    var unitCenter: UnitPoint { UnitPoint(x: coin.midX / max(1, size.width), y: coin.midY / max(1, size.height)) }
}

/// The fade at the top and bottom of a background that keeps the balance and the cards readable.
private struct SceneWash: View {
    let base: Color
    var top = 0.8
    var bottom = 0.85

    var body: some View {
        LinearGradient(stops: [
            .init(color: base.opacity(top), location: 0),
            .init(color: base.opacity(top * 0.28), location: 0.33),
            .init(color: base.opacity(bottom * 0.3), location: 0.66),
            .init(color: base.opacity(bottom), location: 1),
        ], startPoint: .top, endPoint: .bottom)
    }
}

/// A glow behind the coin.
private struct CoinGlow: View {
    let stage: SceneStage
    let color: Color
    var reach: CGFloat = 0.7

    var body: some View {
        if stage.showsCoinGlow {
            RadialGradient(colors: [color, .clear], center: stage.unitCenter, startRadius: 0, endRadius: stage.size.width * reach)
        }
    }
}

/// A moving scene's drawing, redrawn up to `fps` times a second while it moves.
private struct SceneCanvas: View {
    let stage: SceneStage
    var fps: Double = 20
    let draw: (inout GraphicsContext, CGSize, Double) -> Void

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / fps, paused: stage.isStill)) { timeline in
            Canvas { context, size in
                draw(&context, size, timeline.date.timeIntervalSinceReferenceDate)
            }
        }
    }
}

/// Drawing the scenes share.
enum SceneArt {
    static func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    /// A random number from 0 to 1, as a `CGFloat`.
    static func unit(_ generator: inout SeededGenerator) -> CGFloat {
        CGFloat(Double.random(in: 0...1, using: &generator))
    }

    /// Stars scattered over `area`, the same ones every time for a seed. Unless `twinkles` is off,
    /// each brightens and dims at its own pace; the biggest get a sparkle.
    static func stars(_ count: Int, seed: UInt64, in context: inout GraphicsContext, area: CGRect, time: Double,
                      twinkles: Bool = true) {
        var generator = SeededGenerator(seed: seed)
        for _ in 0..<count {
            let x = area.minX + unit(&generator) * area.width
            let y = area.minY + unit(&generator) * area.height
            let size = 0.6 + 1.5 * unit(&generator)
            let brightness = Double.random(in: 0.3...0.95, using: &generator)
            let pace = Double.random(in: 0.6...2.2, using: &generator)
            let phase = Double.random(in: 0...(2 * .pi), using: &generator)
            let shine = twinkles ? brightness * (0.6 + 0.4 * sin(time * pace + phase)) : brightness
            var layer = context
            layer.opacity = shine
            layer.fill(circle(CGPoint(x: x, y: y), size / 2), with: .color(.white))
            if size > 1.85 {
                var sparkle = Path()
                sparkle.move(to: CGPoint(x: x - size * 2.5, y: y))
                sparkle.addLine(to: CGPoint(x: x + size * 2.5, y: y))
                sparkle.move(to: CGPoint(x: x, y: y - size * 2.5))
                sparkle.addLine(to: CGPoint(x: x, y: y + size * 2.5))
                layer.opacity = shine * 0.55
                layer.stroke(sparkle, with: .color(.white), lineWidth: 0.7)
            }
        }
    }
}

// MARK: - Scenes that follow the theme

/// The original: the Bitcoin wallpaper, blurred and faded into the app's gradient, with a warm
/// glow behind the coin. The wallpaper asset is blurred ahead of time, so falling coins don't make
/// the screen blur it again on every frame.
private struct BitcoinScene: View {
    let stage: SceneStage

    var body: some View {
        let isDark = stage.isDark
        let base = isDark ? Color(red: 0.04, green: 0.05, blue: 0.10) : Color(red: 0.97, green: 0.96, blue: 0.94)
        ZStack {
            AppBackground(tint: Theme.bitcoin)
            Image("Background")
                .resizable()
                .scaledToFill()
                .frame(width: stage.size.width, height: stage.size.height)
                .clipped()
                .opacity(isDark ? 0.5 : 0.32)
            LinearGradient(
                stops: [
                    .init(color: base.opacity(isDark ? 0.75 : 0.8), location: 0),
                    .init(color: base.opacity(isDark ? 0.2 : 0.3), location: 0.35),
                    .init(color: base.opacity(isDark ? 0.25 : 0.35), location: 0.65),
                    .init(color: base.opacity(isDark ? 0.8 : 0.85), location: 1),
                ],
                startPoint: .top, endPoint: .bottom)
            CoinGlow(stage: stage, color: Theme.bitcoin.opacity(isDark ? 0.30 : 0.22))
        }
    }
}

/// The app's soft gradient (in the page's color) and the coin's glow, nothing more.
private struct CleanScene: View {
    let stage: SceneStage

    var body: some View {
        ZStack {
            AppBackground(tint: stage.tint)
            CoinGlow(stage: stage, color: Theme.bitcoin.opacity(stage.isDark ? 0.24 : 0.16), reach: 0.6)
        }
    }
}

/// A made-up price chart drifting by behind the coin: green and red candles and a moving average.
private struct CandlestickScene: View {
    let stage: SceneStage

    struct Candle {
        let open, close, high, low, average: Double
    }

    /// A chart that loops: 64 candles of a random walk, bent so its end meets its start, fitted
    /// between 0.1 and 0.9, with a seven-candle moving average. Short enough that the part on
    /// screen swings over most of the height.
    static let candles: [Candle] = makeCandles()

    private static func makeCandles() -> [Candle] {
        var generator = SeededGenerator(seed: 2_009)
        let count = 64
        var walk: [Double] = [0]
        for _ in 0..<count {
            let step = Double.random(in: -1...1.05, using: &generator)
            walk.append(walk[walk.count - 1] + step)
        }
        let slope: Double = (walk[count] - walk[0]) / Double(count)
        var opens: [Double] = [], closes: [Double] = [], highs: [Double] = [], lows: [Double] = []
        for index in 0..<count {
            let open: Double = walk[index] - slope * Double(index)
            let close: Double = walk[index + 1] - slope * Double(index + 1)
            let wickUp = Double.random(in: 0...0.6, using: &generator)
            let wickDown = Double.random(in: 0...0.6, using: &generator)
            opens.append(open)
            closes.append(close)
            highs.append(max(open, close) + wickUp)
            lows.append(min(open, close) - wickDown)
        }
        let top: Double = highs.max() ?? 1
        let bottom: Double = lows.min() ?? 0
        let span: Double = max(0.001, top - bottom)
        func fit(_ value: Double) -> Double { 0.1 + 0.8 * (value - bottom) / span }
        var candles: [Candle] = []
        for index in 0..<count {
            var sum: Double = 0
            for back in 0..<7 { sum += closes[(index - back + count) % count] }
            candles.append(Candle(open: fit(opens[index]), close: fit(closes[index]), high: fit(highs[index]),
                                  low: fit(lows[index]), average: fit(sum / 7)))
        }
        return candles
    }

    var body: some View {
        let base = stage.isDark ? Color(red: 0.03, green: 0.06, blue: 0.08) : Color(red: 0.95, green: 0.97, blue: 0.96)
        ZStack {
            AppBackground(tint: Color(red: 0.2, green: 0.7, blue: 0.4))
            SceneCanvas(stage: stage) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: base)
            CoinGlow(stage: stage, color: Theme.bitcoin.opacity(stage.isDark ? 0.2 : 0.14), reach: 0.6)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let candles = Self.candles
        let spacing: CGFloat = 16
        let top = size.height * 0.2, bottom = size.height * 0.86
        let ink: Color = stage.isDark ? .white : .black
        for line in 0...4 {
            let y = top + (bottom - top) * CGFloat(line) / 4
            var path = Path()
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: size.width, y: y))
            context.stroke(path, with: .color(ink.opacity(0.06)), lineWidth: 1)
        }
        // Nine points a second, looping through the chart.
        let scroll = CGFloat((time * 9).truncatingRemainder(dividingBy: Double(spacing) * Double(candles.count)))
        let first = Int(scroll / spacing)
        let shift = scroll - CGFloat(first) * spacing
        func y(_ price: Double) -> CGFloat { bottom - CGFloat(price) * (bottom - top) }
        var rising = Path(), falling = Path(), average = Path()
        for slot in 0...(Int(size.width / spacing) + 1) {
            let candle = candles[(first + slot) % candles.count]
            let x = CGFloat(slot) * spacing - shift + spacing / 2
            let upper = y(max(candle.open, candle.close)), lower = y(min(candle.open, candle.close))
            var shape = Path(CGRect(x: x - spacing * 0.3, y: upper, width: spacing * 0.6, height: max(1.5, lower - upper)))
            shape.addRect(CGRect(x: x - 0.75, y: y(candle.high), width: 1.5, height: y(candle.low) - y(candle.high)))
            if candle.close >= candle.open { rising.addPath(shape) } else { falling.addPath(shape) }
            let point = CGPoint(x: x, y: y(candle.average))
            if slot == 0 { average.move(to: point) } else { average.addLine(to: point) }
        }
        let strength = stage.isDark ? 0.45 : 0.34
        context.fill(rising, with: .color(Color(red: 0.15, green: 0.75, blue: 0.4).opacity(strength)))
        context.fill(falling, with: .color(Color(red: 0.9, green: 0.25, blue: 0.25).opacity(strength)))
        context.stroke(average, with: .color(Theme.bitcoin.opacity(strength + 0.05)),
                       style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
    }
}

/// Golden rays turning slowly around the coin, and glints twinkling here and there.
private struct GoldRushScene: View {
    let stage: SceneStage

    var body: some View {
        let base = stage.isDark ? Color(red: 0.08, green: 0.05, blue: 0.02) : Color(red: 0.99, green: 0.96, blue: 0.9)
        ZStack {
            AppBackground(tint: Theme.gold)
            SceneCanvas(stage: stage) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: base, top: 0.75, bottom: 0.8)
            CoinGlow(stage: stage, color: Theme.gold.opacity(stage.isDark ? 0.4 : 0.35), reach: 0.55)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let center = stage.center
        let reach = hypot(size.width, size.height)
        let count = 18
        let turn = (time * 0.06).truncatingRemainder(dividingBy: 2 * .pi)
        var rays = Path()
        for index in 0..<count {
            let start = turn + Double(index) * 2 * .pi / Double(count)
            rays.move(to: center)
            rays.addArc(center: center, radius: reach, startAngle: .radians(start), endAngle: .radians(start + .pi / Double(count)),
                        clockwise: false)
            rays.closeSubpath()
        }
        let gold = stage.isDark ? Theme.gold : Theme.bitcoin
        context.fill(rays, with: .radialGradient(Gradient(colors: [gold.opacity(stage.isDark ? 0.3 : 0.22), gold.opacity(0.08), .clear]),
                                                 center: center, startRadius: 0, endRadius: reach * 0.7))
        var generator = SeededGenerator(seed: 1_849)
        for _ in 0..<26 {
            let point = CGPoint(x: SceneArt.unit(&generator) * size.width, y: SceneArt.unit(&generator) * size.height)
            let phase = Double.random(in: 0...(2 * .pi), using: &generator)
            let shine = max(0, sin(time * 1.3 + phase))
            guard shine > 0.05 else { continue }
            let arm = CGFloat(3 + 6 * shine)
            var glint = Path()
            glint.move(to: CGPoint(x: point.x - arm, y: point.y))
            glint.addLine(to: CGPoint(x: point.x + arm, y: point.y))
            glint.move(to: CGPoint(x: point.x, y: point.y - arm))
            glint.addLine(to: CGPoint(x: point.x, y: point.y + arm))
            context.stroke(glint, with: .color((stage.isDark ? Color.white : Theme.bitcoin).opacity(0.65 * shine)),
                           style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
    }
}

// MARK: - Night scenes

/// Columns of green code falling at their own speeds, each led by a bright glyph.
private struct CodeRainScene: View {
    let stage: SceneStage
    private static let glyphs = Array("01₿Ξ$#ABCDEF23456789")

    var body: some View {
        let base = Color(red: 0, green: 0.035, blue: 0.02)
        ZStack {
            base
            SceneCanvas(stage: stage) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: base, top: 0.8, bottom: 0.75)
            CoinGlow(stage: stage, color: Color(red: 0.1, green: 0.9, blue: 0.35).opacity(0.16), reach: 0.55)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let cell: CGFloat = 18
        let font = Font.system(size: 14, weight: .semibold, design: .monospaced)
        let trail = Self.glyphs.map { context.resolve(Text(String($0)).font(font).foregroundStyle(Color(red: 0.25, green: 1, blue: 0.45))) }
        let lead = Self.glyphs.map { context.resolve(Text(String($0)).font(font).foregroundStyle(Color(red: 0.85, green: 1, blue: 0.9))) }
        let rows = Int(size.height / cell) + 1
        for column in 0...Int(size.width / cell) {
            var generator = SeededGenerator(seed: UInt64(column) &* 7_919 &+ 3)
            let speed = Double.random(in: 4...11, using: &generator)
            let length = Int.random(in: 6...14, using: &generator)
            let offset = Double.random(in: 0...400, using: &generator)
            let loop = Double(rows + length + Int.random(in: 4...20, using: &generator))
            let head = Int((time * speed + offset).truncatingRemainder(dividingBy: loop))
            let x = CGFloat(column) * cell + cell / 2
            for step in 0..<length {
                let row = head - step
                guard row >= 0, row < rows else { continue }
                // Each cell's glyph changes now and then.
                let mix = UInt64(row) &* 31 &+ UInt64(column) &* 17 &+ UInt64(time * 2.5 + Double(row))
                let index = Int((mix &* 2_654_435_761) % UInt64(Self.glyphs.count))
                var layer = context
                layer.opacity = step == 0 ? 1 : 0.85 * (1 - Double(step) / Double(length))
                layer.draw(step == 0 ? lead[index] : trail[index], at: CGPoint(x: x, y: CGFloat(row) * cell + cell / 2))
            }
        }
    }
}

/// A neon sunset: a striped sun on the horizon and a glowing grid rushing toward you.
private struct SynthwaveScene: View {
    let stage: SceneStage

    var body: some View {
        ZStack {
            SceneCanvas(stage: stage, fps: 24) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: Color(red: 0.05, green: 0.02, blue: 0.1), top: 0.55, bottom: 0.65)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let horizon = size.height * 0.66
        let sky = GraphicsContext.Shading.linearGradient(Gradient(stops: [
            .init(color: Color(red: 0.04, green: 0.02, blue: 0.12), location: 0),
            .init(color: Color(red: 0.22, green: 0.05, blue: 0.38), location: 0.55),
            .init(color: Color(red: 0.85, green: 0.22, blue: 0.55), location: 0.9),
            .init(color: Color(red: 1, green: 0.55, blue: 0.35), location: 1),
        ]), startPoint: .zero, endPoint: CGPoint(x: 0, y: horizon))
        context.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: horizon)), with: sky)
        SceneArt.stars(40, seed: 1_984, in: &context, area: CGRect(x: 0, y: 0, width: size.width, height: horizon * 0.55), time: time)
        // The sun, its lower half cut by stripes of sky that thicken toward the horizon.
        let sun = min(size.width * 0.3, horizon * 0.4)
        let middle = CGPoint(x: size.width / 2, y: horizon - sun * 0.2)
        let disc = SceneArt.circle(middle, sun)
        var sunLayer = context
        sunLayer.clip(to: Path(CGRect(x: 0, y: 0, width: size.width, height: horizon)))
        sunLayer.fill(disc, with: .linearGradient(Gradient(colors: [Color(red: 1, green: 0.92, blue: 0.4), Color(red: 1, green: 0.32, blue: 0.55)]),
                                                  startPoint: CGPoint(x: 0, y: middle.y - sun), endPoint: CGPoint(x: 0, y: middle.y + sun)))
        var stripes = Path()
        for stripe in 0..<5 {
            let y = middle.y + sun * (0.1 + 0.17 * CGFloat(stripe))
            stripes.addRect(CGRect(x: middle.x - sun, y: y, width: sun * 2, height: sun * (0.025 + 0.02 * CGFloat(stripe))))
        }
        sunLayer.clip(to: disc)
        sunLayer.fill(stripes, with: sky)
        // The floor, and its grid: lines to the vanishing point, and rungs coming closer.
        let depth = size.height - horizon
        context.fill(Path(CGRect(x: 0, y: horizon, width: size.width, height: depth)),
                     with: .linearGradient(Gradient(colors: [Color(red: 0.14, green: 0.02, blue: 0.22), Color(red: 0.03, green: 0, blue: 0.06)]),
                                           startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: size.height)))
        var grid = Path()
        let vanishing = CGPoint(x: size.width / 2, y: horizon)
        for line in -10...10 {
            grid.move(to: vanishing)
            grid.addLine(to: CGPoint(x: size.width / 2 + CGFloat(line) * size.width * 0.22, y: size.height))
        }
        let phase = (time * 1.1).truncatingRemainder(dividingBy: 1)
        for step in 1...30 {
            let distance = Double(step) - phase
            let y = horizon + depth * 0.9 / CGFloat(distance)
            guard y <= size.height else { continue }
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
        }
        var floor = context
        floor.clip(to: Path(CGRect(x: 0, y: horizon, width: size.width, height: depth)))
        let neon = Color(red: 1, green: 0.3, blue: 0.85)
        floor.stroke(grid, with: .linearGradient(Gradient(colors: [neon.opacity(0.15), neon]),
                                                 startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: size.height)),
                     lineWidth: 1.5)
        context.fill(Path(CGRect(x: 0, y: horizon - 24, width: size.width, height: 48)),
                     with: .linearGradient(Gradient(colors: [.clear, Color(red: 1, green: 0.45, blue: 0.75).opacity(0.55), .clear]),
                                           startPoint: CGPoint(x: 0, y: horizon - 24), endPoint: CGPoint(x: 0, y: horizon + 24)))
    }
}

/// A city at night: a pale moon, two rows of towers with windows lighting up and going dark, and
/// neon signs that flicker.
private struct NeonCityScene: View {
    let stage: SceneStage

    var body: some View {
        ZStack {
            SceneCanvas(stage: stage, fps: 2) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: Color(red: 0.03, green: 0.02, blue: 0.08), top: 0.65, bottom: 0.55)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(stops: [
            .init(color: Color(red: 0.02, green: 0.02, blue: 0.08), location: 0),
            .init(color: Color(red: 0.1, green: 0.04, blue: 0.26), location: 0.45),
            .init(color: Color(red: 0.42, green: 0.1, blue: 0.45), location: 0.7),
            .init(color: Color(red: 0.08, green: 0.02, blue: 0.1), location: 1),
        ]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
        SceneArt.stars(30, seed: 2_077, in: &context, area: CGRect(x: 0, y: 0, width: size.width, height: size.height * 0.45), time: time)
        let moon = size.width * 0.07
        let moonCenter = CGPoint(x: size.width * 0.85, y: size.height * 0.235)
        context.fill(SceneArt.circle(moonCenter, moon * 2.4),
                     with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.8, blue: 0.95).opacity(0.22), .clear]),
                                           center: moonCenter, startRadius: moon, endRadius: moon * 2.4))
        context.fill(SceneArt.circle(moonCenter, moon), with: .color(Color(red: 1, green: 0.92, blue: 0.96).opacity(0.92)))
        towers(seed: 5, tops: 0.36...0.58, color: Color(red: 0.16, green: 0.07, blue: 0.3), windows: 0.3, signs: false,
               in: &context, size: size, time: time)
        towers(seed: 9, tops: 0.5...0.74, color: Color(red: 0.05, green: 0.02, blue: 0.1), windows: 0.85, signs: true,
               in: &context, size: size, time: time)
    }

    /// A row of towers across the scene, their tops within `tops` of the height.
    private func towers(seed: UInt64, tops: ClosedRange<Double>, color: Color, windows brightness: Double, signs hasSigns: Bool,
                        in context: inout GraphicsContext, size: CGSize, time: Double) {
        var generator = SeededGenerator(seed: seed)
        let neon = [Color(red: 1, green: 0.25, blue: 0.75), Color(red: 0.2, green: 0.95, blue: 1), Color(red: 1, green: 0.85, blue: 0.2)]
        var blocks = Path(), lit = Path()
        var signs: [(rect: CGRect, color: Color, flicker: Bool)] = []
        var x: CGFloat = -10
        var tower: UInt64 = 0
        while x < size.width + 10 {
            let width = CGFloat(Double.random(in: 34...70, using: &generator))
            let top = size.height * CGFloat(Double.random(in: tops, using: &generator))
            let hasSign = hasSigns && Double.random(in: 0...1, using: &generator) < 0.35
            let signColor = neon[Int.random(in: 0..<neon.count, using: &generator)]
            let gap = CGFloat(Double.random(in: 0...6, using: &generator))
            blocks.addRect(CGRect(x: x, y: top, width: width, height: size.height - top))
            // Windows, each lit or dark, changing every few seconds at its own time.
            var row = 0
            while top + 10 + CGFloat(row) * 12 < size.height - 8 {
                var column = 0
                while x + 6 + CGFloat(column) * 10 + 4 < x + width - 4 {
                    let slot = tower &* 7_919 &+ UInt64(row) &* 104_729 &+ UInt64(column) &* 1_299_709 &+ seed
                    let epoch = UInt64(max(0, time / 4 + Double(slot % 97) / 97 * 4))
                    var flip = SeededGenerator(seed: slot &+ epoch &* 2_654_435_761)
                    if Double.random(in: 0...1, using: &flip) < 0.38 {
                        lit.addRect(CGRect(x: x + 6 + CGFloat(column) * 10, y: top + 10 + CGFloat(row) * 12, width: 4, height: 6))
                    }
                    column += 1
                }
                row += 1
            }
            if hasSign {
                let height = min(120, (size.height - top) * 0.4)
                var blink = SeededGenerator(seed: tower &* 31 &+ UInt64(max(0, time * 2)))
                signs.append((CGRect(x: x + width * 0.15, y: top + 18, width: 5, height: height), signColor,
                              Double.random(in: 0...1, using: &blink) < 0.12))
            }
            x += width + gap
            tower += 1
        }
        context.fill(blocks, with: .color(color))
        context.fill(lit, with: .color(Color(red: 1, green: 0.85, blue: 0.5).opacity(brightness)))
        for sign in signs {
            let strength = sign.flicker ? 0.35 : 1
            context.fill(Path(roundedRect: sign.rect.insetBy(dx: -6, dy: -6), cornerRadius: 8),
                         with: .color(sign.color.opacity(0.22 * strength)))
            context.fill(Path(roundedRect: sign.rect, cornerRadius: 2.5), with: .color(sign.color.opacity(strength)))
        }
    }
}

/// A server farm working through the night: a big moon over dark hills, and two rows of racks with
/// their lights blinking.
private struct NightShiftScene: View {
    let stage: SceneStage

    var body: some View {
        ZStack {
            SceneCanvas(stage: stage, fps: 3) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: Color(red: 0.01, green: 0.02, blue: 0.07), top: 0.55, bottom: 0.45)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let width = size.width, height = size.height
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(stops: [
            .init(color: Color(red: 0.01, green: 0.02, blue: 0.08), location: 0),
            .init(color: Color(red: 0.05, green: 0.09, blue: 0.24), location: 0.5),
            .init(color: Color(red: 0.12, green: 0.18, blue: 0.38), location: 0.72),
            .init(color: Color(red: 0.02, green: 0.03, blue: 0.1), location: 1),
        ]), startPoint: .zero, endPoint: CGPoint(x: 0, y: height)))
        SceneArt.stars(70, seed: 808, in: &context, area: CGRect(x: 0, y: 0, width: width, height: height * 0.6), time: time)
        // The moon, a soft glow around it and a few pale seas on it.
        let moon = width * 0.09
        let moonCenter = CGPoint(x: width * 0.83, y: height * 0.23)
        context.fill(SceneArt.circle(moonCenter, moon * 3),
                     with: .radialGradient(Gradient(colors: [Color(red: 0.8, green: 0.87, blue: 1).opacity(0.28), .clear]),
                                           center: moonCenter, startRadius: moon * 0.9, endRadius: moon * 3))
        context.fill(SceneArt.circle(moonCenter, moon), with: .color(Color(red: 0.93, green: 0.95, blue: 1)))
        let seas: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [(-0.35, -0.2, 0.26), (0.25, 0.3, 0.2), (0.1, -0.45, 0.13)]
        for sea in seas {
            context.fill(SceneArt.circle(CGPoint(x: moonCenter.x + moon * sea.x, y: moonCenter.y + moon * sea.y), moon * sea.r),
                         with: .color(Color(red: 0.76, green: 0.8, blue: 0.9).opacity(0.7)))
        }
        // Hills behind the farm.
        var hills = Path()
        hills.move(to: CGPoint(x: 0, y: height))
        hills.addLine(to: CGPoint(x: 0, y: height * 0.6))
        hills.addQuadCurve(to: CGPoint(x: width * 0.5, y: height * 0.61), control: CGPoint(x: width * 0.24, y: height * 0.52))
        hills.addQuadCurve(to: CGPoint(x: width, y: height * 0.58), control: CGPoint(x: width * 0.78, y: height * 0.68))
        hills.addLine(to: CGPoint(x: width, y: height))
        hills.closeSubpath()
        context.fill(hills, with: .color(Color(red: 0.03, green: 0.05, blue: 0.14)))
        racks(top: 0.64, count: 9, tall: 0.12, color: Color(red: 0.09, green: 0.12, blue: 0.24), lights: 0.55, seed: 21,
              in: &context, size: size, time: time)
        racks(top: 0.74, count: 6, tall: 0.3, color: Color(red: 0.05, green: 0.07, blue: 0.15), lights: 1, seed: 34,
              in: &context, size: size, time: time)
    }

    /// A row of racks across the scene from `top` of the height down, `tall` of it high, each with
    /// shelves of lights: green for working, a few blue, and now and then an amber one.
    private func racks(top: CGFloat, count: Int, tall: CGFloat, color: Color, lights brightness: Double, seed: UInt64,
                       in context: inout GraphicsContext, size: CGSize, time: Double) {
        let slot = size.width / CGFloat(count)
        let rackWidth = slot * 0.84
        let height = size.height * tall
        var green = Path(), blue = Path(), amber = Path(), cases = Path(), shelves = Path()
        for rack in 0..<count {
            let frame = CGRect(x: slot * CGFloat(rack) + (slot - rackWidth) / 2, y: size.height * top, width: rackWidth, height: height)
            cases.addRoundedRect(in: frame, cornerSize: CGSize(width: 4, height: 4))
            let step = max(9, rackWidth * 0.2)
            var shelf = 0
            while CGFloat(shelf + 1) * step < height - 4 {
                let y = frame.minY + CGFloat(shelf + 1) * step
                shelves.addRect(CGRect(x: frame.minX + 4, y: y + step * 0.42, width: rackWidth - 8, height: 1))
                for light in 0..<4 {
                    let id = seed &+ UInt64(rack) &* 7_919 &+ UInt64(shelf) &* 104_729 &+ UInt64(light) &* 1_299_709
                    // Each light changes at its own moments, a few times a second at most.
                    let beat = UInt64(max(0, time * 1.5 + Double(id % 89) / 89 * 3))
                    var flip = SeededGenerator(seed: id &+ beat &* 2_654_435_761)
                    guard Double.random(in: 0...1, using: &flip) < 0.7 else { continue }
                    let dot = CGRect(x: frame.minX + 6 + CGFloat(light) * rackWidth * 0.15, y: y, width: max(2, rackWidth * 0.055),
                                     height: max(2, rackWidth * 0.055))
                    switch id % 11 {
                    case 0: amber.addEllipse(in: dot)
                    case 1, 2, 3: blue.addEllipse(in: dot)
                    default: green.addEllipse(in: dot)
                    }
                }
                shelf += 1
            }
        }
        context.fill(cases, with: .color(color))
        context.fill(shelves, with: .color(.white.opacity(0.07)))
        context.fill(green, with: .color(Color(red: 0.3, green: 1, blue: 0.5).opacity(brightness)))
        context.fill(blue, with: .color(Color(red: 0.35, green: 0.75, blue: 1).opacity(brightness)))
        context.fill(amber, with: .color(Color(red: 1, green: 0.7, blue: 0.2).opacity(brightness)))
    }
}

/// The Moon's surface at night: craters, the Lunar Base on the horizon with its beacon blinking,
/// and the Earth hanging in a black sky.
private struct LunarScene: View {
    let stage: SceneStage

    var body: some View {
        ZStack {
            SceneCanvas(stage: stage, fps: 2) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: Color(red: 0.01, green: 0.01, blue: 0.03), top: 0.55, bottom: 0.55)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let width = size.width, height = size.height
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: [.black, Color(red: 0.03, green: 0.04, blue: 0.1)]),
                                           startPoint: .zero, endPoint: CGPoint(x: 0, y: height)))
        SceneArt.stars(140, seed: 1_969, in: &context, area: CGRect(x: 0, y: 0, width: width, height: height * 0.75), time: time,
                       twinkles: false)
        earth(in: &context, center: CGPoint(x: width * 0.85, y: height * 0.235), radius: width * 0.075)
        // The ground: a wide curve of grey lit from above, with craters squashed by the low angle.
        let horizon = height * 0.68
        let bulge = width * 2.6
        let groundCenter = CGPoint(x: width * 0.5, y: horizon + bulge)
        let ground = SceneArt.circle(groundCenter, bulge)
        context.fill(ground, with: .linearGradient(Gradient(colors: [Color(white: 0.6), Color(white: 0.3), Color(white: 0.14)]),
                                                   startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: height)))
        var surface = context
        surface.clip(to: ground)
        var generator = SeededGenerator(seed: 11)
        for _ in 0..<16 {
            let x = SceneArt.unit(&generator) * width
            let near = 0.03 + 0.97 * SceneArt.unit(&generator)
            let across = (8 + 64 * near) * (0.6 + 0.7 * SceneArt.unit(&generator))
            let y = horizon + (height - horizon) * near + 6
            let crater = CGRect(x: x - across / 2, y: y - across * 0.14, width: across, height: across * 0.28)
            surface.fill(Path(ellipseIn: crater), with: .color(.black.opacity(0.28)))
            surface.stroke(Path(ellipseIn: crater.offsetBy(dx: 0, dy: across * 0.03)), with: .color(.white.opacity(0.16)), lineWidth: 1)
        }
        // The Lunar Base: a dome and a module, and an antenna with a blinking beacon.
        let baseX = width * 0.2
        let groundY = groundCenter.y - sqrt(max(0, bulge * bulge - (baseX - groundCenter.x) * (baseX - groundCenter.x)))
        let dome = width * 0.05
        var base = Path()
        base.addArc(center: CGPoint(x: baseX, y: groundY), radius: dome, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        base.closeSubpath()
        base.addRect(CGRect(x: baseX + dome * 0.8, y: groundY - dome * 0.7, width: dome * 1.6, height: dome * 0.7))
        context.fill(base, with: .linearGradient(Gradient(colors: [Color(white: 0.85), Color(white: 0.5)]),
                                                 startPoint: CGPoint(x: 0, y: groundY - dome), endPoint: CGPoint(x: 0, y: groundY)))
        let mast = CGPoint(x: baseX + dome * 1.9, y: groundY - dome * 0.7)
        let tip = CGPoint(x: mast.x, y: mast.y - dome * 1.4)
        var antenna = Path()
        antenna.move(to: mast)
        antenna.addLine(to: tip)
        context.stroke(antenna, with: .color(Color(white: 0.75)), lineWidth: 1.5)
        let isOn = Int(time * 2) % 2 == 0
        context.fill(SceneArt.circle(tip, 9), with: .radialGradient(Gradient(colors: [Color.red.opacity(isOn ? 0.6 : 0.12), .clear]),
                                                                     center: tip, startRadius: 0, endRadius: 9))
        context.fill(SceneArt.circle(tip, isOn ? 3 : 2), with: .color(isOn ? .red : Color(red: 0.5, green: 0.1, blue: 0.1)))
    }

    /// The Earth, half in night: oceans, land, a few clouds and a thin blue haze.
    private func earth(in context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
        context.fill(SceneArt.circle(center, radius * 1.4),
                     with: .radialGradient(Gradient(colors: [Color(red: 0.35, green: 0.6, blue: 1).opacity(0.35), .clear]),
                                           center: center, startRadius: radius * 0.95, endRadius: radius * 1.4))
        var globe = context
        globe.clip(to: SceneArt.circle(center, radius))
        globe.fill(SceneArt.circle(center, radius),
                   with: .radialGradient(Gradient(colors: [Color(red: 0.3, green: 0.6, blue: 1), Color(red: 0.05, green: 0.2, blue: 0.55)]),
                                         center: CGPoint(x: center.x + radius * 0.3, y: center.y - radius * 0.3),
                                         startRadius: 0, endRadius: radius * 1.6))
        var generator = SeededGenerator(seed: 3)
        for _ in 0..<6 {
            let spot = CGPoint(x: center.x + (SceneArt.unit(&generator) * 1.6 - 0.8) * radius,
                               y: center.y + (SceneArt.unit(&generator) * 1.6 - 0.8) * radius)
            let size = radius * (0.25 + 0.3 * SceneArt.unit(&generator))
            globe.fill(Path(ellipseIn: CGRect(x: spot.x - size, y: spot.y - size * 0.6, width: size * 2, height: size * 1.2)),
                       with: .color(Color(red: 0.3, green: 0.55, blue: 0.3).opacity(0.85)))
        }
        for _ in 0..<4 {
            let y = center.y + (SceneArt.unit(&generator) * 1.5 - 0.75) * radius
            let across = radius * (0.6 + 0.8 * SceneArt.unit(&generator))
            let x = center.x - across / 2 + (SceneArt.unit(&generator) * 0.8 - 0.4) * radius
            globe.fill(Path(roundedRect: CGRect(x: x, y: y, width: across, height: radius * 0.12), cornerRadius: radius * 0.06),
                       with: .color(.white.opacity(0.55)))
        }
        globe.fill(SceneArt.circle(CGPoint(x: center.x - radius * 0.95, y: center.y + radius * 0.25), radius * 1.15),
                   with: .color(.black.opacity(0.72)))
    }
}

/// A nebula where stars are forged: clouds of violet and rose drifting slowly, and stars
/// twinkling, the brightest with a sparkle.
private struct DeepSpaceScene: View {
    let stage: SceneStage

    private static let colors: [Color] = [
        Color(red: 0.02, green: 0.02, blue: 0.08), Color(red: 0.25, green: 0.05, blue: 0.35), Color(red: 0.03, green: 0.02, blue: 0.1),
        Color(red: 0.1, green: 0.15, blue: 0.4), Color(red: 0.55, green: 0.15, blue: 0.5), Color(red: 0.05, green: 0.25, blue: 0.35),
        Color(red: 0.02, green: 0.02, blue: 0.06), Color(red: 0.2, green: 0.05, blue: 0.3), Color(red: 0.02, green: 0.03, blue: 0.08),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15, paused: stage.isStill)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                Color(red: 0.01, green: 0.01, blue: 0.04)
                MeshGradient(width: 3, height: 3, points: points(time), colors: Self.colors)
                    .opacity(0.9)
                Canvas { context, size in
                    SceneArt.stars(150, seed: 4_004, in: &context, area: CGRect(origin: .zero, size: size), time: time)
                }
                CoinGlow(stage: stage, color: Color(red: 0.75, green: 0.35, blue: 0.9).opacity(0.28), reach: 0.5)
                SceneWash(base: Color(red: 0.01, green: 0.01, blue: 0.04), top: 0.55, bottom: 0.6)
            }
        }
    }

    /// The nebula's points, each drifting slowly around its place (the corners stay put).
    private func points(_ time: Double) -> [SIMD2<Float>] {
        let t = Float(time.truncatingRemainder(dividingBy: 10_000))
        let top: Float = 0.5 + 0.1 * sin(t * 0.13), bottom: Float = 0.5 + 0.1 * cos(t * 0.12)
        let left: Float = 0.5 + 0.08 * cos(t * 0.11), right: Float = 0.5 + 0.08 * sin(t * 0.15)
        let middleX: Float = 0.5 + 0.08 * sin(t * 0.21), middleY: Float = 0.45 + 0.06 * cos(t * 0.17)
        return [
            SIMD2(0, 0), SIMD2(top, 0), SIMD2(1, 0),
            SIMD2(0, left), SIMD2(middleX, middleY), SIMD2(1, right),
            SIMD2(0, 1), SIMD2(bottom, 1), SIMD2(1, 1),
        ]
    }
}

/// A black hole behind the coin: its accretion disk swirling around it, the near side passing in
/// front of the hole, and a ring of bent light just past the coin's edge.
private struct BlackHoleScene: View {
    let stage: SceneStage

    var body: some View {
        ZStack {
            SceneCanvas(stage: stage) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: .black, top: 0.55, bottom: 0.6)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0, green: 0, blue: 0.015)))
        SceneArt.stars(110, seed: 1_916, in: &context, area: CGRect(origin: .zero, size: size), time: time, twinkles: false)
        let center = stage.center
        let radius = max(stage.radius, 20)
        let hot = Color(red: 1, green: 0.88, blue: 0.6), warm = Color(red: 1, green: 0.52, blue: 0.12)
        let deep = Color(red: 0.55, green: 0.1, blue: 0.04)
        // The disk, in its own tilted and flattened frame, where it's a ring.
        var disk = context
        disk.translateBy(x: center.x, y: center.y)
        disk.rotate(by: .degrees(-10))
        disk.scaleBy(x: 1, y: 0.22)
        let outer = radius * 3.4, inner = radius * 1.25
        var ring = Path(ellipseIn: CGRect(x: -outer, y: -outer, width: outer * 2, height: outer * 2))
        ring.addEllipse(in: CGRect(x: -inner, y: -inner, width: inner * 2, height: inner * 2))
        let spin = Angle.radians((time * 0.5).truncatingRemainder(dividingBy: 2 * .pi))
        let swirl = GraphicsContext.Shading.conicGradient(Gradient(colors: [hot, warm, deep, warm, hot, warm, deep, warm, hot]),
                                                          center: .zero, angle: spin)
        let fade = GraphicsContext.Shading.radialGradient(Gradient(colors: [.clear, .black.opacity(0.2), .black.opacity(0.92)]),
                                                          center: .zero, startRadius: inner, endRadius: outer)
        // The far half first...
        var far = disk
        far.clip(to: Path(CGRect(x: -outer, y: -outer, width: outer * 2, height: outer)))
        far.fill(ring, with: swirl, style: FillStyle(eoFill: true))
        far.fill(ring, with: fade, style: FillStyle(eoFill: true))
        // ...then the hole's shadow and its ring of bent light...
        context.fill(SceneArt.circle(center, radius * 1.45),
                     with: .radialGradient(Gradient(colors: [warm.opacity(0), warm.opacity(0.55), warm.opacity(0)]),
                                           center: center, startRadius: radius, endRadius: radius * 1.45))
        context.stroke(SceneArt.circle(center, radius * 1.12), with: .color(hot.opacity(0.8)), lineWidth: max(1.5, radius * 0.025))
        context.fill(SceneArt.circle(center, radius * 1.08), with: .color(.black))
        // ...and the near half in front of it.
        var near = disk
        near.clip(to: Path(CGRect(x: -outer, y: 0, width: outer * 2, height: outer)))
        near.fill(ring, with: swirl, style: FillStyle(eoFill: true))
        near.fill(ring, with: fade, style: FillStyle(eoFill: true))
    }
}

/// Bubble universes of every color drifting through a violet dark, each with a galaxy of its own.
private struct MultiverseScene: View {
    let stage: SceneStage

    var body: some View {
        ZStack {
            SceneCanvas(stage: stage) { context, size, time in draw(in: &context, size: size, time: time) }
            SceneWash(base: Color(red: 0.03, green: 0.01, blue: 0.08), top: 0.55, bottom: 0.6)
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: [Color(red: 0.03, green: 0.01, blue: 0.08), Color(red: 0.09, green: 0.03, blue: 0.17)]),
                                           startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
        SceneArt.stars(120, seed: 4_242, in: &context, area: CGRect(origin: .zero, size: size), time: time)
        let hues = [Color(red: 0.2, green: 0.85, blue: 1), Color(red: 1, green: 0.3, blue: 0.8), Color(red: 1, green: 0.8, blue: 0.25),
                    Color(red: 0.35, green: 1, blue: 0.55), Color(red: 0.6, green: 0.4, blue: 1), Color(red: 1, green: 0.5, blue: 0.2),
                    Color(red: 0.3, green: 0.5, blue: 1)]
        var generator = SeededGenerator(seed: 10)
        var layer = context
        layer.blendMode = .plusLighter
        for hue in hues {
            let home = CGPoint(x: (0.05 + 0.9 * SceneArt.unit(&generator)) * size.width,
                               y: (0.12 + 0.8 * SceneArt.unit(&generator)) * size.height)
            let radius = size.width * (0.07 + 0.13 * SceneArt.unit(&generator))
            let phase = Double.random(in: 0...(2 * .pi), using: &generator)
            let spot = CGPoint(x: home.x + CGFloat(cos(time * 0.13 + phase)) * 22, y: home.y + CGFloat(sin(time * 0.11 + phase * 1.3)) * 18)
            let bubble = SceneArt.circle(spot, radius)
            layer.fill(bubble, with: .radialGradient(Gradient(colors: [hue.opacity(0.5), hue.opacity(0.16), hue.opacity(0.03)]),
                                                     center: CGPoint(x: spot.x - radius * 0.3, y: spot.y - radius * 0.3),
                                                     startRadius: 0, endRadius: radius * 1.3))
            layer.stroke(bubble, with: .color(hue.opacity(0.5)), lineWidth: 1.2)
            var galaxy = layer
            galaxy.translateBy(x: spot.x + radius * 0.15, y: spot.y + radius * 0.1)
            galaxy.rotate(by: .radians((phase + time * 0.05).truncatingRemainder(dividingBy: 2 * .pi)))
            galaxy.scaleBy(x: 1, y: 0.4)
            galaxy.fill(SceneArt.circle(.zero, radius * 0.22),
                        with: .radialGradient(Gradient(colors: [.white.opacity(0.8), hue.opacity(0.4), .clear]),
                                              center: .zero, startRadius: 0, endRadius: radius * 0.22))
        }
    }
}

// MARK: - Settings

/// Every main page's background, a page at a time: the Mine tab's shown with the coin where it
/// sits, the others with a few rows where the page's cards go.
struct BackgroundPicker: View {
    @Environment(GameStore.self) private var store
    @State private var page = AppTab.mine
    @AppStorage(Preferences.mineBackdropKey) private var mine = AppTab.mine.standardBackdrop
    @AppStorage(Preferences.shopBackdropKey) private var shop = AppTab.shop.standardBackdrop
    @AppStorage(Preferences.arcadeBackdropKey) private var arcade = AppTab.arcade.standardBackdrop
    @AppStorage(Preferences.trophiesBackdropKey) private var trophies = AppTab.trophies.standardBackdrop
    @AppStorage(Preferences.settingsBackdropKey) private var settings = AppTab.settings.standardBackdrop
    @AppStorage(Preferences.coinFinishKey) private var finish = CoinFinish.gold

    var body: some View {
        let shownFinish = store.game.shown(finish)
        let picked = binding(for: page)
        let shown = store.game.shownBackdrop(picked.wrappedValue, on: page)
        LookGrid(selected: picked,
                 intro: "A background for each page. Night scenes keep their page dark.",
                 tint: page == .mine ? shownFinish.glow : page.tint, standard: page.standardBackdrop) {
            // One background everywhere it's unlocked, in a tap.
            let pages = AppTab.allCases.filter { store.game.shownBackdrop(shown, on: $0) == shown }
            Button {
                for other in pages { binding(for: other).wrappedValue = shown }
            } label: {
                Label("Use on All Pages", systemImage: "square.on.square")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .tint(Theme.accent)
            .disabled(pages.allSatisfy { store.game.shownBackdrop(binding(for: $0).wrappedValue, on: $0) == shown })
        } preview: { backdrop, size in
            preview(backdrop, size: size, finish: shownFinish)
        }
        // The page to pick for, at the bottom within reach of a thumb.
        .safeAreaInset(edge: .bottom) {
            Picker("Page", selection: $page) {
                ForEach(AppTab.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(8)
            .glassEffect(.regular, in: .rect(cornerRadius: 20))
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }

    /// Where `page`'s background is kept.
    private func binding(for page: AppTab) -> Binding<MineBackdrop> {
        switch page {
        case .mine: $mine
        case .shop: $shop
        case .arcade: $arcade
        case .trophies: $trophies
        case .settings: $settings
        }
    }

    /// A background as `page` shows it: with the coin on Mine, with a few cards on the others.
    private func preview(_ backdrop: MineBackdrop, size: CGFloat, finish: CoinFinish) -> some View {
        let height = size * 1.5
        let coin = MineScene.previewCoin(in: CGSize(width: size, height: height))
        return Group {
            if page == .mine {
                MineScene(backdrop: backdrop, isStill: size < 100)
                    .overlay {
                        CoinArt(finish: finish)
                            .frame(width: coin.width, height: coin.height)
                            .position(x: coin.midX, y: coin.midY)
                    }
            } else {
                Group {
                    if backdrop == .clean {
                        AppBackground(tint: page.tint)
                    } else {
                        MineScene(backdrop: backdrop, tint: page.tint, showsCoinGlow: false, isStill: size < 100)
                    }
                }
                .overlay {
                    // Where a page's cards would sit.
                    VStack(spacing: size * 0.06) {
                        ForEach(0..<3, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: size * 0.05, style: .continuous)
                                .fill(.regularMaterial)
                                .frame(height: size * 0.22)
                        }
                    }
                    .padding(.horizontal, size * 0.1)
                }
            }
        }
        .frame(width: size, height: height)
        .clipShape(.rect(cornerRadius: size * 0.12))
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.12)
                .strokeBorder(.white.opacity(0.15))
        }
    }
}
