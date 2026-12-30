import SwiftUI
import UIKit
import CryptoClickerKit

/// The home screen, in order of importance: the balance with coins per second and per tap, the coin
/// to tap, a tip for new players, what the player owns (miners and power-ups, and crypto beside
/// the goals button), and steps once they are unlocked. No title and no buttons along the top, so the coin gets the room;
/// Statistics and How to Play are in the Settings tab.
struct MineView: View {
    let openShop: () -> Void
    let openPowerUps: () -> Void
    /// Opens the Shop's tokens.
    let openTokens: () -> Void
    let openDaily: () -> Void
    /// Shows where the coins come from.
    let openIncome: () -> Void
    /// Opens How to Play in the Settings tab.
    let openHowToPlay: () -> Void
    /// Opens where the next goal is worked toward.
    let openGoal: (Goal.Kind) -> Void
    /// Opens Trophies › Goals.
    let openGoalsPage: () -> Void
    @Environment(GameStore.self) private var store
    @State private var showingStepsIntro = false
    @State private var showingGoals = false
    @State private var effects = Effects()
    /// Every digit or the short form, for the balance and tap values. Tapping the balance switches.
    @AppStorage(Preferences.exactNumbersKey) private var exactNumbers = false
    @AppStorage(Preferences.coinFinishKey) private var finish = CoinFinish.gold
    @AppStorage(Preferences.coinRimKey) private var rim = CoinRim.plain
    @AppStorage(Preferences.coinTapEffectKey) private var tapEffect = CoinTapEffect.none
    @AppStorage(Preferences.tapNumbersKey) private var tapNumbers = TapNumberStyle.classic
    @AppStorage(Preferences.tapRainKey) private var tapRain = TapRain.coins
    @AppStorage(Preferences.mineBackdropKey) private var backdrop = MineBackdrop.bitcoin
    @AppStorage(Preferences.stepsInviteDismissedKey) private var stepsInviteDismissed = false
    /// Where the coin is on screen, for the backgrounds centered on it.
    @State private var coinFrame: CGRect?

    var body: some View {
        // Looks locked again (after a reset) fall back to the ones every game starts with. While a
        // night scene is behind it, the whole screen is dark (see `SceneTheme`).
        let shownBackdrop = store.game.shownBackdrop(backdrop, on: .mine)
        NavigationStack {
            // In the opening the coin is large and holds still: it gets a fixed share of the screen,
            // and tips and the first miners come and go in the room under it. Once power-ups,
            // tokens or steps arrive, the coin takes the room the cards leave, from 200 points up
            // to 320. When even 200 doesn't fit (a small iPhone with very large text), the page
            // scrolls instead. The balance sits 1% of the screen's height below the top.
            GeometryReader { proxy in
                let topPadding = (proxy.size.height * 0.01).rounded()
                ViewThatFits(in: .vertical) {
                    content(topPadding: topPadding, height: proxy.size.height)
                    ScrollView {
                        content(topPadding: topPadding, height: proxy.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                ZStack {
                    MineBackground(backdrop: shownBackdrop, coin: coinFrame)
                    // The rain falls behind the content, so it never covers the balance or buttons.
                    EffectsLayer(effects: effects)
                        .ignoresSafeArea()
                }
            }
            .navigationTitle("Crypto Clicker") // Kept for VoiceOver and the app switcher, but not shown.
            .toolbarVisibility(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingStepsIntro) { StepsIntroView() }
            .sheet(isPresented: $showingGoals) { GoalsSheet(open: openGoal, openGoalsPage: openGoalsPage) }
        }
    }

    /// The share of the screen's height the coin's area keeps in the opening.
    private static let openingCoinShare: CGFloat = 0.48

    private func content(topPadding: CGFloat, height: CGFloat) -> some View {
        let game = store.game
        let now = Date.now
        // The opening lasts until power-ups, tokens or steps show up under the coin; tips and the
        // first miners don't move it.
        let isOpening = !InventoryStrip.hasPowerUpsOrTokens(game)
            && !StepsCard.isShown(game, canTrackSteps: store.canTrackSteps, inviteDismissed: stepsInviteDismissed)
        return VStack(spacing: 10) {
            // The rates under the balance, and the coin, get less room around them than the other
            // items have (10% less, then 10% less again).
            VStack(spacing: 8) {
                LiveBalanceHeader(boost: game.activeBoost(at: now), showsExact: exactNumbers,
                                  income: game.idleIncome(at: now), tapValue: game.tapValue(at: now),
                                  activeBonus: game.activeBonus(at: now),
                                  activeProgress: game.nextActiveBonus(at: now)?.progress ?? 1, openIncome: openIncome) {
                    withAnimation(.snappy) { exactNumbers.toggle() }
                }
                GeometryReader { proxy in
                    let cap = isOpening ? CoinButton.freshMaximumSize : CoinButton.maximumSize
                    let rain = game.shown(tapRain)
                    CoinButton(tapValue: game.tapValue(at: now), exactNumbers: exactNumbers,
                               finish: game.shown(finish), rim: game.shown(rim), tapEffect: game.shown(tapEffect),
                               numberStyle: game.shown(tapNumbers), maxSize: CoinButton.size(in: proxy.size, cap: cap)) { isHeld in
                        effects.rainCoins(rain: rain)
                        return store.tap(isHeld: isHeld)
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                }
                .onGeometryChange(for: CGRect.self) { proxy in
                    // The coin: as big as the area lets it be, in the middle.
                    let area = proxy.frame(in: .global)
                    let side = CoinButton.size(in: area.size, cap: isOpening ? CoinButton.freshMaximumSize : CoinButton.maximumSize)
                    return CGRect(x: area.midX - side / 2, y: area.midY - side / 2, width: side, height: side)
                } action: { coinFrame = $0 }
                .frame(height: isOpening ? max(CoinButton.minimumSize, (height * Self.openingCoinShare).rounded()) : nil)
                .frame(minHeight: CoinButton.minimumSize, idealHeight: CoinButton.minimumSize,
                       maxHeight: isOpening ? nil : .infinity)
                .animation(.smooth, value: isOpening)
                .overlay(alignment: .bottom) {
                    // Shown from the combo's first +0.1, so a few casual taps don't flicker it.
                    if store.comboMultiplier > 1 {
                        ComboPill(multiplier: store.comboMultiplier, taps: store.comboStreak,
                                  isMax: store.comboMultiplier >= game.comboMaxMultiplier,
                                  isRecord: store.comboRecordBefore >= ComboPill.recordWorthShowing
                                    && store.comboStreak > store.comboRecordBefore)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.snappy, value: store.comboMultiplier > 1)
            }
            if isOpening {
                // Cards gather at the bottom, so the coin above stays where it is as they change.
                Spacer(minLength: 0)
            }
            GuideTipCard(openShop: openShop, openPowerUps: openPowerUps, openTokens: openTokens, openDaily: openDaily,
                         openHowToPlay: openHowToPlay, openGoal: openGoal, openGoalsPage: openGoalsPage)
            InventoryStrip(game: game, market: store.market, openShop: openShop, openTokens: openTokens,
                           openGoal: openGoal, openGoals: { showingGoals = true })
            StepsCard(learnMore: { showingStepsIntro = true })
            // Without today's steps to sit beside, the prestige points get a row of their own.
            if game.stats.prestiges > 0 && !StepsCard.showsCounter(game, canTrackSteps: store.canTrackSteps) {
                PrestigeBadge(isWide: true)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, topPadding)
        .padding(.bottom, 12)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .overlayPreferenceValue(StepsCardAnchor.self) { StepInfoLayer(anchor: $0) }
        .overlayPreferenceValue(PrestigeBadgeAnchor.self) { PrestigeInfoLayer(anchor: $0) }
        .animation(.smooth, value: game.areStepsUnlocked)
        .animation(.smooth, value: game.steps.isConnected)
        .animation(.smooth, value: game.stats.prestiges > 0)
    }
}

/// The balance header with the live balance: it reads the store's coins itself, so the balance
/// redraws on every tick without taking the rest of the Mine screen with it.
private struct LiveBalanceHeader: View {
    let boost: Boost?
    let showsExact: Bool
    let income: Double
    let tapValue: Double
    let activeBonus: Double
    let activeProgress: Double
    let openIncome: () -> Void
    let toggleExact: () -> Void
    @Environment(GameStore.self) private var store

    var body: some View {
        BalanceHeader(coins: store.coins, boost: boost, showsExact: showsExact, income: income, tapValue: tapValue,
                      activeBonus: activeBonus, activeProgress: activeProgress, openIncome: openIncome, toggleExact: toggleExact)
    }
}

/// The balance, large: the short form from 10,000 up, or every digit when `showsExact` is on
/// (tap it to switch). Coins per second and per tap sit just under it, and during a Bull Run its
/// countdown below them.
struct BalanceHeader: View {
    let coins: Double
    let boost: Boost?
    let showsExact: Bool
    /// Coins per second, with any Bull Run and the active bonus.
    let income: Double
    let tapValue: Double
    /// What staying in the app adds, and how far along its next step is.
    let activeBonus: Double
    let activeProgress: Double
    let openIncome: () -> Void
    let toggleExact: () -> Void

    var body: some View {
        let short = CoinFormat.short(coins)
        let exact = showsExact ? CoinFormat.exact(coins) : short
        VStack(spacing: 3.6) {
            Group {
                // Below 10,000 both forms are the same, so there is nothing to switch.
                if exact != short {
                    ExactBalance(text: exact, coins: coins)
                        .transition(.opacity)
                } else {
                    Self.number(short, size: 60, coins: coins)
                        .minimumScaleFactor(0.4)
                        .transition(.opacity)
                }
            }
            // A fixed height, so switching forms (or sizes) never moves the coin below.
            .frame(height: 76)
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
            .onTapGesture(perform: toggleExact)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(exact) coins")
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(showsExact ? "Shows the short form" : "Shows every digit")
            .accessibilityAction(.default, toggleExact)
            RatesLine(income: income, tapValue: tapValue, showsExact: showsExact, activeBonus: activeBonus,
                      activeProgress: activeProgress, open: openIncome)
            if let boost {
                BullRunBadge(boost: boost)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring, value: boost)
    }

    /// The balance in the large rounded style.
    static func number(_ text: String, size: CGFloat, coins: Double) -> some View {
        Text(text)
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .monospacedDigit()
            .contentTransition(.numericText(value: coins))
            .lineLimit(1)
            .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
            .animation(.snappy(duration: 0.25), value: coins)
    }
}

/// Coins per second and per tap, in the form the balance uses, with the active bonus beside them;
/// the outline fills as its next step nears. Tapping them shows where the coins come from.
private struct RatesLine: View {
    let income: Double
    let tapValue: Double
    let showsExact: Bool
    let activeBonus: Double
    let activeProgress: Double
    let open: () -> Void

    var body: some View {
        let rate = showsExact ? CoinFormat.exactRate(income) : CoinFormat.rate(income)
        let tap = showsExact ? CoinFormat.exact(tapValue) : CoinFormat.short(tapValue)
        let bonus = activeBonus > 0 ? "+\(CoinFormat.percent(activeBonus))" : nil
        Button(action: open) {
            HStack(spacing: 14) {
                HStack(spacing: 5) {
                    Label("\(rate)/s", systemImage: "bolt.fill")
                    if let bonus {
                        Text(bonus)
                            .foregroundStyle(Theme.gain)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                Label("\(tap) per tap", systemImage: "hand.tap.fill")
                    .foregroundStyle(.subtext)
                Image(systemName: "chart.pie.fill")
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold).monospacedDigit())
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .glassEffect(.regular.interactive(), in: .capsule)
            .overlay {
                Capsule()
                    .trim(from: 0, to: activeProgress)
                    .stroke(Theme.gain, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
            .contentShape(.capsule)
            .animation(.snappy, value: activeBonus)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rate) coins per second, \(tap) per tap")
        .accessibilityValue(bonus.map { String(localized: "\($0) for staying") } ?? "")
        .accessibilityHint("Shows where your coins come from")
        .accessibilityAddTraits(.isButton)
    }
}

/// Every digit of the balance, as large as fits. When even the smallest size is too wide, the
/// number scrolls sideways.
private struct ExactBalance: View {
    let text: String
    let coins: Double

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach([60.0, 48, 38, 30], id: \.self) { size in
                BalanceHeader.number(text, size: size, coins: coins)
                    .fixedSize()
            }
            ScrollView(.horizontal) {
                BalanceHeader.number(text, size: 30, coins: coins)
                    .fixedSize()
                    .padding(.horizontal, 4)
                    .padding(.vertical, 8) // Room for the shadow and the scroll indicator.
            }
            .scrollIndicators(.visible)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        }
    }
}

/// The big tappable coin, in the finish and rim the player picked. Each tap sets off the tap
/// effect picked and pops a floating "+value" above it in the tap numbers' style: what that tap
/// earned, combo included, in the same form as the balance (every digit, or the short form).
/// Every finger counts, however many are on it at once (see `CoinTouchArea`).
struct CoinButton: View {
    /// The smallest the home screen lets the coin get...
    static let minimumSize: CGFloat = 200
    /// ...the largest once there are cards under it...
    static let maximumSize: CGFloat = 333
    /// ...and the largest on a new game, with nothing under it yet (width allowing).
    static let freshMaximumSize: CGFloat = 420
    /// Share of the room above and below the coin that the coin grows into, so it isn't lost in
    /// space: 15% less padding around it, then 10% less three times more (about 38% of the room).
    static let spareRoomTaken: CGFloat = 1 - 0.85 * 0.9 * 0.9 * 0.9

    /// The coin's size in an area: as big as `cap` allows, then grown into a share of the room
    /// left above and below it (`spareRoomTaken`), never wider than the area.
    static func size(in area: CGSize, cap: CGFloat) -> CGFloat {
        let fitted = min(cap, area.width, area.height)
        let spare = max(0, area.height - fitted)
        return max(0, min(area.width, fitted + spare * spareRoomTaken))
    }

    /// Coins one tap earns without a combo: always a whole number.
    let tapValue: Double
    let exactNumbers: Bool
    var finish = CoinFinish.gold
    var rim = CoinRim.plain
    var tapEffect = CoinTapEffect.none
    var numberStyle = TapNumberStyle.classic
    var maxSize = CoinButton.maximumSize
    /// Taps the coin, or counts a tap of a finger held on it (`isHeld`), and returns what that tap
    /// earned and whether it was a golden one.
    let onTap: (_ isHeld: Bool) -> (coins: Double, isGolden: Bool)
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @AppStorage(Preferences.tapHapticStrengthKey) private var hapticStrength = TapHapticStrength.strong
    @AppStorage(Preferences.soundsKey) private var sounds = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var taps = 0
    /// Those of the taps that are felt: not a held finger's, which would buzz without end.
    @State private var feltTaps = 0
    /// A finger is on the coin.
    @State private var isPressed = false
    /// Fingers that landed while another was still down, each with a bounce of its own.
    @State private var bounces = 0
    @State private var floaters: [Floater] = []
    /// Tap effects still playing.
    @State private var bursts: [TapBurst] = []

    struct Floater: Identifiable {
        let id: Int
        /// What the tap earned, without its sign.
        let text: String
        let style: TapNumberStyle
        let xOffset: CGFloat
        /// 0 to 1, for the styles that vary from tap to tap.
        let seed: Double
    }

    var body: some View {
        CoinArt(finish: finish)
            .overlay { CoinRimView(rim: rim, color: finish.glow) }
            .frame(maxWidth: maxSize, maxHeight: maxSize)
            .shadow(color: finish.glow.opacity(0.45), radius: 28)
            .shadow(color: .black.opacity(0.3), radius: 14, y: 10)
            // Squeezed while a finger is on it, and a quick bounce for each finger that lands while
            // another is still down, so taps with two fingers bounce too.
            .keyframeAnimator(initialValue: 1.0, trigger: bounces) { coin, scale in
                coin.scaleEffect(scale)
            } keyframes: { _ in
                CubicKeyframe(0.95, duration: 0.05)
                SpringKeyframe(1, duration: 0.3, spring: .init(response: 0.25, dampingRatio: 0.5))
            }
            .animation(.spring(response: 0.25, dampingFraction: 0.5)) { coin in
                coin.scaleEffect(isPressed ? 0.93 : 1)
            }
            .overlay {
                CoinTouchArea { othersDown in
                    isPressed = true
                    if othersDown { bounces += 1 }
                } onRelease: {
                    isPressed = false
                } onTap: {
                    tap()
                } onHold: {
                    bounces += 1
                    tap(isHeld: true)
                }
            }
            .overlay {
                GeometryReader { proxy in
                    let coin = min(proxy.size.width, proxy.size.height)
                    // Wider than tall: the effects spread sideways (see `TapEffectsLayer.spread`).
                    TapEffectsLayer(bursts: bursts, coin: coin)
                        .frame(width: coin * 3.96, height: coin * 2.2)
                        .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                }
                .allowsHitTesting(false)
            }
            .overlay {
                ZStack {
                    ForEach(floaters) { floater in
                        FloatingNumber(text: floater.text, style: floater.style, seed: floater.seed)
                            .offset(x: floater.xOffset, y: -70)
                    }
                }
                .allowsHitTesting(false)
            }
            .sensoryFeedback(hapticStrength.feedback, trigger: feltTaps) { _, _ in haptics }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Mine coin")
            .accessibilityHint("Earns \(tapText) coins per tap")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { tap() }
    }

    private func tap(isHeld: Bool = false) {
        taps += 1
        if !isHeld { feltTaps += 1 }
        let earned = onTap(isHeld)
        if sounds { TapSound.play() }
        if !reduceMotion {
            spawnFloater(earned.coins, isGolden: earned.isGolden)
            spawnBurst()
        }
    }

    private var tapText: String { text(tapValue) }

    private func text(_ value: Double) -> String {
        exactNumbers ? CoinFormat.exact(value) : CoinFormat.short(value)
    }

    /// Sets off the tap effect picked in Settings; a few play at once at most.
    private func spawnBurst() {
        guard tapEffect != .none else { return }
        let burst = TapBurst(id: taps, effect: tapEffect, start: .now, seed: .random(in: 0...UInt64.max))
        bursts.append(burst)
        if bursts.count > 8 { bursts.removeFirst(bursts.count - 8) }
        Task {
            try? await Task.sleep(for: .seconds(burst.lifetime + 0.1))
            bursts.removeAll { $0.id == burst.id }
        }
    }

    private func spawnFloater(_ earned: Double, isGolden: Bool) {
        // Spread across 210 points (half as wide again as the 140 they had), so quick taps don't stack.
        let floater = Floater(id: taps, text: text(earned) + (isGolden ? " ✨" : ""), style: numberStyle, xOffset: .random(in: -126...126),
                              seed: .random(in: 0...1))
        floaters.append(floater)
        if floaters.count > 12 { floaters.removeFirst(floaters.count - 12) }
        Task {
            try? await Task.sleep(for: .seconds(0.9))
            floaters.removeAll { $0.id == floater.id }
        }
    }
}

/// The coin's touch surface, round like the coin. Every finger that lands on it and lifts is a tap,
/// however many are down at once: a SwiftUI button follows one finger, and one landing before the
/// last had lifted cancelled the press, so quick taps with two fingers squeezed the coin but
/// earned nothing. A finger dragged well off the coin before lifting doesn't tap, as with a button.
/// One held still taps by itself, slowly, until it lifts, for whoever can't or won't tap fast.
private struct CoinTouchArea: UIViewRepresentable {
    /// A finger landed: whether another was already down.
    let onLand: (_ othersDown: Bool) -> Void
    /// No finger is on the coin any more.
    let onRelease: () -> Void
    let onTap: () -> Void
    /// Another tap of a finger that's staying down.
    let onHold: () -> Void

    func makeUIView(context: Context) -> TouchView {
        let view = TouchView()
        view.isMultipleTouchEnabled = true
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ view: TouchView, context: Context) {
        view.onLand = onLand
        view.onRelease = onRelease
        view.onTap = onTap
        view.onHold = onHold
    }

    final class TouchView: UIView {
        var onLand: (Bool) -> Void = { _ in }
        var onRelease: () -> Void = {}
        var onTap: () -> Void = {}
        var onHold: () -> Void = {}
        /// The fingers on the coin.
        private var down: Set<ObjectIdentifier> = []
        /// Counts taps for a finger that stays down. Every finger that lands starts it again, so
        /// quick taps with several fingers never set it off.
        private var holding: Task<Void, Never>?
        /// The fingers down now have been held, so lifting them isn't another tap.
        private var hasHeld = false
        /// How far off the coin a finger can lift and still tap.
        private static let slop: CGFloat = 60

        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            distance(from: point) <= radius
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches {
                onLand(!down.isEmpty)
                down.insert(ObjectIdentifier(touch))
            }
            startHolding()
        }

        private func startHolding() {
            hasHeld = false
            holding?.cancel()
            holding = Task { [weak self] in
                try? await Task.sleep(for: .seconds(Tuning.holdDelay))
                while !Task.isCancelled {
                    guard let self, !self.down.isEmpty else { return }
                    self.hasHeld = true
                    self.onHold()
                    try? await Task.sleep(for: .seconds(1 / Tuning.heldTapsPerSecond))
                }
            }
        }

        private func stopHoldingIfLifted() {
            guard down.isEmpty else { return }
            holding?.cancel()
            holding = nil
            onRelease()
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches where down.remove(ObjectIdentifier(touch)) != nil {
                if !hasHeld, distance(from: touch.location(in: self)) <= radius + Self.slop { onTap() }
            }
            stopHoldingIfLifted()
        }

        /// A scroll took the touch, or the app left the screen: no tap.
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches { down.remove(ObjectIdentifier(touch)) }
            stopHoldingIfLifted()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window == nil, !down.isEmpty {
                down.removeAll()
                stopHoldingIfLifted()
            }
        }

        private var radius: CGFloat { min(bounds.width, bounds.height) / 2 }

        private func distance(from point: CGPoint) -> CGFloat {
            hypot(point.x - bounds.midX, point.y - bounds.midY)
        }
    }
}

/// The combo under the coin while quick taps keep it going.
struct ComboPill: View {
    /// A record from this many quick taps is worth celebrating when it's beaten.
    static let recordWorthShowing = 25

    let multiplier: Double
    /// Quick taps in a row so far.
    let taps: Int
    let isMax: Bool
    /// Longer than the longest combo before this one.
    var isRecord = false

    var body: some View {
        // The multiplier, with the run of quick taps on a line under it.
        VStack(spacing: 1) {
            Label("Combo ×\(String(format: "%.1f", multiplier))", systemImage: "flame.fill")
                .font(.headline.monospacedDigit())
                .contentTransition(.numericText(value: multiplier))
            Text(isRecord ? "\(CoinFormat.grouped(taps)) taps · new best!" : "\(CoinFormat.grouped(taps)) taps!")
                .font(.footnote.weight(.semibold).monospacedDigit())
                .opacity(isRecord ? 1 : 0.85)
                .contentTransition(.numericText(value: Double(taps)))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 30) // About a fifth wider than its text needs.
        .padding(.vertical, 6)
        .background((isMax ? Color.red : Theme.accent).gradient, in: .capsule)
        .shadow(color: .black.opacity(0.3), radius: 6, y: 3)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Combo of \(taps) quick taps\(isRecord ? ", a new best" : ""), taps earn \(CoinFormat.multiplier(multiplier))")
    }
}

/// The Bull Run under the rates: a burning badge with the multiplier and the time left, beating
/// like a heart while it lasts.
private struct BullRunBadge: View {
    let boost: Boost
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var beat = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = CoinFormat.duration(max(0, boost.endsAt.timeIntervalSince(context.date)))
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .symbolEffect(.bounce, options: .repeating, isActive: !reduceMotion)
                Text("BULL RUN \(CoinFormat.multiplier(boost.multiplier))")
                    .fontWeight(.black)
                Text(remaining)
                    .monospacedDigit()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 1)
                    .background(.black.opacity(0.22), in: .capsule)
            }
            .font(.headline)
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(LinearGradient(colors: [FireEdges.red, FireEdges.orange], startPoint: .leading, endPoint: .trailing),
                        in: .capsule)
            .shadow(color: FireEdges.red.opacity(0.6), radius: beat ? 14 : 6)
            .scaleEffect(beat ? 1.05 : 1)
            // The beat animates the badge alone, not the screen around it.
            .animation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true), value: beat)
        }
        .onAppear {
            guard !reduceMotion else { return }
            beat = true
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Bull Run, production \(CoinFormat.multiplier(boost.multiplier))")
    }
}
