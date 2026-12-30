import SwiftUI
import CryptoClickerKit

// What every look's picker shares: the grid of looks, and a small icon for a look of any kind
// (the prestige milestones, the prestige sheet).

/// A look's picker: what it's for, a big preview of the one picked, then a grid of every look of
/// its kind with its name and, while it's locked, what unlocks it. `header` goes above it all (the
/// backgrounds' Use on All Pages).
struct LookGrid<Look: MineLook, Header: View, Preview: View>: View {
    @Binding var selected: Look
    /// What the looks are, before how they're unlocked.
    let intro: String
    let tint: Color
    /// Plays the picked look on the big preview, when it has something to play.
    var tryIt: (() -> Void)?
    /// The look that's always there to pick, and what a look locked again (after a reset) shows as:
    /// the kind's standard one, or a page's own background.
    var standard: Look
    let header: Header
    /// A look at a size: about 150 points for the big preview, 64 for a tile.
    let preview: (Look, CGFloat) -> Preview
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.hapticsKey) private var haptics = true

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 14)]

    init(selected: Binding<Look>, intro: String, tint: Color, tryIt: (() -> Void)? = nil, standard: Look = Look.standard,
         @ViewBuilder header: () -> Header, @ViewBuilder preview: @escaping (Look, CGFloat) -> Preview) {
        _selected = selected
        self.intro = intro
        self.tint = tint
        self.tryIt = tryIt
        self.standard = standard
        self.header = header()
        self.preview = preview
    }

    var body: some View {
        let game = store.game
        let progress = game.lookProgress
        let stars = progress.stars, prestiges = progress.prestiges
        // A look locked again (after a reset) shows as the one it falls back to.
        let shown = selected == standard || game.isUnlocked(selected) ? selected : standard
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                Text("\(intro) You have \(stars) \(stars == 1 ? "star" : "stars") and \(prestiges) \(prestiges == 1 ? "prestige" : "prestiges").")
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
                featured(shown)
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Look.allCases) { look in
                        tile(look, isUnlocked: look == standard || look.isUnlocked(by: progress),
                             isSelected: look == shown)
                    }
                }
            }
            .padding(16)
        }
        .background { AppBackground(tint: tint) }
        .sensoryFeedback(.selection, trigger: selected) { _, _ in haptics }
        .navigationTitle(Look.kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The look picked, large.
    private func featured(_ look: Look) -> some View {
        VStack(spacing: 10) {
            preview(look, 150)
                .padding(.vertical, 22)
                .contentShape(.rect)
                .onTapGesture { tryIt?() }
                .accessibilityAddTraits(tryIt == nil ? [] : .isButton)
                .accessibilityLabel(tryIt == nil ? "Preview" : "Try \(look.name)")
            Text(look.name)
                .font(.title3.bold())
            Text(look.detail)
                .font(.subheadline)
                .foregroundStyle(.subtext)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background { CardSurface(cornerRadius: 22) }
    }

    private func tile(_ look: Look, isUnlocked: Bool, isSelected: Bool) -> some View {
        let status = isUnlocked ? (isSelected ? "Selected" : "Unlocked") : look.requirement
        return Button {
            if isUnlocked { selected = look }
        } label: {
            VStack(spacing: 8) {
                preview(look, 64)
                    .padding(6)
                    .opacity(isUnlocked ? 1 : 0.35)
                    .overlay {
                        if !isUnlocked {
                            Image(systemName: "lock.fill")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.primary)
                        }
                    }
                Text(look.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                // A locked look says what unlocks it: a star for stars, a rosette for prestiges, a
                // moon for Offline Mining.
                Group {
                    if isUnlocked {
                        Text(status)
                    } else {
                        Label(status, systemImage: look.unlock.symbol)
                            .labelStyle(.titleAndIcon)
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? Theme.accent : Theme.subtext)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background { TileBackground(isSelected: isSelected) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(look.name)
        .accessibilityValue(isUnlocked ? status : "Locked, needs \(look.requirement)")
        .accessibilityHint(look.detail)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension LookGrid where Header == EmptyView {
    init(selected: Binding<Look>, intro: String, tint: Color, tryIt: (() -> Void)? = nil,
         @ViewBuilder preview: @escaping (Look, CGFloat) -> Preview) {
        self.init(selected: selected, intro: intro, tint: tint, tryIt: tryIt, header: { EmptyView() }, preview: preview)
    }
}

extension LookUnlock {
    /// The symbol beside what unlocks a look.
    var symbol: String {
        switch self {
        case .stars: "star.fill"
        case .prestiges: "rosette"
        case .offline: "moon.zzz.fill"
        }
    }
}

/// A picker tile's card, outlined while it's the one picked.
private struct TileBackground: View {
    let isSelected: Bool

    var body: some View {
        CardSurface(cornerRadius: 18)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Theme.accent, lineWidth: 2.5)
                }
            }
    }
}

/// A look of any kind, small and still, for lists: the coin in its finish, a background's scene,
/// or the symbol of what the look does.
struct LookIcon: View {
    let look: LookEntry
    var size: CGFloat = 28

    var body: some View {
        Group {
            switch look.kind {
            case .finish:
                CoinArt(finish: CoinFinish(rawValue: look.rawValue) ?? .gold)
            case .background:
                MineScene(backdrop: MineBackdrop(rawValue: look.rawValue) ?? .bitcoin, isStill: true)
                    .clipShape(.rect(cornerRadius: size * 0.22))
            case .rain:
                RainIcon(rain: TapRain(rawValue: look.rawValue) ?? .coins, size: size)
            case .rim, .tapEffect, .tapNumbers:
                Image(systemName: symbol)
                    .font(.system(size: size * 0.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: size, height: size)
                    .background(Theme.accent.gradient, in: .circle)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var symbol: String {
        switch look.kind {
        case .rim: "circle.circle"
        case .tapEffect: (CoinTapEffect(rawValue: look.rawValue) ?? .none).symbol
        default: "textformat.123"
        }
    }
}
