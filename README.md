<p align="center">
  <img src=".github/images/coin.png" width="160" alt="The game's gold coin">
</p>

<h1 align="center">Crypto Clicker</h1>

<p align="center">
  <b>Tap a coin. Build a mining empire. Start over, richer.</b><br>
  An idle game for iPhone, iPad and Apple Watch.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS_%26_iPadOS-26-F7931A" alt="iOS and iPadOS 26">
  <img src="https://img.shields.io/badge/watchOS-26-F7931A" alt="watchOS 26">
  <img src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white" alt="Swift 6">
  <a href="https://github.com/hilal-safi/Crypto-Clicker/actions/workflows/kit-tests.yml"><img src="https://github.com/hilal-safi/Crypto-Clicker/actions/workflows/kit-tests.yml/badge.svg?branch=main&event=push" alt="Kit tests"></a>
</p>

<p align="center">No ads. No purchases. No real crypto.</p>

## The game

- 👆 **Tap** fast to build a combo, up to ×15.
- ⛏️ **Mine** with 20 miners, from a Chromebook to the Infinity Engine.
- 🌙 **Leave** and your miners keep earning, for up to three days.
- ✨ **Prestige** to start over with points that boost production and buy perks.
- 📈 **Trade** 11 tokens on a simulated market.
- 🚶 **Walk** and your steps earn coins.
- 🏆 **Collect** daily rewards, achievements and over 70 looks.
- ⌚ **Glance** at your balance on your watch, Home Screen or Lock Screen, or ask Siri.

### Mini-games

**Arcade:** your score pays coins.

- ⛓️ **Block Chain:** stack coin blocks into full rows.
- 🔗 **Hash Chain:** grow your chain and never cross it.
- 🪙 **Token Swap:** line up three or more.
- ⛏️ **Merge Mining:** slide miners together to upgrade them.
- 📈 **Pump and Dump:** tap the coins, dodge the scams.
- 🫧 **Bubble Market:** pop three of a kind.
- 💥 **Hash Smash:** smash every hash block.
- 👾 **Scam Invaders:** shoot down the scam tokens.

**Casino:** bet the game's own tokens, never real money.

- 🃏 **21 Million:** get closer to 21 than the dealer.
- 💎 **Diamond Hands:** keep your best cards and draw once.
- 🎰 **Crypto Slots:** three Bitcoins pay the most.
- 🚀 **To the Moon:** cash out before the crash.

## Run it

You need Xcode 26 or later.

```sh
git clone https://github.com/hilal-safi/Crypto-Clicker.git
cd Crypto-Clicker
open "Crypto Clicker.xcodeproj"
```

Pick the **Crypto Clicker** scheme and an iOS 26 simulator or device, then run.

- **On a device:** the app and its widgets share an app group. If Xcode says it isn't set up, tick
  `group.Hilal-Safi.Crypto-Clicker` in both targets' Signing & Capabilities.
- **iCloud backups** need a paid developer account. Without one, the game backs up to files only.

## How it's built

SwiftUI and Swift 6, with no third-party packages and no server.

| Folder | What's inside |
|---|---|
| `Crypto Clicker/` | The iPhone and iPad app, with its screens in `Features/` |
| `Crypto Clicker Watch App/` | The Apple Watch app |
| `Crypto Clicker Widgets/` | Widgets and the Live Activity |
| `CryptoClickerKit/` | Every game rule, shared by all three |
| `Shared/` | Code the app and widgets both use |

- **`GameState`** is the whole saved game, and every rule is a method on it, so the rules can be
  tested without a device.
- **`GameStore`** runs the app: the clock, saving, Apple Health, the watch and the widgets.
- **The clock** sets token prices, news and quests, so every device agrees offline.

## Change it

- **Balance:** the numbers are in the kit's [`Tuning.swift`](CryptoClickerKit/Sources/CryptoClickerKit/Catalog/Tuning.swift)
  and the catalog files beside it.
- **Saved data:** raise `GameState.saveVersion`, update older saves in `GameState.init(from:)`, and
  add a test to `SaveTests`.
- **Text:** it's in the `Localizable.xcstrings` files.
- **Testing Tools:** debug builds add coins, prestiges and more at the bottom of Settings.

## Test it

```sh
cd CryptoClickerKit
swift test                        # every rule
RUN_BALANCE_TESTS=1 swift test    # plus weeks of simulated play (slow)
```

The kit also builds on Linux. GitHub runs the tests on every push to `main` and every pull request,
and the simulations every Monday.
