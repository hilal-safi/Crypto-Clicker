# Crypto Clicker

An idle mining game for iPhone, iPad and Apple Watch, written in SwiftUI for iOS 26. No real
cryptocurrency, ads or purchases.

## How to play

- **Tap** the coin to earn coins. Quick taps build a combo, worth up to ×15. Holding it taps slowly
  for you.
- **Buy miners** to earn coins every second. There are 20, from a Chromebook to the Infinity Engine.
  Owning 25, 50, 75 and so on of one doubles its output each time, and Mk upgrades triple it.
- **Buy upgrades and power-ups** to boost production, taps, combos, steps and mini-game rewards.
- **Leave** and the miners keep earning: five minutes at 5% of your income to begin with. Offline
  Mining and Offline Efficiency take that to three days and all of it. Reaching 30 minutes, 2 hours,
  8 hours, a day and three days also raises what time away pays for good, and the first three come
  by themselves after a while.
- **Catch airdrops** as they fall. They hold coins, or a Bull Run that makes production ×7 for a
  minute.
- **Walk**, and your steps earn coins through Apple Health.
- **Trade tokens** on a simulated market, or bet them in the casino.
- **Prestige** after mining 10 billion coins. You start a new run with points that add production,
  buy permanent perks and reveal later miners.
- **Follow the goals.** Small milestones pay 30 seconds of income and large ones a minute. Daily
  rewards and quests pay more, and every achievement star adds 1% to production.
- **Stay, and come back.** Income grows by 5% after five minutes in the app, 15% after ten and 35%
  after twenty. After half a day or more away, opening the game starts a Bull Run.

Settings › How to Play in the app has the full rules.

### Mini-games

Arcade games pay coins for your score. Casino games are played with the game's own tokens, never
real money. Each one's engine is in the kit's `MiniGames/` folder.

| Game | Type | How it plays | Engine |
|---|---|---|---|
| Block Chain | Arcade | Stack coin blocks into full rows | `Tetris.swift` |
| Hash Chain | Arcade | Grow your chain and never cross it | `Snake.swift` |
| Token Swap | Arcade | Swap tokens to line up three or more | `TokenSwap.swift` |
| Merge Mining | Arcade | Slide miners together to upgrade them | `Merge2048.swift` |
| Pump and Dump | Arcade | Tap coins before they're delisted, and dodge the scams | `PumpDump.swift` |
| Bubble Market | Arcade | Pop three of a kind before the market crashes | `BubbleShooter.swift` |
| Hash Smash | Arcade | Smash every hash block with the coin ball | `BrickBreaker.swift` |
| Scam Invaders | Arcade | Shoot down the scam tokens before they land | `Invaders.swift` |
| 21 Million | Casino | Get closer to 21 than the dealer | `Blackjack.swift` |
| Diamond Hands | Casino | Keep your best cards and draw once | `VideoPoker.swift` |
| Crypto Slots | Casino | Match symbols; three Bitcoins pay the most | `Slots.swift`, `VideoSlots.swift` |
| To the Moon | Casino | Cash out before the market crashes | `MoonFlight.swift` |

## Requirements

- Xcode 26 or later, for iOS/iPadOS 26 and watchOS 26. Open `Crypto Clicker.xcodeproj` and run the
  Crypto Clicker scheme.
- Automatic signing. The app and its widgets share the app group
  `group.Hilal-Safi.Crypto-Clicker`; if Xcode reports it isn't set up, tick it under App Groups in
  both targets' Signing & Capabilities.
- Optional: the iCloud capability with Key-value storage on the app target, for iCloud backups
  (it needs a paid developer account). Without it the game keeps its file backups only.

## Folder structure

```
Crypto Clicker/                 iPhone and iPad app
  App/                          entry point, GameStore (the app's model) and its actions,
                                preferences, Siri shortcuts
  Services/                     Apple Health steps, backups, the watch link, widgets, notifications,
                                sounds
  Design/                       theme, shared components, coin and page looks, tap effects
  Features/                     one folder per area of the app
    Root/                       tabs, notifications, the welcome-back report
    Mine/                       the coin, the steps and prestige cards, statistics, goals, How to Play
    Shop/                       miners, upgrades, power-ups, prestige, run history
    Arcade/                     the arcade and casino screens, Arcade Rank, the daily challenge
    Exchange/                   the token market
    Trophies/                   achievements and dailies
    Settings/                   settings, backups, Testing Tools (debug builds)
Crypto Clicker Watch App/       Apple Watch app: tapping, the balance, steps
Crypto Clicker Widgets/         Home and Lock Screen widgets, the Live Activity
Shared/                         code the app and the widgets both compile
CryptoClickerKit/               Swift package with every game rule, used by all three targets
  Sources/CryptoClickerKit/
    Catalog/                    what exists (miners, upgrades, power-ups, perks, tokens, achievements,
                                looks) and Tuning.swift, which holds every balance number
    State/                      GameState, the whole saved game, and the records it keeps
    Engine/                     the rules, as GameState methods: economy, actions, prestige, dailies,
                                market, goals
    MiniGames/                  each arcade and casino game's engine
    Storage/                    saving, save files, backup rotation
    Sync/                       balance snapshots for the watch and widgets
    Support/                    formatting, coding helpers, seeded randomness
  Tests/CryptoClickerKitTests/  Swift Testing suite, with the balance simulations
Config/                         entitlements
scripts/test.sh                 the tests, the balance simulations and the balance report
.github/workflows/              tests, balance and app checks on GitHub
.github/app-check/              the sample game and script the app check opens every tab with
```

## How it fits together

- **One value holds the game.** `GameState` is a `Codable` struct in the kit, and every rule is a
  method on it, so the rules run and are tested without a device and every target shares them.
- **One model drives the app.** `GameStore` is the `@Observable` model: it runs the clock, calls
  the kit's actions, saves the game as an atomic JSON file and connects Apple Health, the watch and
  the widgets. Views read it and act through it.
- **Time is paid once.** The live clock and coming back from the background share one path.
- **No server.** Token prices, news, quests and daily seeds are worked out from the clock, so every
  device agrees offline.
- **Saves are versioned.** `GameState.saveVersion` goes up whenever what's saved changes, and
  `GameState.init(from:)` brings older saves forward. A save from a newer version is never opened
  or overwritten, one that can't be read is set aside rather than deleted, and each save carries its
  game's id and revision, so a backup only replaces an earlier copy of the same game.
- **The watch and widgets** project the balance from a snapshot the app shares; watch taps are
  numbered, so each is paid exactly once.

## Working on it

- **Balance:** change the numbers in `Catalog/Tuning.swift` (and the catalog files), then run
  `scripts/test.sh balance`, and `scripts/test.sh report` to see how a player gets on.
- **Saved data:** raise `saveVersion`, migrate the old form in `GameState.init(from:)` and add a
  case to `SaveTests`.
- **Files:** the Xcode groups follow the folders, so new Swift files are included on their own.
- **Text:** in String Catalogs: `Localizable.xcstrings` in the app, the widgets and the kit's
  `Resources`.

## Tests

```sh
scripts/test.sh                     # every quick test
scripts/test.sh balance             # plus the long simulations: pacing, casino, arcade
scripts/test.sh report casual 60    # a player's 60 days as a table (`PlayerProfile` lists the players)
```

- **The rules** are tested one by one, and older saves are opened and brought forward.
- **Random play** presses everything in any order, with senseless amounts too, and checks after every
  action that the books balance: each coin came from a source Statistics lists, each reward was
  counted once, a refused action changed nothing, and the save opens as the same game.
- **Simulated players** play for weeks the way people do, from three one-minute looks a day to two
  hours. The pacing tests fail if a miner, a prestige or an offline milestone comes too early or too
  late.
- **The report** shows, day by day, what a player mined, where it came from, and when each miner,
  upgrade, perk, prestige and offline milestone arrived. `REPORT_DIFFICULTY` and `REPORT_SEED`
  change the game.

The kit uses no Apple frameworks, so all of this runs on Linux too. On GitHub:

| Workflow | Runs | Does |
|---|---|---|
| `kit-tests.yml` | every push | the quick tests |
| `balance.yml` | when a rule, price or reward changes, and on Mondays | the simulations, and a report for each kind of player |
| `app-check.yml` | every push | builds the app with Xcode, for testing and for release, opens every tab in a simulator and keeps the screenshots |

Debug builds add Testing Tools at the bottom of Settings (coins, tokens, miners, prestiges, a new
day, every look); it's compiled out of Release builds.
