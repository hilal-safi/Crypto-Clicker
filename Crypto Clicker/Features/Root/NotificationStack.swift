import SwiftUI
import CryptoClickerKit

/// Airdrops, the purchase popup and toasts, floating over every tab.
struct NotificationStack: View {
    @Environment(GameStore.self) private var store
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(spacing: 8) {
            if let airdrop = store.airdrop, !store.isInGame {
                AirdropButton(airdrop: airdrop) { store.claimAirdrop() }
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            if let note = store.purchaseNote, !store.isInGame {
                PurchaseNoteView(note: note)
                    .id(note.id)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    // A tap or a flick up puts it away early.
                    .onTapGesture { store.dismissPurchaseNote() }
                    .gesture(DragGesture(minimumDistance: 12).onEnded { drag in
                        if drag.translation.height < -12 { store.dismissPurchaseNote() }
                    })
                    .task(id: note.updatedAt) {
                        // Nine seconds after the latest purchase; another one restarts the wait.
                        do {
                            try await Task.sleep(for: .seconds(PurchaseNote.lifetime))
                            store.dismissPurchaseNote(ifUnchangedSince: note.updatedAt)
                        } catch {}
                    }
            }
            if let toast = store.toasts.first, !store.isInGame {
                ToastView(toast: toast)
                    .id(toast.id)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onTapGesture { store.dismiss(toast) }
                    .task(id: toast.id) {
                        do {
                            try await Task.sleep(for: .seconds(toast.lifetime))
                            store.dismiss(toast)
                        } catch {}
                    }
            }
        }
        .padding(.horizontal, 16)
        // Below the navigation bar (and the iPad tab bar), so toasts never cover toolbar buttons.
        .padding(.top, sizeClass == .regular ? 110 : 52)
        .animation(.spring(duration: 0.4), value: store.toasts.first?.id)
        .animation(.spring(duration: 0.4), value: store.purchaseNote?.id)
        .animation(.spring(duration: 0.4), value: store.airdrop?.id)
    }
}

/// What just happened on the left, and what it paid large on the right.
struct ToastView: View {
    let toast: Toast

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text(toast.icon)
                    .font(.system(size: 22))
                    .frame(width: 36, height: 36)
                    .background(Color.primary.opacity(0.12), in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(toast.title)
                        .font(.headline)
                        .lineLimit(toast.payout == nil ? nil : 1)
                    if !toast.message.isEmpty {
                        Text(toast.message)
                            .font(.subheadline)
                            .foregroundStyle(.subtext)
                            .lineLimit(toast.payout == nil ? nil : 2)
                    }
                }
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let payout = toast.payout {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(payout.amount)
                            .font(.title3.weight(.heavy).monospacedDigit())
                            .foregroundStyle(Theme.gain)
                        Text(payout.unit)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.subtext)
                    }
                    .lineLimit(1)
                    .fixedSize()
                }
            }
            if !toast.gains.isEmpty {
                HStack(spacing: 8) {
                    ForEach(toast.gains) { gain in
                        ToastGainTile(gain: gain)
                    }
                }
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: 440)
        .fixedSize(horizontal: false, vertical: true)
        .popupBackground()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
    }
}

private extension View {
    /// A nearly solid card, so the balance and the income line under a pop-up don't show through
    /// its words the way they do through glass.
    func popupBackground(tint: Color? = nil) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22)
        return background {
            shape
                .fill(.ultraThickMaterial)
                .overlay { shape.fill((tint ?? .clear).opacity(0.3)) }
                .overlay { shape.strokeBorder((tint ?? .primary).opacity(tint == nil ? 0.15 : 0.6), lineWidth: 1) }
                .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
        }
    }
}

/// What was just bought and what it added, as a compact card: how many items, the latest names,
/// tiles for what it added per second and per tap (with the new totals), any other effects, and a
/// bar running down the time it stays up. Further purchases update it in place, the numbers rolling
/// to their new values, and long lists fold into "+N more" so it never grows past a few lines.
struct PurchaseNoteView: View {
    let note: PurchaseNote
    @AppStorage(Preferences.hapticsKey) private var haptics = true

    /// Names shown before "+N more", and effects likewise.
    private static let namesShown = 3
    private static let effectsShown = 2

    var body: some View {
        let latest = Array(note.items.reversed())
        let names = latest.prefix(Self.namesShown).map { $0.count > 1 ? "\($0.name) ×\(CoinFormat.grouped($0.count))" : $0.name }
        let effects = latest.compactMap(\.effect)
        let highlight = note.highlight
        VStack(alignment: .leading, spacing: 10) {
            header(names: names, highlight: highlight)
            if note.addedIncome > 0 || note.addedTap > 0 || note.addedStep > 0 {
                HStack(spacing: 8) {
                    if note.addedIncome > 0 {
                        GainTile(title: "Per second", added: CoinFormat.rate(note.addedIncome),
                                 total: CoinFormat.rate(note.incomeNow))
                    }
                    if note.addedTap > 0 {
                        GainTile(title: "Per tap", added: CoinFormat.short(note.addedTap),
                                 total: CoinFormat.short(note.tapNow))
                    }
                    if note.addedStep > 0 {
                        GainTile(title: "Per step", added: CoinFormat.short(note.addedStep),
                                 total: CoinFormat.short(note.stepNow))
                    }
                }
            }
            // Milestones reached: the newest two, with a star.
            ForEach(Array(note.milestones.suffix(2).enumerated()), id: \.offset) { _, line in
                Label {
                    Text(line)
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "star.circle.fill")
                        .foregroundStyle(Theme.gold)
                }
            }
            if note.goalCoins > 0 {
                Label("Goal reached: +\(CoinFormat.short(note.goalCoins)) coins", systemImage: "gift.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.gain)
            }
            if !effects.isEmpty {
                Label {
                    Text(effects.prefix(Self.effectsShown).joined(separator: " · ")
                         + (effects.count > Self.effectsShown ? " · +\(effects.count - Self.effectsShown) more" : ""))
                        .lineLimit(2)
                } icon: {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Theme.accent)
                }
                .font(.subheadline)
                .foregroundStyle(.subtext)
            }
            // Runs down the time left; another purchase starts it again.
            ProgressView(timerInterval: note.updatedAt...note.updatedAt.addingTimeInterval(PurchaseNote.lifetime),
                         countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .progressViewStyle(.linear)
            .tint(Theme.accent)
            .scaleEffect(y: 0.6)
            .accessibilityHidden(true)
        }
        .padding(14)
        .frame(maxWidth: 440)
        .fixedSize(horizontal: false, vertical: true)
        .background(.regularMaterial, in: .rect(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(highlight == nil ? Theme.accent.opacity(0.35) : Theme.gold.opacity(0.9),
                              lineWidth: highlight == nil ? 1 : 2)
        }
        .overlay(alignment: .topLeading) {
            if let highlight {
                SparkleBurst()
                    .frame(width: 40, height: 40)
                    .padding(14)
                    .id(highlight)
                    .allowsHitTesting(false)
            }
        }
        .shadow(color: highlight == nil ? .black.opacity(0.3) : Theme.gold.opacity(0.45), radius: 16, y: 6)
        .animation(.snappy, value: note)
        .sensoryFeedback(.success, trigger: highlight) { _, new in haptics && new != nil }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
    }

    /// The icon, what was bought (or the purchase worth celebrating), and how many times the
    /// purchases multiplied what they raised: "×1.08 income", "×1.25 biggest combo".
    private func header(names: [String], highlight: PurchaseNote.Highlight?) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: highlight.map(Self.symbol) ?? "bag.fill.badge.plus")
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Theme.accent.gradient, in: .circle)
                .symbolEffect(.bounce, value: highlight)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if let highlight {
                        Text(Self.title(of: highlight))
                    } else {
                        Text(note.itemCount == 1 ? "Item purchased!" : "\(note.itemCount) items purchased!")
                    }
                }
                .font(.headline)
                .contentTransition(.numericText())
                HStack(spacing: 4) {
                    Text(names.joined(separator: ", "))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if note.items.count > Self.namesShown {
                        Text("+\(note.items.count - Self.namesShown) more")
                            .foregroundStyle(.subtext)
                            .fixedSize()
                            .contentTransition(.numericText())
                    }
                }
                .font(.subheadline.weight(.semibold))
            }
            Spacer(minLength: 0)
            // Every purchase says how many times it multiplied what it raised.
            if let gain = note.gain {
                VStack(alignment: .trailing, spacing: 0) {
                    Text(Self.multiple(gain.multiple))
                        .font(.title2.weight(.heavy).monospacedDigit())
                        .foregroundStyle(Theme.accent)
                        .contentTransition(.numericText())
                    Text(gain.label)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.subtext)
                        .lineLimit(1)
                }
                .fixedSize()
            }
        }
    }

    /// Two decimals, as the new-miner popup had: "×1.08", "×2.35"; past a thousand, "×1.2K".
    private static func multiple(_ value: Double) -> String {
        value < 1_000 ? "×" + String(format: "%.2f", value) : CoinFormat.multiplier(value)
    }

    private static func symbol(of highlight: PurchaseNote.Highlight) -> String {
        switch highlight {
        case .newMiner: "sparkles"
        case .milestone: "star.fill"
        }
    }

    private static func title(of highlight: PurchaseNote.Highlight) -> String {
        switch highlight {
        case .newMiner(let name): String(localized: "New miner: \(name)!")
        case .milestone(let reached): String(localized: "Milestone: \(reached)!")
        }
    }
}

/// Sparks flying out from a celebrated purchase's icon, once. Still with Reduce Motion.
private struct SparkleBurst: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOut = false

    var body: some View {
        ZStack {
            ForEach(0..<10, id: \.self) { index in
                let angle = Angle.degrees(Double(index) * 36)
                Image(systemName: index.isMultiple(of: 2) ? "sparkle" : "star.fill")
                    .font(.system(size: index.isMultiple(of: 2) ? 12 : 8, weight: .bold))
                    .foregroundStyle(Theme.gold)
                    .offset(x: isOut ? cos(angle.radians) * 46 : 0, y: isOut ? sin(angle.radians) * 46 : 0)
                    .scaleEffect(isOut ? 0.4 : 1)
                    .opacity(isOut ? 0 : 1)
            }
        }
        .opacity(reduceMotion ? 0 : 1)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.9)) { isOut = true }
        }
        .accessibilityHidden(true)
    }
}

/// One number a toast changed: "PER SECOND  +217  now 21.7K", or just the new total when the
/// change was too small to show.
private struct ToastGainTile: View {
    let gain: Toast.Gain

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(LocalizedStringKey(gain.title))
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.subtext)
            if let added = gain.added {
                Text("+\(added)")
                    .font(.title3.bold().monospacedDigit())
                    .foregroundStyle(Theme.gain)
                Text("now \(gain.total)")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.subtext)
            } else {
                Text(gain.total)
                    .font(.title3.bold().monospacedDigit())
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 14))
    }
}

/// One thing a purchase added: "PER SECOND  +10.3T  now 10.5T".
private struct GainTile: View {
    let title: LocalizedStringKey
    let added: String
    let total: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.subtext)
            Text("+\(added)")
                .font(.title3.bold().monospacedDigit())
                .foregroundStyle(Theme.gain)
                .contentTransition(.numericText())
            Text("now \(total)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.subtext)
                .contentTransition(.numericText())
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 14))
    }
}

/// A falling airdrop, as a card like the other pop-ups: catch it before the seconds run out, for
/// coins or a Bull Run. A rare whale is bluer and worth up to an hour of income.
struct AirdropButton: View {
    let airdrop: Airdrop
    let action: () -> Void
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @State private var appeared = false

    var body: some View {
        let isWhale = airdrop.kind == .whale
        Button(action: action) {
            HStack(spacing: 12) {
                Group {
                    if isWhale {
                        Text(verbatim: "🐋")
                            .font(.largeTitle)
                    } else {
                        CoinParachute()
                    }
                }
                .frame(width: 46, height: 46)
                .rotationEffect(.degrees(appeared ? 8 : -8))
                .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: appeared)
                VStack(alignment: .leading, spacing: 2) {
                    Text(isWhale ? "Whale airdrop!" : "Airdrop incoming!")
                        .font(.headline)
                    Text(isWhale ? "Catch it for an hour of mining" : "Tap to catch it")
                        .font(.subheadline)
                        .foregroundStyle(.subtext)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                TimelineView(.periodic(from: .now, by: 0.25)) { context in
                    let remaining = max(0, airdrop.expiresAt.timeIntervalSince(context.date))
                    CountdownRing(fraction: remaining / max(1, airdrop.lifetime), seconds: Int(remaining.rounded(.up)),
                                  color: isWhale ? .cyan : Theme.bitcoin)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .frame(maxWidth: 440)
        .fixedSize(horizontal: false, vertical: true)
        .popupBackground(tint: isWhale ? .cyan : Theme.bitcoin)
        .sensoryFeedback(isWhale ? .impact(weight: .heavy) : .impact(weight: .medium), trigger: appeared) { _, new in
            haptics && new
        }
        .onAppear { appeared = true }
        .accessibilityLabel(isWhale ? "Whale airdrop, worth an hour of mining. Tap to catch it before it disappears."
                                    : "Airdrop. Tap to catch it before it disappears.")
    }
}

/// A coin coming down under a striped parachute, drawn on a 46-point square.
struct CoinParachute: View {
    var body: some View {
        Canvas { context, size in
            let unit = size.width / 46
            func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * unit, y: y * unit) }

            // The cords, from the canopy's edge to the coin.
            var cords = Path()
            for x in stride(from: 4, through: 42, by: 9.5) {
                cords.move(to: point(x, 18))
                cords.addLine(to: point(23, 31))
            }
            context.stroke(cords, with: .color(Theme.subtext), lineWidth: unit)

            // The canopy, scalloped along its edge, with a lighter middle.
            var canopy = Path()
            canopy.move(to: point(4, 18))
            canopy.addCurve(to: point(42, 18), control1: point(4, -2), control2: point(42, -2))
            canopy.addQuadCurve(to: point(32.5, 18), control: point(37.25, 14))
            canopy.addQuadCurve(to: point(23, 18), control: point(27.75, 14))
            canopy.addQuadCurve(to: point(13.5, 18), control: point(18.25, 14))
            canopy.addQuadCurve(to: point(4, 18), control: point(8.75, 14))
            context.fill(canopy, with: .color(Theme.bitcoin))
            var middle = Path()
            middle.move(to: point(13.5, 18))
            middle.addCurve(to: point(23, 3), control1: point(14, 8), control2: point(19, 3))
            middle.addCurve(to: point(32.5, 18), control1: point(27, 3), control2: point(32, 8))
            middle.addQuadCurve(to: point(23, 18), control: point(27.75, 14))
            middle.addQuadCurve(to: point(13.5, 18), control: point(18.25, 14))
            context.fill(middle, with: .color(Color(red: 1, green: 0.96, blue: 0.89)))

            context.draw(context.resolve(Image("CoinSmall")),
                         in: CGRect(origin: point(12.5, 25), size: CGSize(width: 21 * unit, height: 21 * unit)))
        }
    }
}

/// A ring that empties as time runs out, around the seconds left.
struct CountdownRing: View {
    let fraction: Double
    let seconds: Int
    var color = Theme.bitcoin

    var body: some View {
        ZStack {
            Circle()
                .stroke(.secondary.opacity(0.3), lineWidth: 4)
            Circle()
                .trim(from: 0, to: max(0, min(1, fraction)))
                .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.25), value: fraction)
            Text(verbatim: "\(seconds)")
                .font(.system(size: 14, weight: .bold).monospacedDigit())
        }
        .frame(width: 34, height: 34)
    }
}
