import SwiftUI
import CryptoClickerKit

// The coin's rim and what a tap sets off: two of the Mine tab's looks (`CoinRim` and
// `CoinTapEffect` in the kit), with their pickers.

/// The rim around the coin, drawn just outside its edge. The livelier rims move; with Reduce
/// Motion on they hold still.
struct CoinRimView: View {
    let rim: CoinRim
    /// The finish's glow, which tints the glow, pulse and orbit rims and the planet's rings.
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            Group {
                switch rim {
                case .plain:
                    Color.clear
                case .glow:
                    glow(side: side, strength: 1)
                case .neon:
                    neon(side: side)
                default:
                    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
                        moving(side: side, time: reduceMotion ? 0.4 : timeline.date.timeIntervalSinceReferenceDate)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func glow(side: CGFloat, strength: Double) -> some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.85 * strength), lineWidth: side * 0.035)
                .blur(radius: side * 0.035)
            Circle()
                .stroke(color.mix(with: .white, by: 0.35).opacity(strength), lineWidth: max(1.5, side * 0.01))
        }
        .frame(width: side * 1.03, height: side * 1.03)
    }

    private func neon(side: CGFloat) -> some View {
        let cyan = Color(red: 0.2, green: 1, blue: 0.95), pink = Color(red: 1, green: 0.25, blue: 0.85)
        return ZStack {
            Circle()
                .stroke(pink, lineWidth: max(1.5, side * 0.012))
                .frame(width: side * 1.075, height: side * 1.075)
                .shadow(color: pink, radius: side * 0.025)
            Circle()
                .stroke(cyan, lineWidth: max(2, side * 0.016))
                .frame(width: side * 1.035, height: side * 1.035)
                .shadow(color: cyan, radius: side * 0.04)
                .shadow(color: cyan, radius: side * 0.015)
        }
    }

    @ViewBuilder
    private func moving(side: CGFloat, time: Double) -> some View {
        switch rim {
        case .pulse:
            // Two quick beats, then a rest.
            let beat = time.truncatingRemainder(dividingBy: 1.2)
            let swell = max(0, 1 - abs(beat - 0.12) / 0.12) + 0.7 * max(0, 1 - abs(beat - 0.42) / 0.12)
            glow(side: side, strength: 0.35 + 0.65 * min(1, swell))
                .scaleEffect(1 + 0.035 * min(1, swell))
        case .orbit:
            orbit(side: side, time: time)
        case .fire:
            let flicker = 0.78 + 0.22 * sin(time * 13) * sin(time * 7.3)
            let flames = AngularGradient(colors: [.red, .orange, .yellow, .orange, .red, .orange, .yellow, .red],
                                         center: .center, angle: .degrees(time * 90))
            ZStack {
                Circle().stroke(flames, lineWidth: side * 0.05).blur(radius: side * 0.03).opacity(flicker)
                Circle().stroke(flames, lineWidth: max(2, side * 0.014))
            }
            .frame(width: side * 1.05, height: side * 1.05)
        case .rainbow:
            let colors: [Color] = [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .red]
            let ring = AngularGradient(colors: colors, center: .center, angle: .degrees(time * 60))
            ZStack {
                Circle().stroke(ring, lineWidth: side * 0.03).blur(radius: side * 0.025)
                Circle().stroke(ring, lineWidth: max(2, side * 0.013))
            }
            .frame(width: side * 1.04, height: side * 1.04)
        case .diamond:
            diamond(side: side, time: time)
        case .circuit:
            circuit(side: side, time: time)
        case .ticker:
            ticker(side: side, time: time)
        case .plasma:
            plasma(side: side, time: time)
        case .statusLights:
            statusLights(side: side, time: time)
        case .moonOrbit:
            moonOrbit(side: side, time: time)
        case .corona:
            corona(side: side, time: time)
        case .planetRings:
            planetRings(side: side, time: time)
        case .manyWorlds:
            manyWorlds(side: side, time: time)
        case .plain, .glow, .neon:
            Color.clear
        }
    }

    /// The point `angle` radians around a circle.
    static func point(on center: CGPoint, radius: CGFloat, angle: CGFloat) -> CGPoint {
        CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
    }

    /// A circle as a path.
    static func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    /// A path covering `size` with `hole` in it: drawing through it with the even-odd rule shows
    /// only what's outside the hole (the part of a rim that passes behind the coin).
    static func outside(_ hole: Path, in size: CGSize) -> Path {
        var path = Path(CGRect(origin: .zero, size: size))
        path.addPath(hole)
        return path
    }

    /// A ring of small green lights, like the ones on a server rack: each blinks at its own pace, and
    /// a brighter one runs around them.
    private func statusLights(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius: CGFloat = side * 0.535
            let green = Color(red: 0.25, green: 1, blue: 0.45)
            let count = 28
            let lead = (time * 9).truncatingRemainder(dividingBy: Double(count))
            context.stroke(Self.circle(center, radius), with: .color(.black.opacity(0.35)), lineWidth: side * 0.04)
            for light in 0..<count {
                let angle: CGFloat = CGFloat(light) / CGFloat(count) * 2 * .pi - .pi / 2
                let point = Self.point(on: center, radius: radius, angle: angle)
                // Each has its own rhythm; the leader and the two behind it shine.
                let pace = 1.3 + Double((light * 7) % 5) * 0.45
                let blink = sin(time * pace + Double(light) * 1.9) > -0.35 ? 0.75 : 0.2
                let behind = (lead - Double(light) + Double(count)).truncatingRemainder(dividingBy: Double(count))
                let strength = max(blink, behind < 3 ? 1 - behind * 0.2 : 0)
                let dot: CGFloat = side * 0.021
                context.fill(Self.circle(point, dot * 1.9),
                             with: .radialGradient(Gradient(colors: [green.opacity(0.55 * strength), green.opacity(0)]),
                                                   center: point, startRadius: 0, endRadius: dot * 1.9))
                context.fill(Self.circle(point, dot * 0.62), with: .color(green.opacity(0.25 + 0.75 * strength)))
            }
        }
        .frame(width: side * 1.2, height: side * 1.2)
    }

    /// Three sparks chasing each other around the edge, each with a short tail.
    private func orbit(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius: CGFloat = side * 0.53
            let ring = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.stroke(Path(ellipseIn: ring), with: .color(color.opacity(0.35)), lineWidth: max(1, side * 0.006))
            for spark in 0..<3 {
                let lead: CGFloat = CGFloat(time) * 1.7 + CGFloat(spark) * 2 * .pi / 3
                for trail in 0..<6 {
                    let angle: CGFloat = lead - CGFloat(trail) * 0.07
                    let point = Self.point(on: center, radius: radius, angle: angle)
                    let dot: CGFloat = side * (0.035 - 0.004 * CGFloat(trail))
                    var glow = context
                    if trail == 0 { glow.addFilter(.shadow(color: Theme.gold, radius: side * 0.03)) }
                    let shade: Color = trail == 0 ? .white : Theme.gold
                    glow.fill(Path(ellipseIn: CGRect(x: point.x - dot / 2, y: point.y - dot / 2, width: dot, height: dot)),
                              with: .color(shade.opacity(1 - Double(trail) * 0.15)))
                }
            }
        }
        .frame(width: side * 1.2, height: side * 1.2)
    }

    /// A thin bright ring with eight glints twinkling in turn.
    private func diamond(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius: CGFloat = side * 0.52
            let circle = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            var ring = context
            ring.addFilter(.shadow(color: .cyan.opacity(0.8), radius: side * 0.02))
            ring.stroke(Path(ellipseIn: circle), with: .color(.white.opacity(0.9)), lineWidth: max(1.5, side * 0.01))
            var glint = context.resolve(Image(systemName: "sparkle"))
            glint.shading = .color(.white)
            for index in 0..<8 {
                let angle: CGFloat = CGFloat(index) * .pi / 4 + .pi / 8
                let shine: Double = (sin(time * 3 + Double(index) * 1.7) + 1) / 2
                guard shine > 0.15 else { continue }
                let point = Self.point(on: center, radius: radius, angle: angle)
                let glintSize: CGFloat = side * (0.04 + 0.05 * CGFloat(shine))
                var layer = context
                layer.opacity = shine
                layer.addFilter(.shadow(color: .cyan, radius: side * 0.02))
                layer.draw(glint, in: CGRect(x: point.x - glintSize / 2, y: point.y - glintSize / 2, width: glintSize, height: glintSize))
            }
        }
        .frame(width: side * 1.2, height: side * 1.2)
    }

    /// A circuit-board ring: twelve traces leave it and bend off to pads, and a pulse running
    /// around lights each one in turn.
    private func circuit(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius: CGFloat = side * 0.525
            let green = Color(red: 0.3, green: 1, blue: 0.65)
            let line: CGFloat = max(1, side * 0.008)
            context.stroke(Self.circle(center, radius), with: .color(green.opacity(0.6)), lineWidth: line)
            context.stroke(Self.circle(center, radius - side * 0.02), with: .color(green.opacity(0.25)), lineWidth: line * 0.6)
            // Nine traces a second: once around in a little over a second.
            let pulse: Double = time * 9
            for index in 0..<12 {
                let angle: CGFloat = CGFloat(index) / 12 * 2 * .pi - .pi / 2
                let bend: CGFloat = index.isMultiple(of: 2) ? 0.14 : -0.14
                var trace = Path()
                trace.move(to: Self.point(on: center, radius: radius, angle: angle))
                trace.addLine(to: Self.point(on: center, radius: radius + side * 0.045, angle: angle))
                let end = Self.point(on: center, radius: radius + side * 0.075, angle: angle + bend)
                trace.addLine(to: end)
                // Lit as the pulse passes, fading over the next third of a turn.
                let since: Double = (pulse - Double(index)).truncatingRemainder(dividingBy: 12)
                let lit: Double = max(0, 1 - (since < 0 ? since + 12 : since) / 4)
                var layer = context
                if lit > 0.05 { layer.addFilter(.shadow(color: green, radius: side * 0.025 * CGFloat(lit))) }
                layer.stroke(trace, with: .color(green.opacity(0.45 + 0.55 * lit)),
                             style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
                let pad: CGFloat = side * (0.022 + 0.01 * CGFloat(lit))
                layer.fill(Path(ellipseIn: CGRect(x: end.x - pad / 2, y: end.y - pad / 2, width: pad, height: pad)),
                           with: .color(lit > 0.5 ? .white : green.opacity(0.8)))
            }
        }
        .frame(width: side * 1.3, height: side * 1.3)
    }

    /// The ticker tape's text, each character with its color: a token's symbol in white, then a
    /// made-up move, green up and red down.
    private static let tape: [(character: Character, tone: Int)] = {
        var generator = SeededGenerator(seed: 2_140)
        var tape: [(character: Character, tone: Int)] = []
        for token in TokenID.allCases.reversed() {
            let change = Double.random(in: -8...12, using: &generator)
            for character in "\(token.ticker) " { tape.append((character, 0)) }
            let move = "\(change >= 0 ? "▲" : "▼")\(String(format: "%.1f", abs(change)))%  "
            for character in move { tape.append((character, change >= 0 ? 1 : 2)) }
        }
        return tape
    }()

    private static let tapeColors = [Color.white, Color(red: 0.35, green: 1, blue: 0.55), Color(red: 1, green: 0.45, blue: 0.45)]

    /// A dark band around the coin with prices running around it, like a ticker tape.
    private func ticker(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius: CGFloat = side * 0.575
            let band: CGFloat = side * 0.085
            context.stroke(Self.circle(center, radius), with: .color(.black.opacity(0.62)), lineWidth: band)
            for edge in [radius - band / 2, radius + band / 2] {
                context.stroke(Self.circle(center, edge), with: .color(Theme.gold.opacity(0.75)), lineWidth: max(1, side * 0.006))
            }
            // The whole tape fits once around, evenly spaced, so it joins up with no seam.
            let tape = Self.tape
            let step: CGFloat = 2 * .pi / CGFloat(tape.count)
            let fontSize: CGFloat = min(band * 0.62, radius * step / 0.62)
            let font = Font.system(size: fontSize, weight: .bold, design: .monospaced)
            // It runs left along the top, like a ticker.
            let turn: CGFloat = -CGFloat((time * 0.1).truncatingRemainder(dividingBy: 2 * .pi))
            var resolved: [String: GraphicsContext.ResolvedText] = [:]
            for (index, glyph) in tape.enumerated() where glyph.character != " " {
                let key = "\(glyph.character)\(glyph.tone)"
                let text = resolved[key] ?? context.resolve(Text(String(glyph.character)).font(font)
                    .foregroundStyle(Self.tapeColors[glyph.tone]))
                resolved[key] = text
                let angle: CGFloat = turn + CGFloat(index) * step - .pi / 2
                let point = Self.point(on: center, radius: radius, angle: angle)
                var layer = context
                layer.translateBy(x: point.x, y: point.y)
                layer.rotate(by: .radians(angle + .pi / 2))
                layer.draw(text, at: .zero, anchor: .center)
            }
        }
        .frame(width: side * 1.3, height: side * 1.3)
    }

    /// Three loops of crackling energy around the edge, redrawn about fifteen times a second.
    private func plasma(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let violet = Color(red: 0.75, green: 0.45, blue: 1), blue = Color(red: 0.4, green: 0.85, blue: 1)
            var haze = context
            haze.addFilter(.blur(radius: side * 0.03))
            haze.stroke(Self.circle(center, side * 0.53), with: .color(violet.opacity(0.55)), lineWidth: side * 0.04)
            let frame = UInt64(max(0, time * 15))
            for (arc, tone) in [violet, blue, Color.white].enumerated() {
                var generator = SeededGenerator(seed: frame &* 7 &+ UInt64(arc))
                var path = Path()
                let points = 40
                for index in 0..<points {
                    let jitter = CGFloat(Double.random(in: -1...1, using: &generator))
                    let angle: CGFloat = CGFloat(index) / CGFloat(points) * 2 * .pi
                    let point = Self.point(on: center, radius: side * (0.53 + 0.025 * jitter), angle: angle)
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
                var layer = context
                layer.addFilter(.shadow(color: tone, radius: side * 0.02))
                layer.stroke(path, with: .color(tone.opacity(arc == 2 ? 0.95 : 0.8)),
                             style: StrokeStyle(lineWidth: max(1, side * (arc == 2 ? 0.005 : 0.009)), lineJoin: .round))
            }
        }
        .frame(width: side * 1.25, height: side * 1.25)
    }

    /// A little moon on a tilted orbit, passing behind the coin and back in front of it.
    private func moonOrbit(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let tilt: CGFloat = -0.35
            let across: CGFloat = side * 0.62, deep: CGFloat = side * 0.19
            func place(_ angle: CGFloat) -> CGPoint {
                let x = cos(angle) * across, y = sin(angle) * deep
                return CGPoint(x: center.x + x * cos(tilt) - y * sin(tilt), y: center.y + x * sin(tilt) + y * cos(tilt))
            }
            // Behind the coin only what shows past its edge is drawn.
            var behind = context
            behind.clip(to: Self.outside(Self.circle(center, side * 0.5), in: size), style: FillStyle(eoFill: true))
            var near = Path(), far = Path()
            for index in 0...32 {
                let angle: CGFloat = CGFloat(index) / 32 * .pi
                if index == 0 {
                    near.move(to: place(angle))
                    far.move(to: place(angle + .pi))
                } else {
                    near.addLine(to: place(angle))
                    far.addLine(to: place(angle + .pi))
                }
            }
            let dashes = StrokeStyle(lineWidth: max(1, side * 0.006), lineCap: .round, dash: [side * 0.02, side * 0.016])
            behind.stroke(far, with: .color(color.opacity(0.4)), style: dashes)
            context.stroke(near, with: .color(color.opacity(0.55)), style: dashes)
            // The moon, a little bigger on the near side, lit from the upper left.
            let angle = CGFloat((time * 0.9).truncatingRemainder(dividingBy: 2 * .pi))
            let spot = place(angle)
            let moon: CGFloat = side * 0.07 * (1 + 0.18 * sin(angle))
            var layer = sin(angle) < 0 ? behind : context
            var lit = layer
            lit.addFilter(.shadow(color: .white.opacity(0.45), radius: side * 0.025))
            lit.fill(Self.circle(spot, moon),
                     with: .radialGradient(Gradient(colors: [Color(white: 0.96), Color(white: 0.64), Color(white: 0.32)]),
                                           center: CGPoint(x: spot.x - moon * 0.35, y: spot.y - moon * 0.35),
                                           startRadius: 0, endRadius: moon * 2))
            layer.opacity = 0.5
            for crater in [(0.32, -0.18, 0.22), (-0.34, 0.28, 0.16), (0.12, 0.46, 0.12), (-0.2, -0.38, 0.1)] {
                let middle = CGPoint(x: spot.x + moon * crater.0, y: spot.y + moon * crater.1)
                layer.fill(Self.circle(middle, moon * crater.2), with: .color(Color(white: 0.4)))
            }
        }
        .frame(width: side * 1.5, height: side * 1.5)
    }

    /// The sun's corona: flares of every length licking out around the coin, flickering.
    private func corona(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let base: CGFloat = side * 0.49
            var haze = context
            haze.addFilter(.blur(radius: side * 0.04))
            haze.stroke(Self.circle(center, side * 0.53), with: .color(Color(red: 1, green: 0.6, blue: 0.15).opacity(0.85)),
                        lineWidth: side * 0.06)
            var flares = Path()
            let count = 48
            let width: CGFloat = .pi / CGFloat(count) * 0.6
            let turn = CGFloat((time * 0.15).truncatingRemainder(dividingBy: 2 * .pi))
            for index in 0..<count {
                // Each flare flickers at its own pace (the golden angle keeps them out of step), a
                // few reaching far and most staying short, each curling a little.
                let seed = Double(index) * 2.39996
                let flicker = (sin(time * (2.1 + sin(seed) * 0.8) + seed * 3) + sin(time * 3.7 + seed * 5)) / 4 + 0.5
                let reach = 0.5 + 0.5 * abs(sin(seed * 7))
                let length: CGFloat = side * CGFloat(0.03 + 0.15 * flicker * flicker * reach)
                let angle: CGFloat = turn + CGFloat(index) / CGFloat(count) * 2 * .pi
                let curl: CGFloat = index.isMultiple(of: 2) ? 1 : -1
                flares.move(to: Self.point(on: center, radius: base, angle: angle - width))
                flares.addQuadCurve(to: Self.point(on: center, radius: base + length, angle: angle + width * curl),
                                    control: Self.point(on: center, radius: base + length * 0.55, angle: angle - width * curl))
                flares.addQuadCurve(to: Self.point(on: center, radius: base, angle: angle + width),
                                    control: Self.point(on: center, radius: base + length * 0.45, angle: angle + width * 0.2 * curl))
                flares.closeSubpath()
            }
            let heat = Gradient(colors: [Color(red: 1, green: 0.96, blue: 0.75), Color(red: 1, green: 0.65, blue: 0.15),
                                         Color(red: 1, green: 0.25, blue: 0.05).opacity(0)])
            context.fill(flares, with: .radialGradient(heat, center: center, startRadius: base, endRadius: base + side * 0.15))
        }
        .frame(width: side * 1.4, height: side * 1.4)
    }

    /// How far past the coin's edge a rim reaches, as a share of the coin's width: the pickers
    /// shrink the coin for the wide ones, so a tile holds the whole rim.
    static func reach(of rim: CoinRim) -> CGFloat {
        switch rim {
        case .planetRings: 0.9
        case .moonOrbit: 0.68
        default: 0.65
        }
    }

    /// Tilted rings, like a gas giant's: the far side passes behind the coin, and specks of ice
    /// glint as they turn.
    private func planetRings(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            var rings = context
            rings.translateBy(x: size.width / 2, y: size.height / 2)
            rings.rotate(by: .radians(-0.3))
            let squash: CGFloat = 0.26
            let dust = Color(red: 0.93, green: 0.8, blue: 0.58).mix(with: color, by: 0.25)
            func ellipse(_ reach: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: -reach * side, y: -reach * side * squash, width: reach * side * 2, height: reach * side * 2 * squash))
            }
            let span = side * 2
            // In the rings' own frame the far half is the top half, and the coin is a circle in
            // the middle.
            var far = rings
            far.clip(to: Path(CGRect(x: -span, y: -span, width: span * 2, height: span)))
            var aroundCoin = Path(CGRect(x: -span, y: -span, width: span * 2, height: span * 2))
            aroundCoin.addEllipse(in: CGRect(x: -side / 2, y: -side / 2, width: side, height: side))
            far.clip(to: aroundCoin, style: FillStyle(eoFill: true))
            var near = rings
            near.clip(to: Path(CGRect(x: -span, y: 0, width: span * 2, height: span)))
            // The bands, from the inside out: inner edge, outer edge, how solid.
            for band in [(0.58, 0.67, 0.5), (0.7, 0.81, 0.88), (0.83, 0.87, 0.45)] {
                var path = ellipse(band.1)
                path.addPath(ellipse(band.0))
                far.fill(path, with: .color(dust.opacity(band.2 * 0.8)), style: FillStyle(eoFill: true))
                near.fill(path, with: .color(dust.opacity(band.2)), style: FillStyle(eoFill: true))
            }
            let ice = StrokeStyle(lineWidth: max(1, side * 0.008), lineCap: .round, dash: [side * 0.004, side * 0.05],
                                  dashPhase: CGFloat(time.truncatingRemainder(dividingBy: 1_000)) * side * 0.06)
            far.stroke(ellipse(0.755), with: .color(.white.opacity(0.45)), style: ice)
            near.stroke(ellipse(0.755), with: .color(.white.opacity(0.7)), style: ice)
        }
        .frame(width: side * 1.9, height: side * 1.9)
    }

    /// Echoes of the coin's edge from other universes, drifting around it in their own colors.
    private func manyWorlds(side: CGFloat, time: Double) -> some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let hues = [Color(red: 0.2, green: 0.9, blue: 1), Color(red: 1, green: 0.3, blue: 0.85),
                        Color(red: 1, green: 0.85, blue: 0.2), Color(red: 0.4, green: 1, blue: 0.5)]
            context.blendMode = .plusLighter
            for (index, hue) in hues.enumerated() {
                let phase = time * (0.7 + Double(index) * 0.13) + Double(index) * .pi / 2
                let drift: CGFloat = side * 0.035
                let echo = CGPoint(x: center.x + CGFloat(cos(phase)) * drift, y: center.y + CGFloat(sin(phase * 1.3)) * drift)
                let radius: CGFloat = side * (0.52 + 0.012 * CGFloat(sin(phase * 0.7)))
                var layer = context
                layer.addFilter(.shadow(color: hue, radius: side * 0.02))
                layer.stroke(Self.circle(echo, radius), with: .color(hue.opacity(0.85)), lineWidth: max(1.5, side * 0.01))
            }
        }
        .frame(width: side * 1.25, height: side * 1.25)
    }
}

/// One tap's effect, while it plays.
struct TapBurst: Identifiable, Equatable {
    let id: Int
    let effect: CoinTapEffect
    let start: Date
    let seed: UInt64

    /// How long it plays.
    var lifetime: TimeInterval {
        switch effect {
        case .none: 0
        case .ripple: 0.7
        case .sparks: 0.6
        case .coinBurst: 0.95
        case .rockets: 1.1
        case .lightning: 0.45
        case .hashStorm: 1.0
        case .confetti: 1.1
        case .greenCandles: 0.95
        case .laserEyes: 0.6
        case .supernova: 0.85
        case .wormhole: 1.0
        case .bigBang: 1.2
        case .lightSpeed: 0.7
        }
    }
}

/// Every tap effect still playing, drawn around the coin in one Canvas. It only runs while one is.
struct TapEffectsLayer: View {
    let bursts: [TapBurst]
    /// The coin's diameter.
    let coin: CGFloat
    /// How much wider than tall the effects spread: sideways movement is scaled by this.
    static let spread = 1.8

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: bursts.isEmpty)) { timeline in
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                for burst in bursts {
                    let age = timeline.date.timeIntervalSince(burst.start)
                    guard age >= 0, age < burst.lifetime else { continue }
                    var rng = SeededGenerator(seed: burst.seed)
                    draw(burst.effect, progress: age / burst.lifetime, age: age, center: center, rng: &rng, in: &context)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // Every random number is drawn the same way on every frame (the generator restarts from the
    // burst's seed), so a particle keeps its path: none is skipped before its numbers are drawn.
    private func draw(_ effect: CoinTapEffect, progress p: Double, age: Double, center: CGPoint,
                      rng: inout SeededGenerator, in context: inout GraphicsContext) {
        let r = coin / 2
        switch effect {
        case .none:
            break
        case .ripple:
            for (index, delay) in [0.0, 0.18].enumerated() {
                let q = max(0, (p - delay) / (1 - delay))
                guard q > 0 else { continue }
                let radius = r * (1 + 0.55 * q)
                context.stroke(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                               with: .color((index == 0 ? Theme.gold : .white).opacity(1 - q)),
                               lineWidth: max(1, coin * 0.03 * (1 - q)))
            }
        case .sparks:
            let eased = 1 - (1 - p) * (1 - p)
            for _ in 0..<14 {
                let angle = Double.random(in: 0..<(2 * .pi), using: &rng)
                let reach = Double.random(in: 0.25...0.45, using: &rng)
                let from = r * (0.9 + reach * eased)
                let length = coin * 0.07 * (1 - p)
                var spark = Path()
                spark.move(to: CGPoint(x: center.x + cos(angle) * from, y: center.y + sin(angle) * from))
                spark.addLine(to: CGPoint(x: center.x + cos(angle) * (from + length), y: center.y + sin(angle) * (from + length)))
                context.stroke(spark, with: .color((Bool.random(using: &rng) ? Theme.gold : .white).opacity(1 - p)),
                               style: StrokeStyle(lineWidth: max(1.5, coin * 0.012), lineCap: .round))
            }
        case .coinBurst:
            let image = context.resolve(Image("CoinSmall"))
            let gravity = coin * 2.6
            for _ in 0..<8 {
                let vx = Double.random(in: -1...1, using: &rng) * coin * 0.8 * Self.spread
                let vy = -Double.random(in: 0.9...1.4, using: &rng) * coin
                let x = center.x + vx * age
                let y = center.y - r * 0.3 + vy * age + 0.5 * gravity * age * age
                let side = coin * 0.11
                var layer = context
                layer.opacity = p < 0.7 ? 1 : (1 - p) / 0.3
                layer.draw(image, in: CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side))
            }
        case .rockets:
            let rocket = context.resolve(Text("🚀").font(.system(size: coin * 0.13)))
            for index in 0..<3 {
                let x = center.x + ((Double(index) - 1) * r * 0.45 + Double.random(in: -0.1...0.1, using: &rng) * r) * Self.spread
                let lift = coin * 0.95 * (p * p)
                let y = center.y + r * 0.35 - lift - Double(index % 2) * r * 0.1
                var layer = context
                layer.opacity = p < 0.75 ? 1 : (1 - p) / 0.25
                // Exhaust, fading behind.
                for puff in 1...3 {
                    let size = coin * 0.025 * Double(4 - puff) / 3
                    layer.fill(Path(ellipseIn: CGRect(x: x - size / 2, y: y + coin * 0.05 + Double(puff) * coin * 0.03, width: size, height: size)),
                               with: .color(.orange.opacity(0.7 / Double(puff))))
                }
                layer.translateBy(x: x, y: y)
                layer.rotate(by: .degrees(-45)) // The rocket points up.
                layer.draw(rocket, at: .zero)
            }
        case .lightning:
            let flicker = p < 0.15 ? 1 : p < 0.3 ? 0.35 : p < 0.45 ? 1 : (1 - p) / 0.55
            var bolt = Path()
            var point = CGPoint(x: center.x + Double.random(in: -0.3...0.3, using: &rng) * r, y: center.y - r * 1.15)
            bolt.move(to: point)
            for step in 1...6 {
                point = CGPoint(x: center.x + Double.random(in: -0.45...0.45, using: &rng) * r,
                                y: center.y - r * 1.15 + Double(step) * r * 2.3 / 6)
                bolt.addLine(to: point)
            }
            var layer = context
            layer.opacity = flicker
            layer.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: coin, height: coin)),
                       with: .color(.white.opacity(0.18 * (1 - p))))
            layer.addFilter(.shadow(color: .yellow, radius: coin * 0.04))
            layer.stroke(bolt, with: .color(Color(red: 1, green: 0.95, blue: 0.6)),
                         style: StrokeStyle(lineWidth: max(2, coin * 0.018), lineCap: .round, lineJoin: .round))
            layer.stroke(bolt, with: .color(.white), style: StrokeStyle(lineWidth: max(1, coin * 0.006), lineCap: .round, lineJoin: .round))
        case .hashStorm:
            let glyphs = ["#", "0x", "a3", "ff", "#", "7e", "0x", "c4"]
            for (index, glyph) in glyphs.enumerated() {
                let start = Double(index) / Double(glyphs.count) * 2 * .pi + Double.random(in: 0...0.5, using: &rng)
                let angle = start + p * 2.2
                let radius = r * (0.65 + 0.45 * p)
                let x = center.x + cos(angle) * radius * Self.spread
                let y = center.y + sin(angle) * radius * 0.6 - coin * 0.45 * p
                var layer = context
                layer.opacity = 1 - p
                layer.draw(Text(glyph).font(.system(size: coin * 0.075, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Color(red: 0.3, green: 1, blue: 0.5)), at: CGPoint(x: x, y: y))
            }
        case .confetti:
            confetti(progress: p, age: age, center: center, rng: &rng, in: &context)
        case .greenCandles:
            greenCandles(progress: p, center: center, rng: &rng, in: &context)
        case .laserEyes:
            laserEyes(progress: p, age: age, center: center, in: &context)
        case .supernova:
            supernova(progress: p, center: center, rng: &rng, in: &context)
        case .wormhole:
            wormhole(progress: p, center: center, in: &context)
        case .bigBang:
            bigBang(progress: p, age: age, center: center, rng: &rng, in: &context)
        case .lightSpeed:
            lightSpeed(progress: p, center: center, rng: &rng, in: &context)
        }
    }

    /// Confetti thrown out from the coin's edge, slowed by the air, then fluttering down.
    private func confetti(progress p: Double, age: Double, center: CGPoint, rng: inout SeededGenerator,
                          in context: inout GraphicsContext) {
        let r = Double(coin / 2)
        let travel = (1 - exp(-3 * age)) / 3
        for _ in 0..<22 {
            let angle = Double.random(in: 0..<(2 * .pi), using: &rng)
            let speed = Double.random(in: 0.5...1.1, using: &rng) * Double(coin)
            let tone = Theme.confetti[Int.random(in: 0..<Theme.confetti.count, using: &rng)]
            let spin = Double.random(in: -12...12, using: &rng)
            let width = Double(coin) * Double.random(in: 0.022...0.034, using: &rng)
            let out = r * 0.85 + speed * travel
            let x = Double(center.x) + cos(angle) * out * Self.spread * 0.75
            let y = Double(center.y) + sin(angle) * out + Double(coin) * 0.8 * age * age
            var piece = context
            piece.opacity = p < 0.7 ? 1 : (1 - p) / 0.3
            piece.translateBy(x: x, y: y)
            piece.rotate(by: .radians(spin * age))
            piece.scaleBy(x: 1, y: max(0.15, abs(cos(spin * age * 0.6))))
            piece.fill(Path(CGRect(x: -width / 2, y: -width * 0.75, width: width, height: width * 1.5)), with: .color(tone))
        }
    }

    /// A chart's green candles shooting up across the coin, each a little higher than the last.
    private func greenCandles(progress p: Double, center: CGPoint, rng: inout SeededGenerator,
                              in context: inout GraphicsContext) {
        let coin = Double(self.coin), r = coin / 2
        let green = Color(red: 0.2, green: 0.9, blue: 0.45)
        for index in 0..<7 {
            let extra = Double.random(in: 0...0.04, using: &rng)
            let delay = Double(index) * 0.045
            let q = max(0, min(1, (p - delay) / 0.45))
            guard q > 0 else { continue }
            let grow = 1 - (1 - q) * (1 - q)
            let height = coin * (0.16 + 0.045 * Double(index) + extra) * grow
            let x = Double(center.x) + (Double(index) - 3) * coin * 0.16 * Self.spread
            let base = Double(center.y) + r * 0.75 - Double(index) * coin * 0.05 - coin * 0.25 * p
            let body = coin * 0.05
            var layer = context
            layer.opacity = p < 0.7 ? 1 : (1 - p) / 0.3
            var wick = Path()
            wick.move(to: CGPoint(x: x, y: base + coin * 0.03))
            wick.addLine(to: CGPoint(x: x, y: base - height - coin * 0.04))
            layer.stroke(wick, with: .color(green.opacity(0.9)), lineWidth: max(1, coin * 0.008))
            layer.addFilter(.shadow(color: green.opacity(0.8), radius: coin * 0.02))
            layer.fill(Path(roundedRect: CGRect(x: x - body / 2, y: base - height, width: body, height: height), cornerRadius: body * 0.15),
                       with: .color(green))
        }
    }

    /// The coin's laser eyes: two red glares, each throwing a beam out to its side.
    private func laserEyes(progress p: Double, age: Double, center: CGPoint, in context: inout GraphicsContext) {
        let coin = Double(self.coin), r = coin / 2
        let red = Color(red: 1, green: 0.1, blue: 0.1)
        let flicker = p < 0.1 ? p / 0.1 : (p < 0.75 ? 0.85 + 0.15 * sin(age * 90) : (1 - p) / 0.25)
        for direction in [-1.0, 1.0] {
            let eye = CGPoint(x: Double(center.x) + direction * r * 0.3, y: Double(center.y) - r * 0.12)
            let reach = coin * 2 * Self.spread
            let end = CGPoint(x: eye.x + direction * reach, y: eye.y - reach * 0.12)
            let middle = CGPoint(x: (eye.x + end.x) / 2, y: (eye.y + end.y) / 2)
            var beam = Path()
            beam.move(to: eye)
            beam.addLine(to: end)
            var layer = context
            layer.opacity = flicker
            layer.addFilter(.shadow(color: red, radius: coin * 0.03))
            layer.stroke(beam, with: .linearGradient(Gradient(colors: [red, red.opacity(0)]), startPoint: eye, endPoint: end),
                         style: StrokeStyle(lineWidth: coin * 0.045, lineCap: .round))
            layer.stroke(beam, with: .linearGradient(Gradient(colors: [.white, .white.opacity(0)]), startPoint: eye, endPoint: middle),
                         style: StrokeStyle(lineWidth: coin * 0.015, lineCap: .round))
            let glare = coin * 0.06
            layer.fill(Path(ellipseIn: CGRect(x: eye.x - glare, y: eye.y - glare, width: glare * 2, height: glare * 2)),
                       with: .radialGradient(Gradient(colors: [.white, red, red.opacity(0)]), center: eye, startRadius: 0, endRadius: glare))
        }
    }

    /// A star blowing out: a flash over the coin, a shock ring and rays racing outward.
    private func supernova(progress p: Double, center: CGPoint, rng: inout SeededGenerator, in context: inout GraphicsContext) {
        let coin = Double(self.coin), r = coin / 2
        let eased = 1 - (1 - p) * (1 - p)
        let flash = r * (1 + 0.4 * eased)
        context.fill(Path(ellipseIn: CGRect(x: Double(center.x) - flash, y: Double(center.y) - flash, width: flash * 2, height: flash * 2)),
                     with: .radialGradient(Gradient(colors: [.white.opacity(0.75 * (1 - p)), Color(red: 1, green: 0.8, blue: 0.4).opacity(0.4 * (1 - p)), .clear]),
                                           center: center, startRadius: 0, endRadius: flash))
        let ring = r * (1 + 1.2 * eased)
        context.stroke(Path(ellipseIn: CGRect(x: Double(center.x) - ring, y: Double(center.y) - ring, width: ring * 2, height: ring * 2)),
                       with: .color(Color(red: 1, green: 0.55, blue: 0.2).opacity(1 - p)), lineWidth: max(1, coin * 0.05 * (1 - p)))
        let inner = r * (1 + 0.5 * eased), outer = r * (1.15 + 1.1 * eased)
        for index in 0..<16 {
            let angle = Double(index) / 16 * 2 * .pi + Double.random(in: -0.1...0.1, using: &rng)
            var ray = Path()
            ray.move(to: CGPoint(x: Double(center.x) + cos(angle) * inner, y: Double(center.y) + sin(angle) * inner))
            ray.addLine(to: CGPoint(x: Double(center.x) + cos(angle) * outer, y: Double(center.y) + sin(angle) * outer))
            context.stroke(ray, with: .color((index.isMultiple(of: 2) ? Color.white : Theme.gold).opacity(1 - p)),
                           style: StrokeStyle(lineWidth: max(1, coin * 0.015 * (1 - p)), lineCap: .round))
        }
    }

    /// Three arms of light spiralling in from around the coin and vanishing into it.
    private func wormhole(progress p: Double, center: CGPoint, in context: inout GraphicsContext) {
        let coin = Double(self.coin), r = coin / 2
        let colors = [Color(red: 0.6, green: 0.35, blue: 1), Color(red: 0.35, green: 0.85, blue: 1)]
        for arm in 0..<3 {
            for dot in 0..<10 {
                let along = Double(dot) / 10
                let angle = Double(arm) * 2 * .pi / 3 + along * 1.6 + p * 5
                let reach = r * (1.9 - 1.6 * p) * (1 - along * 0.45)
                guard reach > r * 0.1 else { continue }
                let size = coin * 0.03 * (1 - along * 0.5)
                let point = CGPoint(x: Double(center.x) + cos(angle) * reach * 1.2, y: Double(center.y) + sin(angle) * reach)
                var layer = context
                layer.opacity = min(1, (1 - p) * 2.5) * (1 - along * 0.6)
                layer.fill(Path(ellipseIn: CGRect(x: point.x - size / 2, y: point.y - size / 2, width: size, height: size)),
                           with: .color(colors[dot % 2]))
            }
        }
    }

    /// A white flash, then a whole universe of colored sparks flying out.
    private func bigBang(progress p: Double, age: Double, center: CGPoint, rng: inout SeededGenerator,
                         in context: inout GraphicsContext) {
        let coin = Double(self.coin), r = coin / 2
        if p < 0.2 {
            let flash = coin * (0.1 + 0.5 * p / 0.2)
            context.fill(Path(ellipseIn: CGRect(x: Double(center.x) - flash, y: Double(center.y) - flash, width: flash * 2, height: flash * 2)),
                         with: .radialGradient(Gradient(colors: [.white, .white.opacity(0)]), center: center, startRadius: 0, endRadius: flash))
        }
        let colors: [Color] = [.white, Theme.gold, .orange, Color(red: 1, green: 0.4, blue: 0.7), Color(red: 0.6, green: 0.4, blue: 1), .cyan]
        let travel = (1 - exp(-2.5 * age)) / 2.5
        for _ in 0..<36 {
            let angle = Double.random(in: 0..<(2 * .pi), using: &rng)
            let speed = coin * Double.random(in: 0.7...2.0, using: &rng)
            let tone = colors[Int.random(in: 0..<colors.count, using: &rng)]
            let size = coin * Double.random(in: 0.018...0.04, using: &rng)
            let point = CGPoint(x: Double(center.x) + cos(angle) * speed * travel * Self.spread * 0.7,
                                y: Double(center.y) + sin(angle) * speed * travel)
            var layer = context
            layer.opacity = 1 - p
            layer.fill(Path(ellipseIn: CGRect(x: point.x - size / 2, y: point.y - size / 2, width: size, height: size)), with: .color(tone))
        }
        let ring = r * (1 + 2 * p)
        context.stroke(Path(ellipseIn: CGRect(x: Double(center.x) - ring * 1.3, y: Double(center.y) - ring, width: ring * 2.6, height: ring * 2)),
                       with: .color(.white.opacity(0.35 * (1 - p))), lineWidth: max(1, coin * 0.01))
    }

    /// Stars streaking out from the coin, stretching as they go, as if it jumped to light speed.
    private func lightSpeed(progress p: Double, center: CGPoint, rng: inout SeededGenerator, in context: inout GraphicsContext) {
        let coin = Double(self.coin), r = coin / 2
        let tail = max(0, p - 0.12)
        for _ in 0..<28 {
            let angle = Double.random(in: 0..<(2 * .pi), using: &rng)
            let start = r * Double.random(in: 0.8...1.2, using: &rng)
            let pace = coin * Double.random(in: 1.6...2.6, using: &rng)
            let near = start + pace * tail * tail, far = start + pace * p * p
            let from = CGPoint(x: Double(center.x) + cos(angle) * near * Self.spread * 0.8, y: Double(center.y) + sin(angle) * near)
            let to = CGPoint(x: Double(center.x) + cos(angle) * far * Self.spread * 0.8, y: Double(center.y) + sin(angle) * far)
            var streak = Path()
            streak.move(to: from)
            streak.addLine(to: to)
            context.stroke(streak, with: .linearGradient(Gradient(colors: [Color(red: 0.6, green: 0.8, blue: 1).opacity(0), .white.opacity(1 - p)]),
                                                        startPoint: from, endPoint: to),
                           style: StrokeStyle(lineWidth: max(1, coin * 0.012), lineCap: .round))
        }
    }
}

extension CoinTapEffect {
    /// A symbol for the effect, on its picker tile.
    var symbol: String {
        switch self {
        case .none: "number"
        case .ripple: "circle.dashed"
        case .sparks: "sparkles"
        case .coinBurst: "bitcoinsign.circle.fill"
        case .rockets: "airplane.departure"
        case .lightning: "bolt.fill"
        case .hashStorm: "number.square.fill"
        case .confetti: "party.popper.fill"
        case .greenCandles: "chart.bar.fill"
        case .laserEyes: "eyes"
        case .supernova: "sun.max.fill"
        case .wormhole: "hurricane"
        case .bigBang: "burst.fill"
        case .lightSpeed: "speedometer"
        }
    }
}

// MARK: - Settings

/// The coin rims, for picking one in Settings: a big preview of the one picked, then all of them.
struct CoinRimPicker: View {
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.coinRimKey) private var selected = CoinRim.plain
    @AppStorage(Preferences.coinFinishKey) private var finish = CoinFinish.gold

    var body: some View {
        let shownFinish = store.game.shown(finish)
        LookGrid(selected: $selected, intro: "Rims for the coin.", tint: shownFinish.glow) { rim, size in
            // The wide rims get a smaller coin, so the whole rim fits.
            let coin = size * min(1, 0.65 / CoinRimView.reach(of: rim))
            CoinArt(finish: shownFinish)
                .overlay { CoinRimView(rim: rim, color: shownFinish.glow) }
                .frame(width: coin, height: coin)
                .frame(width: size, height: size)
        }
    }
}

/// The tap effects: a coin to try the one picked, then all of them.
struct CoinTapEffectPicker: View {
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.coinTapEffectKey) private var selected = CoinTapEffect.none
    @AppStorage(Preferences.coinFinishKey) private var finish = CoinFinish.gold
    @AppStorage(Preferences.coinRimKey) private var rim = CoinRim.plain
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var bursts: [TapBurst] = []
    @State private var taps = 0

    var body: some View {
        let game = store.game
        let shownFinish = game.shown(finish)
        let shownRim = game.shown(rim)
        LookGrid(selected: $selected, intro: "Tap the big coin to try one.",
                 tint: shownFinish.glow, tryIt: { play(game.shown(selected)) }) { effect, size in
            // The coin keeps its own size; the effects are drawn over it, spilling past its edge
            // without taking any room (in a stack beside the coin, their wider frame would also
            // stretch the coin).
            CoinArt(finish: shownFinish)
                .overlay { CoinRimView(rim: shownRim, color: shownFinish.glow) }
                .frame(width: size, height: size)
                .overlay {
                    if size > 100 {
                        // Only the big preview plays effects: the small ones show the coin.
                        TapEffectsLayer(bursts: bursts, coin: size)
                            .frame(width: size * 2, height: size * 2)
                    } else if effect != .none {
                        Image(systemName: effect.symbol)
                            .font(.system(size: size * 0.3, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(size * 0.08)
                            .background(Theme.accent, in: .circle)
                            .offset(x: size * 0.36, y: size * 0.36)
                    }
                }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: taps) { _, _ in haptics }
        .onChange(of: selected) { _, effect in play(effect) }
    }

    private func play(_ effect: CoinTapEffect) {
        guard effect != .none else { return }
        taps += 1
        let burst = TapBurst(id: taps, effect: effect, start: .now, seed: .random(in: 0...UInt64.max))
        bursts.append(burst)
        Task {
            try? await Task.sleep(for: .seconds(burst.lifetime + 0.1))
            bursts.removeAll { $0.id == burst.id }
        }
    }
}
