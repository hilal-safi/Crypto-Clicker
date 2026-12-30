import SwiftUI
import CryptoClickerKit

// Shared by the app and its widgets.

extension CoinFinish {
    /// The glow around the coin.
    var glow: Color {
        switch self {
        case .gold: Color(red: 0.97, green: 0.58, blue: 0.10)
        case .silver: Color(white: 0.85)
        case .roseGold: Color(red: 0.95, green: 0.55, blue: 0.60)
        case .emerald: Color(red: 0.15, green: 0.80, blue: 0.45)
        case .sapphire: Color(red: 0.20, green: 0.45, blue: 1.00)
        case .amethyst: Color(red: 0.65, green: 0.35, blue: 0.95)
        case .obsidian: Color(red: 0.45, green: 0.30, blue: 0.60)
        case .holographic: Color(red: 0.40, green: 0.85, blue: 1.00)
        case .titanium: Color(red: 0.55, green: 0.66, blue: 0.80)
        case .forged: Color(red: 0.80, green: 0.45, blue: 0.22)
        case .platinum: Color(red: 0.75, green: 0.88, blue: 1.00)
        case .ruby: Color(red: 0.95, green: 0.12, blue: 0.18)
        case .nebula: Color(red: 0.55, green: 0.30, blue: 1.00)
        case .aurora: Color(red: 0.25, green: 0.95, blue: 0.75)
        }
    }
}

/// The coin artwork in a finish, held still: the gold coin, recoloured. Holographic and Aurora
/// show one moment of their shimmer.
struct CoinFinishImage: View {
    var finish = CoinFinish.gold
    /// The image asset: the widgets have smaller copies of the coin ("CoinLive", "CoinMini") for
    /// the Live Activity, which needs pictures close to the size they're shown at.
    var image = "Coin"

    var body: some View {
        let coin = Image(image).resizable().scaledToFit()
        switch finish {
        case .gold:
            coin
        case .silver:
            coin.saturation(0).brightness(0.06).contrast(1.15)
        case .roseGold:
            coin.hueRotation(.degrees(-30)).saturation(0.75).brightness(0.03)
        case .emerald:
            coin.hueRotation(.degrees(95)).saturation(1.1)
        case .sapphire:
            coin.hueRotation(.degrees(180)).saturation(1.1)
        case .amethyst:
            coin.hueRotation(.degrees(235)).saturation(0.95)
        case .obsidian:
            coin.saturation(0.15).brightness(-0.32).contrast(1.45)
        case .holographic:
            coin.hueRotation(.degrees(150))
        // Two hours of Offline Mining's: cool blue-grey steel.
        case .titanium:
            coin.hueRotation(.degrees(178)).saturation(0.28).brightness(-0.08).contrast(1.35)
        // The prestige milestones' finishes: dark bronze, icy platinum, deep red, violet, and
        // (in the app) a green that drifts to violet.
        case .forged:
            coin.hueRotation(.degrees(-10)).saturation(0.7).brightness(-0.14).contrast(1.4)
        case .platinum:
            coin.hueRotation(.degrees(170)).saturation(0.3).brightness(0.12).contrast(1.2)
        case .ruby:
            coin.hueRotation(.degrees(-40)).saturation(1.7).brightness(-0.12).contrast(1.3)
        case .nebula:
            coin.hueRotation(.degrees(225)).saturation(1.6).brightness(-0.12).contrast(1.4)
        case .aurora:
            Self.aurora(coin, degrees: 135)
        }
    }

    /// The Aurora finish at one point of its drift: green at 115 degrees, violet at 235.
    static func aurora(_ coin: some View, degrees: Double) -> some View {
        coin.hueRotation(.degrees(degrees)).saturation(1.45).brightness(0.02).contrast(1.15)
    }
}
