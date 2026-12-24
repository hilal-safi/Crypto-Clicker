import Foundation

/// How to play a mini-game: what the help sheet, the first-time intro and the pause card show.
/// The numbers come from the engines' own constants, so the help never drifts from the rules.
public struct MiniGameGuide: Sendable {
    /// A special piece, power-up or hazard, shown with a picture.
    public struct Item: Sendable, Identifiable {
        /// Names the picture: the app draws the real piece for ids it knows ("swap.rocket"), and
        /// falls back to `symbol`.
        public let id: String
        /// An SF Symbol name.
        public let symbol: String
        public let name: String
        public let detail: String
    }

    /// What the game is about, in a sentence or two.
    public let objective: String
    public let controls: [String]
    public let scoring: [String]
    /// Special pieces, power-ups and hazards.
    public let items: [Item]
    /// How a game (or a round) ends.
    public let ending: String
    /// Two or three tips.
    public let tips: [String]
    /// The controls in a few words, for under the board.
    public let controlHint: String
}

extension MiniGame {
    /// How to play the game: its goal, controls, scoring, pieces, ending and tips.
    public var guide: MiniGameGuide {
        switch self {
        case .blackjack: Self.blackjackGuide
        case .slots: Self.slotsGuide
        case .moon: Self.moonGuide
        case .videoPoker: Self.videoPokerGuide
        case .tetris: Self.tetrisGuide
        case .merge2048: Self.merge2048Guide
        case .snake: Self.snakeGuide
        case .brickBreaker: Self.brickBreakerGuide
        case .bubbleBlaster: Self.bubbleBlasterGuide
        case .pumpDump: Self.pumpDumpGuide
        case .tokenSwap: Self.tokenSwapGuide
        case .invaders: Self.invadersGuide
        }
    }

    /// Bets are tokens; wins also pay coins.
    private static let tokenBets = localized("Winnings come back as tokens, plus a coin bonus that grows with your bet.")
    /// The practice switch at Blackjack, Video Poker and To the Moon.
    private static let practice = localized("Practice uses free chips instead.")

    // MARK: Casino

    private static var blackjackGuide: MiniGameGuide {
        MiniGameGuide(
            objective: localized("Finish closer to 21 than the dealer without going over."),
            controls: [
                localized("Pick a token and a bet, then Deal. ") + practice,
                localized("Hit takes a card and Stand keeps your total. Double doubles the bet for one more card, and Split turns a pair into two hands."),
            ],
            scoring: [
                localized("A win pays your bet back twice; a tie returns it."),
                localized("A natural 21 (an ace and a ten-value card) pays 3 to 2."),
                tokenBets,
            ],
            items: [
                .init(id: "blackjack.dealer", symbol: "person.fill", name: localized("The Classic table"),
                      detail: localized("One deck, and the dealer stands on every 17.")),
                .init(id: "blackjack.tough", symbol: "person.fill.badge.plus", name: localized("The Tough table"),
                      detail: localized("The dealer hits a soft 17 (with an ace as 11). Wins pay \(Int(((Tuning.blackjackToughTableBonus - 1) * 100).rounded()))% more coin bonus.")),
                .init(id: "blackjack.ace", symbol: "suit.spade.fill", name: localized("Aces"),
                      detail: localized("Count as 11, or as 1 when 11 would go over 21. Split aces get one card each.")),
                .init(id: "blackjack.insurance", symbol: "shield.fill", name: localized("Insurance"),
                      detail: localized("Costs half your bet and pays 2 to 1 if the dealer has blackjack. Rarely worth it.")),
                .init(id: "blackjack.coach", symbol: "lightbulb.fill", name: localized("The coach"),
                      detail: localized("Outlines the best move over time. Turn it on in Table options.")),
            ],
            ending: localized("A round ends when the dealer has played."),
            tips: [
                localized("Stand on 17 or more; hit 11 or less."),
                localized("Double on 10 or 11 when the dealer shows a lower card."),
                localized("Always split aces and eights."),
            ],
            controlHint: localized("Hit · Stand · Double · Split · Insurance"))
    }

    private static var slotsGuide: MiniGameGuide {
        let threes = TokenID.allCases.filter(SlotMachine.strip.contains)
            .sorted { SlotMachine.threeOfAKind($0) < SlotMachine.threeOfAKind($1) }
            .map { "\($0.ticker) \(SlotMachine.threeOfAKind($0))×" }.joined(separator: ", ")
        let rtp = Int((SlotMachine.returnToPlayer * 100).rounded())
        return MiniGameGuide(
            objective: localized("Line up matching tokens on the reels."),
            controls: [
                localized("Pick a machine, a token and a bet, then Spin."),
                localized("On the video machine, a spin bets on all \(VideoSlots.paylines.count) lines."),
            ],
            scoring: [
                localized("Three of a kind pays \(threes)."),
                localized("Two Bitcoins pay \(SlotMachine.twoBitcoins)×, a pair on the first two reels \(SlotMachine.pairOnFirstTwo)×, and one Bitcoin returns your bet."),
                tokenBets,
            ],
            items: [
                .init(id: "slots.bitcoin", symbol: "bitcoinsign.circle.fill", name: localized("Bitcoin"),
                      detail: localized("The rarest symbol. Three pay the \(SlotMachine.jackpot)× jackpot.")),
                .init(id: "slots.free", symbol: "gift.fill", name: localized("Free spins"),
                      detail: localized("A Cardano, a Solana and an Ethereum on the line win \(SlotMachine.freeSpinsAwarded) free spins at the same bet.")),
                .init(id: "slots.video", symbol: "square.grid.3x3.fill", name: localized("Video machine"),
                      detail: localized("Three or more in a row from the left pay, on five lines. Three Bitcoins anywhere win free spins.")),
                .init(id: "slots.collection", symbol: "bitcoinsign.square.fill", name: localized("Bitcoin collection"),
                      detail: localized("Every \(SlotMachine.bitcoinsPerPrize) Bitcoins on the line (the middle reel on the video machine) pay a coin prize.")),
            ],
            ending: localized("A spin is settled when the reels stop."),
            tips: [
                localized("The machine returns about \(rtp)% of the tokens bet over time. Every spin is independent."),
                localized("Bet in a token you can spare."),
            ],
            controlHint: localized("Spin"))
    }

    private static var moonGuide: MiniGameGuide {
        let rtp = Int((MoonFlight.returnToPlayer * 100).rounded())
        return MiniGameGuide(
            objective: localized("Ride the multiplier up and cash out before the market crashes."),
            controls: [
                localized("Pick a rocket, a token and a bet, then Launch. ") + practice,
                localized("Tap Cash Out to take your bet times the multiplier."),
            ],
            scoring: [
                localized("The multiplier starts at 1.00× and doubles every \(Int(MoonFlight.doublingTime)) seconds."),
                localized("A crash loses the bet."),
                tokenBets,
            ],
            items: [
                .init(id: "moon.fivefold", symbol: "flame.fill", name: localized("5× Rocket"),
                      detail: localized("Climbs faster and crashes more often. It returns \(Int((MoonRocket.fivefold.returnToPlayer * 100).rounded()))% on average, and cash-outs pay \(Int(((Tuning.moonFivefoldBonus - 1) * 100).rounded()))% more coins.")),
                .init(id: "moon.auto", symbol: "target", name: localized("Automatic cash-out"),
                      detail: localized("Cashes out by itself at your target.")),
                .init(id: "moon.crash", symbol: "chart.line.downtrend.xyaxis", name: localized("The crash"),
                      detail: localized("Set at launch. Some flights crash at 1.00×, before you can cash out.")),
            ],
            ending: localized("A flight ends when you cash out or it crashes. Leaving cashes out."),
            tips: [
                localized("Every target on the 2× rocket returns \(rtp)% on average."),
                localized("Low targets win often and small; high ones rarely and big."),
            ],
            controlHint: localized("Launch · Cash Out"))
    }

    private static var videoPokerGuide: MiniGameGuide {
        let table = PokerHand.paying.map { "\($0.name) \($0.payout)" }.joined(separator: ", ")
        return MiniGameGuide(
            objective: localized("Make the best five-card poker hand, swapping cards once."),
            controls: [
                localized("Pick a token and a bet, then Deal. ") + practice,
                localized("Tap cards to HODL them, then Draw to replace the rest. Hint HODLs what a strong player would."),
            ],
            scoring: [
                localized("Pays per token bet: \(table)."),
                localized("Two pair or better also pays coins."),
            ],
            items: [
                .init(id: "poker.jacks", symbol: "crown.fill", name: localized("Jacks or Better"),
                      detail: localized("The smallest win: a pair of jacks, queens, kings or aces returns your bet.")),
            ],
            ending: localized("A hand ends after the draw. A dealt hand waits if you leave."),
            tips: [
                localized("Keep any paying hand, but break up a flush or straight for four cards to a royal flush."),
                localized("A low pair is worth more than unpaired high cards."),
                localized("Played well, the table returns about 97%."),
            ],
            controlHint: localized("Tap cards to HODL · Draw"))
    }

    // MARK: Arcade

    private static var tetrisGuide: MiniGameGuide {
        typealias Game = TetrisGame
        return MiniGameGuide(
            objective: localized("Stack the falling coin blocks into full rows to mine them."),
            controls: [
                localized("Buttons beside the well move, rotate, drop and hold the piece."),
                localized("Or on the well: tap to rotate, drag to move, swipe down to drop and up to hold."),
            ],
            scoring: [
                localized("One to four rows at once score 100, 300, 500 or 800, times the level."),
                localized("A gas row pays a fee of \(Game.gasFee) on top, times the level."),
                localized("Clears one after another build a combo: \(Game.comboPoints) × the combo × the level."),
                localized("Every 10 rows is a level, and pieces fall faster."),
            ],
            items: [
                .init(id: "tetris.ghost", symbol: "circle.dotted", name: localized("Pending marker"),
                      detail: localized("The dots show where the piece will land.")),
                .init(id: "tetris.gas", symbol: "fuelpump.fill", name: localized("Gas spikes"),
                      detail: localized("In Endless, every \(Game.gasSpikeEvery) pieces gas pushes the stack up a row. Fill its gap to clear it.")),
                .init(id: "tetris.hold", symbol: "tray.and.arrow.down", name: localized("Hold"),
                      detail: localized("Sets the piece aside, or swaps it with the one held. Once per piece.")),
                .init(id: "tetris.next", symbol: "square.stack", name: localized("Next piece"),
                      detail: localized("Every seven pieces include each shape once.")),
            ],
            ending: localized("The game ends when the stack reaches the top. Block Rush ends after \(Game.sprintLines) rows."),
            tips: [
                localized("Keep one column open: gas rows leave their gap under it."),
                localized("Hold a long piece to clear four rows at once."),
            ],
            controlHint: localized("Tap rotate · Drag move · Swipe ↓ drop, ↑ hold"))
    }

    private static var merge2048Guide: MiniGameGuide {
        typealias Game = Merge2048Game
        let stars = Game.dailyStarScores.map { CoinFormat.grouped($0) }
        func miner(_ value: Int) -> String { "\(Game.miner(for: value).name) (\(CoinFormat.grouped(value)))" }
        let ladder = (1...11).map { 1 << $0 }.map(miner).joined(separator: ", ")
        return MiniGameGuide(
            objective: localized("Slide miners together to upgrade them, up to the Lunar Base (2,048) and beyond."),
            controls: [
                localized("Swipe to slide every miner that way."),
                localized("Undo takes back your last slide, \(Game.undosPerGame) times a game."),
            ],
            scoring: [
                localized("Two equal miners merge into the next one up, and their sum is added to your score."),
                localized("The Lunar Base pays \(Int((Tuning.merge2048WinSeconds / 60).rounded())) minutes of income, and you can keep going."),
                localized("The Daily Puzzle has \(Game.dailyMoves) moves, with stars at \(stars[0]), \(stars[1]) and \(stars[2]) points. Each star pays coins once a day."),
            ],
            items: [
                .init(id: "2048.new", symbol: "plus.square", name: localized("New miners"),
                      detail: localized("After every slide a Chromebook (2) appears, or now and then a Desktop (4).")),
                .init(id: "2048.ladder", symbol: "arrow.up.forward.square", name: localized("The ladder"),
                      detail: ladder + localized(", then on up to the Infinity Engine.")),
            ],
            ending: localized("The game ends when no slide can change the board, the Daily Puzzle's moves run out, or you tap End Game."),
            tips: [
                localized("Keep your best miner in a corner and build along one edge."),
                localized("Avoid the direction that pulls it out of its corner."),
            ],
            controlHint: localized("Swipe to slide"))
    }

    private static var snakeGuide: MiniGameGuide {
        typealias PowerUp = SnakeGame.PowerUp
        func seconds(_ powerUp: PowerUp) -> Int { Int(powerUp.duration ?? 0) }
        let arenas = [SnakeGame.Arena.pillars, .rooms, .cross].map { $0.name }
        return MiniGameGuide(
            objective: localized("Steer the chain to mine coins. Every coin adds a block."),
            controls: [localized("Swipe anywhere to turn. Quick swipes queue up two turns.")],
            scoring: [
                localized("Every coin is worth \(SnakeGame.pointsPerCoin) points. The chain speeds up as it grows."),
                localized("Every \(SnakeGame.coinsPerPowerUp) coins a power-up appears for \(Int(SnakeGame.powerUpLifetime)) seconds."),
            ],
            items: [
                .init(id: "snake.speedBoost", symbol: "bolt.fill", name: PowerUp.speedBoost.name,
                      detail: localized("\(seconds(.speedBoost)) seconds faster, and every coin counts double.")),
                .init(id: "snake.slowMotion", symbol: "snowflake", name: PowerUp.slowMotion.name,
                      detail: localized("\(seconds(.slowMotion)) seconds slower, for tight spots.")),
                .init(id: "snake.shield", symbol: "lock.shield.fill", name: PowerUp.shield.name,
                      detail: localized("Saves you from one crash. You can carry one at a time.")),
                .init(id: "snake.magnet", symbol: "dot.radiowaves.left.and.right", name: PowerUp.magnet.name,
                      detail: localized("For \(seconds(.magnet)) seconds, nearby coins drop straight into the chain.")),
                .init(id: "snake.walls", symbol: "square.grid.3x3.middle.filled", name: localized("Arenas"),
                      detail: localized("\(arenas.dropLast().joined(separator: ", ")) and \(arenas.last ?? "") add walls to steer around.")),
            ],
            ending: localized("The game ends when the chain hits a wall or itself, or when Coin Rush's minute is up."),
            tips: [
                localized("Stay near the middle early, and keep the edges for a long chain."),
                localized("Save a Hardware Wallet for when the chain is long."),
            ],
            controlHint: localized("Swipe to steer"))
    }

    private static var brickBreakerGuide: MiniGameGuide {
        typealias PowerUp = BrickBreakerGame.PowerUp
        func seconds(_ powerUp: PowerUp) -> Int { Int(powerUp.duration ?? 0) }
        return MiniGameGuide(
            objective: localized("Bounce the coin ball off your paddle to smash every block. The whale comes every \(BrickBreakerGame.bossEvery)th level."),
            controls: [localized("Drag to move the paddle, and lift your finger to launch the ball.")],
            scoring: [
                localized("Each hit on a block scores 10 points, a cleared level 100 times the level, and the whale 500 more."),
            ],
            items: [
                .init(id: "brick.armored", symbol: "square.fill.on.square.fill", name: localized("Cold storage blocks"),
                      detail: localized("Take two hits or more. The steel bands show how many are left.")),
                .init(id: "brick.explosive", symbol: "chart.line.downtrend.xyaxis", name: localized("Liquidation blocks"),
                      detail: localized("Take every block around them when they go.")),
                .init(id: "brick.bonus", symbol: "gift.fill", name: localized("Airdrop blocks"),
                      detail: localized("Drop a power-up: catch it with the paddle.")),
                .init(id: "brick.multiBall", symbol: "arrow.triangle.branch", name: PowerUp.multiBall.name,
                      detail: localized("Every ball forks into three.")),
                .init(id: "brick.wide", symbol: "drop.fill", name: PowerUp.widePaddle.name,
                      detail: localized("A wider paddle for \(seconds(.widePaddle)) seconds.")),
                .init(id: "brick.slow", symbol: "gauge.with.dots.needle.33percent", name: PowerUp.slowBall.name,
                      detail: localized("The ball slows down for \(seconds(.slowBall)) seconds.")),
                .init(id: "brick.laser", symbol: "bolt.fill", name: PowerUp.laser.name,
                      detail: localized("The paddle fires bolts for \(seconds(.laser)) seconds.")),
                .init(id: "brick.boss", symbol: "fish.fill", name: localized("The whale"),
                      detail: localized("Has a health bar. Its dumps shrink your paddle for a few seconds.")),
            ],
            ending: localized("You have \(BrickBreakerGame.startingLives) lives, and lose one when the last ball falls."),
            tips: [
                localized("Catch the ball near the paddle's edge to aim it into gaps."),
                localized("Aim for liquidation blocks in the thick of a wall."),
            ],
            controlHint: localized("Drag paddle · Lift to launch"))
    }

    private static var bubbleBlasterGuide: MiniGameGuide {
        typealias Game = BubbleShooterGame
        let every = Game.streakPerSpecial
        let rainbow = Game.Special.rainbow.name, bomb = Game.Special.bomb.name
        return MiniGameGuide(
            objective: localized("Pop three or more bubbles of a kind, and clear the market to start the next wave."),
            controls: [
                localized("Drag to aim and lift to fire. A ring marks where the bubble will stick."),
                localized("Tap the loaded bubble or the next one to swap them."),
            ],
            scoring: [
                localized("Popped bubbles score \(Game.pointsPerPop) each; ones left hanging fall for \(Game.pointsPerDrop) each."),
                localized("Pops in a row score 10% more each time, up to double."),
                localized("Every \(every) pops in a row earn a special bubble."),
                localized("Clearing the field scores \(Game.wavePoints) times the wave."),
            ],
            items: [
                .init(id: "bubble.row", symbol: "arrow.down.to.line", name: localized("New rows"),
                      detail: localized("Every \(Game.missesPerRow) shots that pop nothing push a new row down, and sooner from wave 3.")),
                .init(id: "bubble.flash", symbol: "bolt.fill", name: localized("Flash Market"),
                      detail: localized("\(Int(Game.flashLength / 60)) minutes, with a new row every \(Int(Game.flashRowEvery)) seconds. Points pay \(Int((Tuning.bubbleFlashPay * 100).rounded()))% each.")),
                .init(id: "bubble.rainbow", symbol: "dollarsign.circle.fill", name: rainbow,
                      detail: localized("Becomes whichever kind makes the biggest group.")),
                .init(id: "bubble.bomb", symbol: "chart.line.downtrend.xyaxis", name: bomb,
                      detail: localized("Wipes out every bubble within two of where it lands.")),
                .init(id: "bubble.bonus", symbol: "star.circle.fill", name: localized("Blue chip"),
                      detail: localized("Pays \(Game.bonusPoints) extra however it's cleared.")),
            ],
            ending: localized("The game ends when a bubble sinks to the crash line, or when Flash Market's time runs out."),
            tips: [
                localized("Pop the bubbles holding up big clusters: falling ones pay double."),
                localized("Swap to a bubble that can pop to keep the streak alive."),
            ],
            controlHint: localized("Drag to aim · Lift to fire · Tap to swap"))
    }

    private static var invadersGuide: MiniGameGuide {
        typealias Game = InvadersGame
        typealias PowerUp = Game.PowerUp
        let kinds = Game.InvaderKind.self
        return MiniGameGuide(
            objective: localized("Shoot down every scam token before the formation lands. The Bear comes every \(Game.bossEvery)th wave."),
            controls: [
                localized("Drag to move your ship. It fires while your finger is down."),
                localized("Only two volleys can be in the air at once, so hits let you fire sooner."),
            ],
            scoring: [
                localized("Hits in a row score 10% more each time, up to double."),
                localized("Clearing a wave scores 100 times the wave, and 50 times more if you didn't lose a ship."),
            ],
            items: [
                .init(id: "invaders.memeCoin", symbol: "bitcoinsign.circle.fill", name: localized("Meme coins"),
                      detail: localized("\(kinds.memeCoin.points) points each.")),
                .init(id: "invaders.pumpBot", symbol: "arrow.up.circle.fill", name: localized("Pump bots"),
                      detail: localized("\(kinds.pumpBot.points) points each.")),
                .init(id: "invaders.rugPuller", symbol: "exclamationmark.triangle.fill", name: localized("Rug pullers"),
                      detail: localized("\(kinds.rugPuller.points) points each.")),
                .init(id: "invaders.golden", symbol: "star.circle.fill", name: localized("Golden tokens"),
                      detail: localized("Worth double, and drop a power-up.")),
                .init(id: "invaders.whale", symbol: "fish.fill", name: localized("Whale"),
                      detail: localized("Swims across the top: worth 50 to 300 points and a power-up.")),
                .init(id: "invaders.firewall", symbol: "server.rack", name: localized("Server racks"),
                      detail: localized("Stop shots, yours and theirs, and wear down with every hit.")),
                .init(id: "invaders.rapidFire", symbol: "bolt.fill", name: PowerUp.rapidFire.name,
                      detail: localized("Fires twice as fast for \(Int(PowerUp.rapidFire.duration ?? 0)) seconds.")),
                .init(id: "invaders.spreadShot", symbol: "arrow.up.left.and.arrow.down.right", name: PowerUp.spreadShot.name,
                      detail: localized("Three shots fan out from every volley for \(Int(PowerUp.spreadShot.duration ?? 0)) seconds.")),
                .init(id: "invaders.laser", symbol: "line.diagonal", name: PowerUp.laser.name,
                      detail: localized("Shots burn through every invader in their path for \(Int(PowerUp.laser.duration ?? 0)) seconds.")),
                .init(id: "invaders.shield", symbol: "shield.fill", name: PowerUp.shield.name,
                      detail: localized("Mends your ship, or takes one more hit if it's whole.")),
                .init(id: "invaders.boss", symbol: "exclamationmark.octagon.fill", name: localized("The Bear"),
                      detail: localized("Has a health bar and fires three shots at a time. Beating it gives back a lost ship.")),
            ],
            ending: localized("You have \(Game.startingLives) ships. The game ends with the last one, or when an invader reaches your line."),
            tips: [
                localized("Thin out the edge columns: a narrow formation takes longer to come down."),
                localized("Lift your finger under a server rack: your own shots wear it down too."),
            ],
            controlHint: localized("Drag to move · Hold to fire"))
    }

    private static var pumpDumpGuide: MiniGameGuide {
        let golden = PumpDumpGame.goldenPoints / PumpDumpGame.coinPoints
        return MiniGameGuide(
            objective: localized("Tap coins as they list and reach each round's goal."),
            controls: [localized("Tap a coin before it's delisted.")],
            scoring: [
                localized("A coin scores \(PumpDumpGame.coinPoints). Hits in a row build a combo up to ×\(Int(PumpDumpGame.maxComboMultiplier))."),
                localized("Rounds last \(Int(PumpDumpGame.roundLength)) seconds, each quicker and with more scams."),
                localized("Every round has a bonus objective worth extra points."),
            ],
            items: [
                .init(id: "pump.golden", symbol: "star.circle.fill", name: localized("Golden coin"),
                      detail: localized("Worth \(golden) coins, but drops back sooner.")),
                .init(id: "pump.scam", symbol: "xmark.octagon.fill", name: localized("Scam token"),
                      detail: localized("Costs \(PumpDumpGame.scamPenalty) points and ends your combo.")),
                .init(id: "pump.rug", symbol: "exclamationmark.triangle.fill", name: localized("Rug pull"),
                      detail: localized("Has a red rim. It shakes, then turns into a scam: tap it early or leave it.")),
            ],
            ending: localized("A run ends when a round finishes short of its goal."),
            tips: [
                localized("Tapping an empty slot or missing a coin also ends your combo."),
                localized("A rug pull tapped before it shakes is a normal coin."),
            ],
            controlHint: localized("Tap coins · Avoid scams and shaking coins"))
    }

    private static var tokenSwapGuide: MiniGameGuide {
        MiniGameGuide(
            objective: localized("Swap neighboring tokens to line up three or more of a kind."),
            controls: [
                localized("Drag a token onto a neighbor, or tap one and then the other."),
                localized("Swap a special with any neighbor to set it off, or two together to combine them."),
            ],
            scoring: [
                localized("Each token scores \(TokenSwapGame.pointsPerToken), and more in each falling wave: double, then triple."),
                localized("In levels, each move left over adds \(TokenSwapGame.pointsPerMoveLeft) points, and each star pays coins once."),
            ],
            items: [
                .init(id: "swap.propeller", symbol: "fanblades.fill", name: localized("Propeller"),
                      detail: localized("From a 2×2 square. Clears beside it, then flies to what you need.")),
                .init(id: "swap.rocket", symbol: "arrow.left.and.right", name: localized("Rocket"),
                      detail: localized("From four in a row. Clears its row or column.")),
                .init(id: "swap.bomb", symbol: "flame.fill", name: localized("Bomb"),
                      detail: localized("From five in an L or T. Clears the 5×5 square around it.")),
                .init(id: "swap.colorClear", symbol: "sparkles", name: localized("Color Clear"),
                      detail: localized("From five in a row. Swap it with a token to clear that whole color.")),
                .init(id: "swap.combo", symbol: "plus.circle.fill", name: localized("Combinations"),
                      detail: localized("Two Rockets clear a row and a column, two Bombs a 7×7 square, and two Color Clears the board.")),
                .init(id: "swap.ice", symbol: "snowflake", name: localized("Ice"),
                      detail: localized("Can't move or match. Match beside it to crack it; thick ice takes two hits.")),
                .init(id: "swap.chain", symbol: "link", name: localized("Chain"),
                      detail: localized("Can't be swapped and doesn't fall. Match it to break the chain.")),
                .init(id: "swap.crate", symbol: "shippingbox.fill", name: localized("Crate"),
                      detail: localized("Match beside it to break it. Some take two or three hits.")),
                .init(id: "swap.gold", symbol: "rectangle.fill", name: localized("Gold bar"),
                      detail: localized("Clear the tokens under it to bring it down to the bottom row.")),
            ],
            ending: localized("Classic ends after \(Int(TokenSwapGame.roundLength)) seconds. A level ends when its goals are reached or the moves run out."),
            tips: [
                localized("Match low on the board for more falling waves."),
                localized("Save specials to combine them."),
                localized("Hold still for a few seconds to see a hint."),
            ],
            controlHint: localized("Drag or tap to swap"))
    }
}
