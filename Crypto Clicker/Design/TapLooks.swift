import SwiftUI
import CryptoClickerKit

// What a tap sends flying besides its effect: the coins it earned, floating up in a style
// (`TapNumberStyle` in the kit), and what rains down behind the Mine tab (`TapRain`).

// MARK: - Tap numbers

extension TapNumberStyle {
    /// What goes before the number: a plus, or Stonks' arrow.
    var prefix: String { self == .stonks ? "▲ " : "+" }

    /// What goes after it.
    var suffix: String { self == .cosmic ? " ✦" : "" }

    /// How far it rises, in points.
    var rise: CGFloat {
        switch self {
        case .classic, .neon, .rainbow, .prism: 100
        case .clean, .stonks: 90
        case .comic: 80
        case .arcade: 108
        case .fire: 115
        case .cosmic: 110
        case .starlight: 75
        }
    }

    /// How far it drifts sideways as it rises: Stonks heads up and to the right.
    var drift: CGFloat { self == .stonks ? 60 : 0 }

    /// Its size as it appears, at its peak just after, and as it fades: Comic pops, Starlight flares.
    var scales: (start: CGFloat, peak: CGFloat, end: CGFloat) {
        switch self {
        case .comic: (0.4, 1.25, 1)
        case .starlight: (0.6, 1.1, 1.35)
        default: (1, 1, 1)
        }
    }
}

/// A tap's coins in a style: the text, without the motion.
struct TapNumberText: View {
    /// The number, without its sign.
    let text: String
    let style: TapNumberStyle
    /// The font size, in points.
    var size: CGFloat = 28
    /// 0 to 1, different for each tap: Prism's hue.
    var seed = 0.0

    var body: some View {
        styled(Text(style.prefix + text + style.suffix))
            .monospacedDigit()
            .lineLimit(1)
    }

    @ViewBuilder
    private func styled(_ label: Text) -> some View {
        switch style {
        case .classic:
            label.font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.gold)
                .shadow(color: .black.opacity(0.6), radius: 3, y: 1)
        case .clean:
            label.font(.system(size: size * 0.85, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
        case .comic:
            // A black outline, from four hard shadows.
            label.font(.system(size: size * 1.15, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 1, green: 0.87, blue: 0.15))
                .shadow(color: .black, radius: 0, x: 1.5, y: 1.5)
                .shadow(color: .black, radius: 0, x: -1.5, y: -1.5)
                .shadow(color: .black, radius: 0, x: 1.5, y: -1.5)
                .shadow(color: .black, radius: 0, x: -1.5, y: 1.5)
        case .neon:
            label.font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.8, green: 1, blue: 1))
                .shadow(color: Color(red: 0.1, green: 0.9, blue: 1), radius: 4)
                .shadow(color: Color(red: 0.1, green: 0.9, blue: 1), radius: 10)
        case .arcade:
            label.font(.system(size: size * 0.9, weight: .black, design: .monospaced))
                .foregroundStyle(Color(red: 0.35, green: 1, blue: 0.4))
                .shadow(color: Color(red: 0, green: 0.3, blue: 0.08), radius: 0, x: 3, y: 3)
        case .fire:
            label.font(.system(size: size, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.45), .orange, Color(red: 0.95, green: 0.15, blue: 0.05)],
                                                startPoint: .top, endPoint: .bottom))
                .shadow(color: .orange.opacity(0.9), radius: 7)
                .shadow(color: .red.opacity(0.6), radius: 2, y: 1)
        case .stonks:
            label.font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(red: 0.25, green: 0.95, blue: 0.45))
                .shadow(color: .black.opacity(0.6), radius: 3, y: 1)
        case .rainbow:
            label.font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple],
                                                startPoint: .leading, endPoint: .trailing))
                .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
        case .cosmic:
            label.font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [Color(red: 0.78, green: 0.55, blue: 1), Color(red: 1, green: 0.45, blue: 0.85),
                                                         Color(red: 0.45, green: 0.85, blue: 1)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: Color(red: 0.6, green: 0.3, blue: 1), radius: 8)
        case .prism:
            label.font(.system(size: size, weight: .heavy, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
                .hueRotation(.degrees(seed * 360))
                .shadow(color: .white.opacity(0.8), radius: 4)
        case .starlight:
            label.font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .white, radius: 5)
                .shadow(color: Color(red: 0.5, green: 0.7, blue: 1), radius: 12)
        }
    }
}

/// Where a floating number is in its rise.
struct FloatPose {
    var x: CGFloat = 0
    var y: CGFloat = 0
    var scale: CGFloat = 1
    var opacity: Double = 1
}

/// A tap's coins floating up from the coin in the style picked in Settings, then fading.
struct FloatingNumber: View {
    /// The number, without its sign.
    let text: String
    let style: TapNumberStyle
    /// 0 to 1, different for each tap: Comic's tilt and Prism's hue.
    var seed = 0.5
    @ScaledMetric(relativeTo: .title) private var size: CGFloat = 28
    @State private var started = false

    var body: some View {
        TapNumberText(text: text, style: style, size: size, seed: seed)
            .minimumScaleFactor(0.4) // Long values shrink instead of running off the screen.
            .frame(maxWidth: 300)
            .rotationEffect(.degrees(style == .comic ? (seed - 0.5) * 24 : 0))
            .keyframeAnimator(initialValue: FloatPose(scale: style.scales.start), trigger: started) { content, pose in
                content
                    .scaleEffect(pose.scale)
                    // Arcade's numbers step up a few points at a time, like an old game's.
                    .offset(x: pose.x, y: style == .arcade ? (pose.y / 18).rounded() * 18 : pose.y)
                    .opacity(pose.opacity)
            } keyframes: { _ in
                // Quick off the coin, slowing as it goes.
                KeyframeTrack(\.y) {
                    CubicKeyframe(-style.rise, duration: 0.9, startVelocity: -style.rise * 2.2, endVelocity: 0)
                }
                KeyframeTrack(\.x) {
                    CubicKeyframe(style.drift, duration: 0.9, startVelocity: style.drift * 2.2, endVelocity: 0)
                }
                KeyframeTrack(\.scale) {
                    SpringKeyframe(style.scales.peak, duration: 0.16)
                    CubicKeyframe(style.scales.end, duration: 0.74)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(1, duration: 0.55)
                    LinearKeyframe(0, duration: 0.35)
                }
            }
            .onAppear { started = true }
    }
}

/// The tap number styles: a coin to try the one picked, with what a tap earns now, then all of
/// them.
struct TapNumbersPicker: View {
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.tapNumbersKey) private var selected = TapNumberStyle.classic
    @AppStorage(Preferences.coinFinishKey) private var finish = CoinFinish.gold
    @AppStorage(Preferences.coinRimKey) private var rim = CoinRim.plain
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var floaters: [Floater] = []
    @State private var taps = 0

    struct Floater: Identifiable {
        let id: Int
        let style: TapNumberStyle
        let x: CGFloat
        let seed: Double
    }

    var body: some View {
        let game = store.game
        let shownFinish = game.shown(finish)
        let sample = CoinFormat.short(max(1, game.tapValue(at: .now)))
        LookGrid(selected: $selected, intro: "Tap the big coin to try one.",
                 tint: shownFinish.glow, tryIt: { play(game.shown(selected)) }) { style, size in
            if size > 100 {
                CoinArt(finish: shownFinish)
                    .overlay { CoinRimView(rim: game.shown(rim), color: shownFinish.glow) }
                    .frame(width: size, height: size)
                    .overlay {
                        ZStack {
                            ForEach(floaters) { floater in
                                FloatingNumber(text: sample, style: floater.style, seed: floater.seed)
                                    .offset(x: floater.x, y: -40)
                            }
                        }
                        .allowsHitTesting(false)
                    }
            } else {
                TapNumberText(text: sample, style: style, size: 17, seed: 0.3)
                    .minimumScaleFactor(0.5)
                    .frame(width: size + 24, height: size)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps) { _, _ in haptics }
        .onChange(of: selected) { _, style in play(style) }
    }

    private func play(_ style: TapNumberStyle) {
        taps += 1
        let floater = Floater(id: taps, style: style, x: .random(in: -50...50), seed: .random(in: 0...1))
        floaters.append(floater)
        if floaters.count > 8 { floaters.removeFirst(floaters.count - 8) }
        Task {
            try? await Task.sleep(for: .seconds(1))
            floaters.removeAll { $0.id == floater.id }
        }
    }
}

// MARK: - Rain

extension TapRain {
    /// What falls, for the rains of an emoji or a sign (the coins, meteors and galaxies are drawn).
    var glyph: String? {
        switch self {
        case .gems: "💎"
        case .cash: "💵"
        case .pizza: "🍕"
        case .moneyBags: "💰"
        case .lambos: "🏎️"
        case .bitcoinSigns: "₿"
        case .moons: "🌕"
        case .planets: "🪐"
        case .coins, .none, .meteors, .galaxies: nil
        }
    }

    /// The glyph as it's drawn, 40 points tall: the bitcoin sign heavy and orange.
    var glyphText: Text? {
        guard let glyph else { return nil }
        if self == .bitcoinSigns {
            return Text(glyph).font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundStyle(Theme.bitcoin)
        }
        return Text(glyph).font(.system(size: 40))
    }
}

/// Drawing one of a rain's falling things, for the Mine tab and the pickers.
enum RainArt {
    /// One coin, gem, bill or other glyph at `position`, `diameter` across and turned by `angle`;
    /// `flip` squashes the coins' and bills' width as they turn over.
    static func draw(_ rain: TapRain, glyph: GraphicsContext.ResolvedText?, coin: GraphicsContext.ResolvedImage,
                     at position: CGPoint, diameter: Double, angle: Double, flip: Double, opacity: Double,
                     in context: inout GraphicsContext) {
        var layer = context
        layer.opacity = opacity
        layer.translateBy(x: position.x, y: position.y)
        layer.rotate(by: .radians(angle))
        switch rain {
        case .none:
            return
        case .coins:
            layer.scaleBy(x: max(0.08, abs(flip)), y: 1)
            layer.draw(coin, in: CGRect(x: -diameter / 2, y: -diameter / 2, width: diameter, height: diameter))
        case .galaxies:
            galaxy(at: .zero, diameter: diameter, angle: 0, opacity: 1, in: &layer)
        case .meteors:
            meteor(at: .zero, heading: atan2(1, -0.55), length: diameter * 2.6, size: diameter * 0.45, opacity: 1, in: &layer)
        default:
            guard let glyph else { return }
            if rain == .cash { layer.scaleBy(x: max(0.15, abs(flip)), y: 1) }
            layer.scaleBy(x: diameter / 40, y: diameter / 40)
            layer.draw(glyph, at: .zero, anchor: .center)
        }
    }

    /// A meteor: a bright head with a fiery tail streaming behind it, heading `heading` radians.
    static func meteor(at head: CGPoint, heading: Double, length: Double, size: Double, opacity: Double,
                       in context: inout GraphicsContext) {
        let tail = CGPoint(x: head.x - cos(heading) * length, y: head.y - sin(heading) * length)
        var layer = context
        layer.opacity = opacity
        var streak = Path()
        streak.move(to: tail)
        streak.addLine(to: head)
        layer.stroke(streak, with: .linearGradient(Gradient(colors: [Color(red: 1, green: 0.4, blue: 0.1).opacity(0), Color(red: 1, green: 0.6, blue: 0.2),
                                                                     Color(red: 1, green: 0.95, blue: 0.7)]),
                                                   startPoint: tail, endPoint: head),
                     style: StrokeStyle(lineWidth: size * 0.5, lineCap: .round))
        layer.fill(Path(ellipseIn: CGRect(x: head.x - size * 0.45, y: head.y - size * 0.45, width: size * 0.9, height: size * 0.9)),
                   with: .radialGradient(Gradient(colors: [.white, Color(red: 1, green: 0.85, blue: 0.4), Color(red: 1, green: 0.5, blue: 0.1).opacity(0)]),
                                         center: head, startRadius: 0, endRadius: size * 0.6))
    }

    /// A spiral galaxy seen at a slant: a glowing core and two arms.
    static func galaxy(at center: CGPoint, diameter: Double, angle: Double, opacity: Double, in context: inout GraphicsContext) {
        var layer = context
        layer.opacity = opacity
        layer.translateBy(x: center.x, y: center.y)
        layer.rotate(by: .radians(angle))
        layer.scaleBy(x: 1, y: 0.45)
        let radius = diameter * 0.6
        layer.fill(Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)),
                   with: .radialGradient(Gradient(colors: [.white, Color(red: 0.8, green: 0.6, blue: 1).opacity(0.85),
                                                           Color(red: 0.4, green: 0.3, blue: 0.95).opacity(0)]),
                                         center: .zero, startRadius: 0, endRadius: radius))
        var arms = Path()
        arms.addArc(center: .zero, radius: radius * 0.62, startAngle: .degrees(0), endAngle: .degrees(130), clockwise: false)
        arms.move(to: CGPoint(x: -radius * 0.62, y: 0))
        arms.addArc(center: .zero, radius: radius * 0.62, startAngle: .degrees(180), endAngle: .degrees(310), clockwise: false)
        layer.stroke(arms, with: .color(Color(red: 0.85, green: 0.75, blue: 1).opacity(0.7)),
                     style: StrokeStyle(lineWidth: diameter * 0.08, lineCap: .round))
    }
}

/// One of a rain's falling things, held still, for tiles and lists.
struct RainIcon: View {
    let rain: TapRain
    var size: CGFloat = 40

    var body: some View {
        Canvas { context, area in
            let center = CGPoint(x: area.width / 2, y: area.height / 2)
            let diameter = Double(min(area.width, area.height)) * 0.8
            switch rain {
            case .none:
                // A clear sky: nothing falls.
                context.draw(context.resolve(Text(Image(systemName: "nosign")).font(.system(size: diameter * 0.75, weight: .semibold))
                    .foregroundStyle(Theme.subtext)), at: center, anchor: .center)
            case .meteors:
                // Head low on the left, its tail up to the right.
                RainArt.meteor(at: CGPoint(x: center.x - diameter * 0.25, y: center.y + diameter * 0.3), heading: atan2(1, -0.55),
                               length: diameter * 0.95, size: diameter * 0.4, opacity: 1, in: &context)
            case .galaxies:
                RainArt.galaxy(at: center, diameter: diameter * 0.9, angle: -0.4, opacity: 1, in: &context)
            default:
                RainArt.draw(rain, glyph: rain.glyphText.map { context.resolve($0) }, coin: context.resolve(Image("CoinSmall")),
                             at: center, diameter: diameter, angle: 0, flip: 1, opacity: 1, in: &context)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The rains: a window onto the Mine tab where the one picked falls, then all of them.
struct TapRainPicker: View {
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.tapRainKey) private var selected = TapRain.coins
    @AppStorage(Preferences.mineBackdropKey) private var backdrop = MineBackdrop.bitcoin
    @AppStorage(Preferences.coinFinishKey) private var finish = CoinFinish.gold
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var effects = Effects()
    @State private var taps = 0

    var body: some View {
        let game = store.game
        let shownFinish = game.shown(finish)
        LookGrid(selected: $selected, intro: "Rains down on the Mine tab as you tap. Tap the preview to try one.",
                 tint: shownFinish.glow, tryIt: { play(game.shown(selected)) }) { rain, size in
            if size > 100 {
                let height = size * 1.5
                let coin = MineScene.previewCoin(in: CGSize(width: size, height: height))
                MineScene(backdrop: game.shown(backdrop))
                    .overlay { EffectsLayer(effects: effects) }
                    .overlay {
                        CoinArt(finish: shownFinish)
                            .frame(width: coin.width, height: coin.height)
                            .position(x: coin.midX, y: coin.midY)
                    }
                    .frame(width: size, height: height)
                    .clipShape(.rect(cornerRadius: size * 0.12))
            } else {
                RainIcon(rain: rain, size: size * 0.8)
                    .frame(width: size, height: size)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps) { _, _ in haptics }
        .onChange(of: selected) { _, rain in play(rain) }
        .onAppear { effects.rainCoins(6, rain: store.game.shown(selected)) }
    }

    private func play(_ rain: TapRain) {
        taps += 1
        effects.rainCoins(6, rain: rain)
    }
}
