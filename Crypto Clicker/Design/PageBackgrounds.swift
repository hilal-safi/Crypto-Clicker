import SwiftUI
import CryptoClickerKit

// Each main page's background, picked in Settings › Looks › Backgrounds from the same looks as the
// Mine tab's: Mine starts on the Bitcoin wallpaper, and the others on their own soft gradient
// (Clean, in the page's color), which every page has from the start.

extension AppTab {
    /// The page's name, for the background picker.
    var title: String {
        switch self {
        case .mine: String(localized: "Mine")
        case .shop: String(localized: "Shop")
        case .arcade: String(localized: "Arcade")
        case .trophies: String(localized: "Trophies")
        case .settings: String(localized: "Settings")
        }
    }

    /// Where the page's background is stored.
    var backdropKey: String {
        switch self {
        case .mine: Preferences.mineBackdropKey
        case .shop: Preferences.shopBackdropKey
        case .arcade: Preferences.arcadeBackdropKey
        case .trophies: Preferences.trophiesBackdropKey
        case .settings: Preferences.settingsBackdropKey
        }
    }

    /// The background the page starts with, always available to it, and what a background locked
    /// again (after a reset) falls back to.
    var standardBackdrop: MineBackdrop {
        self == .mine ? .bitcoin : .clean
    }

    /// The page's color, for its soft gradient.
    var tint: Color {
        switch self {
        case .mine: Theme.bitcoin
        case .shop: Theme.shop
        case .arcade: Theme.arcade
        case .trophies: Theme.trophies
        case .settings: Theme.settings
        }
    }
}

extension GameState {
    /// The background `page` shows for the one picked: it, while it's unlocked (the page's own is
    /// always), otherwise the page's own.
    func shownBackdrop(_ picked: MineBackdrop, on page: AppTab) -> MineBackdrop {
        picked == page.standardBackdrop || isUnlocked(picked) ? picked : page.standardBackdrop
    }
}

/// A main page's background, full screen and behind the safe areas: its own soft gradient in
/// `tint` (the page's color, or the Shop's green on its tokens), or the scene picked for it, with
/// nothing to center on but the middle of the page.
struct PageBackground: View {
    let page: AppTab
    let tint: Color
    @Environment(GameStore.self) private var store
    @AppStorage private var picked: MineBackdrop

    init(page: AppTab, tint: Color? = nil) {
        self.page = page
        self.tint = tint ?? page.tint
        _picked = AppStorage(wrappedValue: page.standardBackdrop, page.backdropKey)
    }

    var body: some View {
        let shown = store.game.shownBackdrop(picked, on: page)
        Group {
            if shown == .clean {
                AppBackground(tint: tint)
            } else {
                GeometryReader { _ in
                    MineScene(backdrop: shown, tint: tint, showsCoinGlow: false)
                }
                .ignoresSafeArea()
            }
        }
        .accessibilityHidden(true)
    }
}
