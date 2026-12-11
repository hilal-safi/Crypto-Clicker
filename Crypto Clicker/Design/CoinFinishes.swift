import SwiftUI
import CryptoClickerKit

/// The coin artwork in a finish: the gold coin, recoloured (see `CoinFinishImage`, which the
/// widgets share). Holographic shimmers through every hue and Aurora drifts from green to violet;
/// both hold still with Reduce Motion on.
struct CoinArt: View {
    var finish = CoinFinish.gold
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if finish == .holographic && !reduceMotion {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                let degrees = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6) * 60
                Image("Coin").resizable().scaledToFit().hueRotation(.degrees(degrees))
            }
        } else if finish == .aurora && !reduceMotion {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                // Twelve seconds from green through teal to violet and back.
                let phase = sin(context.date.timeIntervalSinceReferenceDate * .pi / 6)
                CoinFinishImage.aurora(Image("Coin").resizable().scaledToFit(), degrees: 175 + 60 * phase)
            }
        } else {
            CoinFinishImage(finish: finish)
        }
    }
}

/// The coin's finishes, for picking one in Settings.
struct CoinFinishPicker: View {
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.coinFinishKey) private var selected = CoinFinish.gold

    var body: some View {
        LookGrid(selected: $selected, intro: "Finishes for the coin.", tint: store.game.shown(selected).glow) { finish, size in
            CoinArt(finish: finish)
                .frame(width: size, height: size)
                .shadow(color: finish.glow.opacity(0.5), radius: size * 0.14)
        }
    }
}
