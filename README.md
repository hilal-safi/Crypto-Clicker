# Crypto Clicker

An idle mining game for iPhone and Apple Watch, built with SwiftUI and iOS 26's Liquid Glass design.
Tap the coin, hire miners, play the casino and arcade, and prestige for permanent bonuses.
No real cryptocurrency, no ads, no purchases.

## Features

- **Mining.** Tap for coins and build quick-tap combos, then buy 20 miners from a Chromebook to an
  Infinity Engine (the last ten wait for prestiges). Each unit costs 15% more (the first three GPU Rigs and Servers less, so the
  opening reaches them in about ten minutes and half an hour), milestones double output and Mk
  upgrades triple it, and the Shop marks the best value and shows what each miner and upgrade adds to your
  income and how soon it pays for itself (a miner's in the pop-up from its icon). A new tier or a
  milestone gets a celebration with the income it adds, and shortcuts jump between the Shop's
  sections.
- **Upgrades and power-ups.** 26 one-time upgrades; combo power-ups (Combo Booster to ×15, Quick
  Combos to 6× as fast, Combo Keeper to 3 seconds); Airdrop Magnet and Bull Run Booster for the late game, up to a quintillion
  coins a level; and Offline Mining, which keeps
  miners earning while the app is closed, from six minutes (what you start with) up to three days over 202 levels
  (a quarter hour a level up to a day). Time away pays 5% of your income, and Offline Efficiency
  adds 1% per level (95 levels, the last few costing up to a quintillion) up to all of it.
- **Prestige.** After 15 billion coins mined, start a new run for points that add production (5% each
  for the first 50, then with the square root of the points) and buy 19 permanent perks. A prestige
  resets coins, miners and upgrades, and power-ups drop back (Offline Mining to 20 minutes, Offline
  Efficiency to 20%, the rest to half their levels) unless the HODL perk keeps them. The first
  prestige reveals three new miners, the 4th, 7th, 10th, 11th, 13th, 15th and 17th one more each,
  and a few late upgrades and power-ups wait for a prestige or more. Run History compares every run (how long it took, what it mined, the
  points it earned), and fourteen prestige milestones, from 1 to 30 prestiges, unlock 24 looks for
  the Mine tab.
- **Daily play.** A daily reward streak, three quests a day, a daily challenge in one of your games,
  airdrops, whales and Bull Runs.
- **Tokens.** Eleven tokens, from SafeMoon at 100 coins to Bitcoin, whose simulated prices drift with
  in-game news; each is tagged Stable, Moderate or Volatile. Buy them to bet in the casino or sell
  later: each sale shows its fee, the coins it pays and how it compares with what you paid for the
  tokens you hold. That cost follows the tokens bought: they're sold first, casino losses come out of
  tokens won first, won tokens cost nothing, and a prestige clears it. The wallet shows what
  your tokens cost against what they're worth, a guide explains trading, and the latest 50 trades are
  kept. Statistics shows what each token held cost and how it has done since.
- **Casino.** 21 Million (blackjack), Crypto Slots (a classic 3×1 machine or a 5×3 video machine with
  five lines), Diamond Hands (video poker) and To the Moon (a crash game with a 2× or a riskier 5×
  rocket), played with tokens or practice chips.
- **Arcade.** Eight games that pay coins for points (a minute of good play pays about four minutes
  of income, about what the casino's tables pay), each with its own modes, speed or difficulty,
  records and backdrop. Star favorites to pin them to the top; the last games played are a tap away, and new
  ones are marked until played:

  | Game | What it is |
  | --- | --- |
  | Block Chain | Falling blocks with gas spikes; Endless, Block Rush and Today's Pieces |
  | Merge Mining | Slide miners together up to the Lunar Base; Classic and a Daily Puzzle |
  | Hash Chain | A growing chain in four arenas, or a one-minute Coin Rush |
  | Hash Smash | Brick breaking with power-ups and a whale boss every fifth level; fixed levels (start at any reached) or random walls, on Easy, Regular or Hard |
  | Bubble Market | Bubble shooting in Waves, a two-minute Flash Market, or Today's Market |
  | Scam Invaders | Shoot down scam coins and the Bear boss, with ships that take hits; fixed waves (start at any reached) or random ones, on Easy, Regular or Hard |
  | Pump and Dump | Tap coins as they list, on a 3×3, 4×4 or 5×5 board |
  | Token Swap | Match-three with 30 levels in two chapters, a daily puzzle, random levels and Classic |

- **Progress.** 79 achievements with four tiers (each star adds 1% production) in seven
  collections, Hard-mode badges for Hash Smash and Scam Invaders among them, an Arcade Rank up to
  Mythic, and Style looks for the coin and two kinds for every game (one look at each rank from 2 to
  48, many sooner with a game's achievement). Stars and prestiges unlock 75 looks in six kinds: coin
  finishes and rims, tap effects, tap numbers, what rains down as you tap, and backgrounds, which
  each main page (Mine, Shop, Arcade, Trophies and Settings) picks for itself, the night scenes
  keeping that page dark. Goals shows what to aim for next (tap one to go
  there), also from the flag beside the tokens on the Mine tab, and Statistics charts your income
  (on a logarithmic or linear scale) and keeps every record, this run against your best.
- **Steps.** Steps from Apple Health on iPhone and Apple Watch pay a small share of income (a coin
  at least), multiplied by six step boosters, the biggest of them (Proof of Stride, ×5) late in a
  run. The first day's steps are paid the next day, a coin each. Tap the steps card to see what a
  step pays, and the prestige box what your points do; Statistics keeps your best day and best
  week.
- **Beyond the app.** An Apple Watch app, Home Screen and Lock Screen widgets, a Live Activity (on
  the Lock Screen, in the Dynamic Island, and in CarPlay and the watch's Smart Stack, with a
  countdown and a bar that fill as the miners earn), and a Siri shortcut for your balance.
- **Backup.** Settings, Backup and Save Files. The game is copied every ten minutes or so while
  playing and whenever the app is left, in the app's folder in the Files app (which the iPhone's own
  backup includes): the latest copy of each of the last three days and the first of each of the
  last three weeks, months and years, twelve at most, plus the last three snapshots. No account or
  capability needed. Pick a
  folder in Files, iCloud Drive included, to keep a copy there too and carry on from it on another
  iPhone. Where the app has the iCloud capability, it also backs up to iCloud's key-value storage,
  and the Backup page says when a backup there fails (too big, iCloud full). A backup in the folder
  or iCloud only ever replaces an earlier copy of the same game: a copy further on, or of another
  game, stays until the player restores it or replaces it. Before a restore or a reset, the game is
  kept as a snapshot. Any backup can be restored, and a save file exported or imported. Steps from
  Apple Health stay on the device.
- **Help.** How to Play in Settings, plus a rules sheet in every game.

## Requirements

- Xcode 26 or later
- iOS 26 / iPadOS 26 and watchOS 26
- Automatic signing. The app and its widgets share the app group `group.Hilal-Safi.Crypto-Clicker`; if
  Xcode reports it isn't set up, tick it under App Groups in both targets' Signing & Capabilities.
- Optional: the iCloud capability with Key-value storage on the Crypto Clicker target, for the
  iCloud backup (it needs a paid developer account). Without it, as with a free Personal Team, the
  game runs the same with its file backups, and Settings says iCloud isn't available.

## Project layout

```
Crypto Clicker/            iPhone and iPad app: App, Services, Design, Features
Crypto Clicker Watch App/  Apple Watch app
Crypto Clicker Widgets/    Balance widget and Live Activity
Shared/                    Code shared by the app and the widgets
CryptoClickerKit/          Swift package with every game rule, shared by all targets
  Sources/                 Catalog, State, Engine, MiniGames, Storage, Sync, Support
  Tests/                   Swift Testing suite
Config/                    Entitlements
```

## Architecture

- **One value holds the game.** `GameState` is a `Codable` struct, and every rule is a method on it in
  CryptoClickerKit, so the rules are tested without a device and shared by every target.
- **One model drives the app.** `GameStore` is the `@Observable` model: it runs the clock, saves the
  game as an atomic JSON file, and connects Apple Health, the watch and the widgets.
- **Time is paid once.** The live clock and returning from the background share one path, so no time
  is paid twice or lost.
- **No server.** Token prices, news, quests and daily seeds are worked out from the clock, so every
  device agrees without a network.
- **Saves are protected.** A save that can't be read is set aside, never deleted; one from a newer
  version of the app is never opened (or saved over) until the app is updated; and unfinished bets
  and arcade runs are settled on the next launch. Every save carries its game's id and how many
  times it has been saved, so a backup only replaces an earlier copy of the same game, never one
  further on or of another game without the player choosing to. Backups and save files leave Apple
  Health data behind.
- **The watch and widgets project the balance** from a snapshot the app shares, and watch taps are
  numbered so each is paid exactly once.

## Tests

```sh
cd CryptoClickerKit
swift test
```

The suite covers the rules and their edge cases, every arcade game played with random input and
uneven frames, and saves from earlier versions. The balance simulations (players walking 0 to
10,000 steps a day for three weeks, the casino's returns, and bots checking every arcade game pays
about the same) take about 20 minutes, so they run only when asked:

```sh
RUN_BALANCE_TESTS=1 swift test                            # everything
RUN_BALANCE_TESTS=1 swift test --filter ArcadeBalanceTests # just the arcade bots
```

The package builds anywhere Swift 6 runs, Linux included, since it uses no Apple frameworks.

GitHub Actions runs the suite on pushes and pull requests, and the balance simulations every Monday
(`.github/workflows/kit-tests.yml`).

## Testing tools

Debug builds have a Testing Tools screen at the bottom of Settings: add coins, tokens and miners,
unlock every game and look, count prestiges, start a new day, and more. It's compiled out of
Release builds.
