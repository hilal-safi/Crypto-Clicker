import Foundation

/// Lifetime statistics. Nothing here is reset by a prestige except `runCoins`.
public struct Stats: Codable, Equatable, Sendable {
    /// Every coin ever earned, across all runs. Drives prestige points.
    public internal(set) var lifetimeCoins: Double = 0
    /// Coins earned since the last prestige. Reveals upgrades.
    public internal(set) var runCoins: Double = 0
    public internal(set) var spent: Double = 0
    public internal(set) var peakIncome: Double = 0

    public internal(set) var taps = 0
    public internal(set) var bestTap: Double = 0
    /// Longest run of quick taps.
    public internal(set) var bestCombo = 0

    public internal(set) var lifetimeSteps = 0
    /// Steps paid for (the day after they were walked); `lifetimeSteps` counts them as they're walked.
    public internal(set) var stepsPaid = 0
    public internal(set) var bestDaySteps = 0
    /// The most steps counted in one week (Monday to Sunday), from version 2.
    public internal(set) var bestWeekSteps = 0

    public internal(set) var maxOwned: [MinerID: Int] = [:]
    public internal(set) var maxTotalMiners = 0
    public internal(set) var maxUpgrades = 0
    /// Miner units bought over all time.
    public internal(set) var minersBought = 0
    /// Power-up levels bought (Offline Mining aside).
    public internal(set) var powerUpLevelsBought = 0
    /// Miner Mk upgrades bought over all time.
    public internal(set) var minerUpgradesBought = 0

    public internal(set) var blackjackHands = 0
    public internal(set) var blackjackWins = 0
    public internal(set) var blackjackNaturals = 0
    /// Hands won in a row right now (a push doesn't end the streak).
    public internal(set) var blackjackStreak = 0
    public internal(set) var blackjackBestStreak = 0
    /// The most a round has won, in coins: tokens at list price plus the coin bonus.
    public internal(set) var blackjackBiggestWin: Double = 0
    /// Tokens bet and paid at Blackjack, valued in coins at list price (from version 2).
    public internal(set) var blackjackWagered: Double = 0
    public internal(set) var blackjackPaidOut: Double = 0
    public internal(set) var tetrisGames = 0
    public internal(set) var tetrisLines = 0
    public internal(set) var tetrisBestScore = 0
    public internal(set) var tetrisBestLevel = 0
    /// The most line clears in a row.
    public internal(set) var tetrisBestCombo = 0
    /// Four lines at once.
    public internal(set) var tetrisTetrises = 0
    /// Sprints finished, and the fastest, in seconds (0 until one is finished).
    public internal(set) var tetrisSprints = 0
    public internal(set) var tetrisBestSprint: Double = 0
    public internal(set) var slotsSpins = 0
    public internal(set) var slotsWins = 0
    public internal(set) var slotsJackpots = 0
    /// Tokens bet and paid at Crypto Slots, valued in coins at list price.
    public internal(set) var slotsWagered: Double = 0
    public internal(set) var slotsPaidOut: Double = 0
    /// The biggest win, as a multiple of the bet.
    public internal(set) var slotsBestMultiple = 0
    /// The most a spin has won, in coins: profit in tokens at list price plus the coin bonus.
    public internal(set) var slotsBiggestWin: Double = 0
    /// Free spins won (triggers), free spins played, and Bitcoins collected on the line.
    public internal(set) var slotsFreeSpinRounds = 0
    public internal(set) var slotsFreeSpinsPlayed = 0
    public internal(set) var slotsBitcoins = 0
    public internal(set) var snakeGames = 0
    public internal(set) var snakeBestScore = 0
    public internal(set) var snakeCoinsEaten = 0
    public internal(set) var snakeLongest = 0
    /// The most coins eaten in one game, and the longest game, in seconds.
    public internal(set) var snakeBestCoins = 0
    public internal(set) var snakeLongestTime: Double = 0
    public internal(set) var snakePowerUps = 0
    /// Coin Rush keeps its own best score (Classic's is `snakeBestScore`).
    public internal(set) var snakeRushBestScore = 0
    public internal(set) var snakeRushes = 0
    public internal(set) var brickBreakerGames = 0
    public internal(set) var brickBreakerBestScore = 0
    public internal(set) var bricksBroken = 0
    public internal(set) var brickBreakerBestLevel = 0
    /// The furthest level reached in the classic walls: the levels a game can start at. Random walls
    /// don't count toward it.
    public internal(set) var brickBreakerClassicBestLevel = 0
    /// Levels cleared over all games, bosses beaten and power-ups caught.
    public internal(set) var brickBreakerLevelsCleared = 0
    public internal(set) var brickBreakerBosses = 0
    public internal(set) var brickBreakerPowerUps = 0
    /// The most levels cleared in a row without losing a life.
    public internal(set) var brickBreakerBestStreak = 0
    public internal(set) var bubbleGames = 0
    public internal(set) var bubbleBestScore = 0
    public internal(set) var bubblesPopped = 0
    /// Most bubbles cleared by one shot.
    public internal(set) var bubbleBestShot = 0
    /// The furthest wave reached, the longest streak of popping shots, and gold bonus bubbles cleared.
    public internal(set) var bubbleBestWave = 0
    public internal(set) var bubbleBestStreak = 0
    public internal(set) var bubbleBonuses = 0
    /// Flash Market: the best score and games played (they count toward the totals above too).
    public internal(set) var bubbleFlashBestScore = 0
    public internal(set) var bubbleFlashes = 0
    public internal(set) var merge2048Games = 0
    public internal(set) var merge2048BestScore = 0
    public internal(set) var merge2048BestTile = 0
    /// Points scored in 2048 over all games.
    public internal(set) var merge2048Points = 0
    /// 2048 tile goals reached over all games (a game that makes a 512 reaches three: 128, 256 and 512).
    public internal(set) var merge2048Goals = 0
    public internal(set) var moonFlights = 0
    public internal(set) var moonCashOuts = 0
    public internal(set) var moonBestMultiplier: Double = 0
    /// Tokens bet and paid at To the Moon, valued in coins at list price.
    public internal(set) var moonWagered: Double = 0
    public internal(set) var moonPaidOut: Double = 0
    /// The most a flight has won, in coins: profit in tokens at list price plus the coin bonus.
    public internal(set) var moonBiggestWin: Double = 0
    public internal(set) var pumpDumpGames = 0
    public internal(set) var pumpDumpBestScore = 0
    public internal(set) var pumpDumpCoinsHit = 0
    public internal(set) var pumpDumpScamsHit = 0
    public internal(set) var pumpDumpBestCombo = 0
    /// Token Swap levels played to the end, won or lost.
    public internal(set) var tokenSwapLevelsPlayed = 0
    /// Token Swap levels won, replays included (the quests count these).
    public internal(set) var tokenSwapLevelWins = 0
    /// Random Token Swap levels finished, and won.
    public internal(set) var tokenSwapRandomPlayed = 0
    public internal(set) var tokenSwapRandomWins = 0
    /// The furthest round a Pump and Dump run has reached.
    public internal(set) var pumpDumpBestRound = 0
    /// Pump and Dump rounds cleared over all runs.
    public internal(set) var pumpDumpRoundsCleared = 0
    /// The best Pump and Dump score on each board, by its side ("3", "4", "5"). Saves from before
    /// the bigger boards have none: their best (`pumpDumpBestScore`) was on the 3×3.
    public internal(set) var pumpDumpBoardBests: [String: Int] = [:]
    public internal(set) var pokerHands = 0
    /// Hands that paid (a pair of jacks or better).
    public internal(set) var pokerWins = 0
    /// Tokens bet and paid at Video Poker, valued in coins at list price.
    public internal(set) var pokerWagered: Double = 0
    public internal(set) var pokerPaidOut: Double = 0
    /// The best hand made, as a `PokerHand` raw value (0 before any).
    public internal(set) var pokerBestHand = 0
    public internal(set) var pokerRoyals = 0
    /// The most a hand has won, in coins: profit in tokens at list price plus the coin bonus.
    public internal(set) var pokerBiggestWin: Double = 0
    /// Classic Token Swap rounds, and the best Classic score.
    public internal(set) var tokenSwapGames = 0
    public internal(set) var tokenSwapBestScore = 0
    public internal(set) var invadersGames = 0
    public internal(set) var invadersBestScore = 0
    public internal(set) var invadersBestWave = 0
    /// The furthest wave reached in the classic formations: the waves a game can start at. Random
    /// waves don't count toward it.
    public internal(set) var invadersClassicBestWave = 0
    /// Invaders shot down, in every game.
    public internal(set) var invadersDestroyed = 0
    /// The most waves cleared in one game on Hard, and the most Hash Smash levels (from version 2).
    public internal(set) var invadersHardWaves = 0
    public internal(set) var brickBreakerHardLevels = 0
    public internal(set) var invadersWhales = 0
    public internal(set) var invadersBosses = 0
    public internal(set) var invadersPowerUps = 0
    /// The most hits in a row in one game.
    public internal(set) var invadersBestStreak = 0
    /// Volleys fired, and those that hit something, for accuracy.
    public internal(set) var invadersVolleys = 0
    public internal(set) var invadersVolleysHit = 0

    /// Tokens matched in Token Swap over every mode.
    public internal(set) var tokenSwapTokens = 0
    /// The most waves one swap set off, in any mode.
    public internal(set) var tokenSwapBestChain = 0
    /// Specials set off in any mode (saved under the name it had when there was only the Blast).
    public internal(set) var tokenSwapBlasts = 0

    public internal(set) var tokensBought: [TokenID: Int] = [:]
    /// Coins paid for tokens on the market, by token, and the tokens they bought: purchases from
    /// version 2 on, when prices began to be kept (for the average price paid).
    public internal(set) var coinsSpentOnTokens: [TokenID: Double] = [:]
    public internal(set) var tokensBoughtWithPrice: [TokenID: Int] = [:]
    public internal(set) var tokensSold = 0
    /// Coins received for tokens sold on the market.
    public internal(set) var coinsFromSales: Double = 0
    /// Sales for more than their share of what was paid for the tokens (after the fee); what every
    /// sale made or lost against that, in all; and the most one sale made (from version 2).
    public internal(set) var profitableSales = 0
    public internal(set) var tradingProfit: Double = 0
    public internal(set) var bestSaleProfit: Double = 0
    public internal(set) var airdrops = 0
    public internal(set) var whaleAirdrops = 0
    /// Airdrops that went away before they were caught (counted from version 33 on).
    public internal(set) var airdropsMissed = 0
    public internal(set) var bullRuns = 0
    /// The most coins one airdrop has paid.
    public internal(set) var bestAirdrop: Double = 0
    public internal(set) var prestiges = 0
    /// The most prestige points one run has earned, and the runs finished within
    /// `Tuning.quickRunDuration` (both from version 2).
    public internal(set) var bestRunPoints = 0
    public internal(set) var quickRuns = 0
    public internal(set) var questsCompleted = 0
    public internal(set) var longestStreak = 0
    /// Daily challenges completed.
    public internal(set) var challengesCompleted = 0

    public internal(set) var earnedFromTaps: Double = 0
    public internal(set) var earnedFromIdle: Double = 0
    public internal(set) var earnedOffline: Double = 0
    public internal(set) var earnedFromSteps: Double = 0
    public internal(set) var earnedFromGames: Double = 0
    public internal(set) var earnedFromAirdrops: Double = 0
    /// Daily quests and the daily reward.
    public internal(set) var earnedFromDaily: Double = 0
    /// The starter milestones and the other goals (from before they were counted apart, the starter
    /// milestones are with the daily rewards).
    public internal(set) var earnedFromGoals: Double = 0
    /// Goals and daily rewards by kind: how many were earned, and the coins they paid (both from
    /// version 2).
    public internal(set) var rewardCounts: [RewardKind: Int] = [:]
    public internal(set) var rewardCoins: [RewardKind: Double] = [:]
    /// Coins each mini-game has paid (from version 2).
    public internal(set) var coinsFromGame: [MiniGame: Double] = [:]

    public init() {}

    public var totalTokensBought: Int { tokensBought.values.reduce(0) { $0.addingCount($1) } }
    /// Coins paid for tokens on the market since version 2.
    public var totalCoinsSpentOnTokens: Double { coinsSpentOnTokens.values.reduce(0, +) }

    /// The average price paid for `token` on the market since version 2, over every purchase, or
    /// nil before one is bought. A lifetime figure: what the tokens held now cost is
    /// `GameState.boughtTokens`.
    public func averagePricePaid(_ token: TokenID) -> Double? {
        let count = tokensBoughtWithPrice[token, default: 0]
        return count > 0 ? coinsSpentOnTokens[token, default: 0] / Double(count) : nil
    }

    private enum CodingKeys: String, CodingKey {
        case lifetimeCoins, runCoins, spent, peakIncome, taps, bestTap, bestCombo, lifetimeSteps, bestDaySteps
        case stepsPaid
        case maxOwned, maxTotalMiners, maxUpgrades, minersBought, minerUpgradesBought
        case powerUpLevelsBought
        case blackjackHands, blackjackWins, blackjackNaturals, tetrisGames, tetrisLines, tetrisBestScore
        case tetrisBestLevel, tetrisBestCombo, tetrisTetrises, tetrisSprints, tetrisBestSprint
        case blackjackStreak, blackjackBestStreak, blackjackBiggestWin, slotsWagered, slotsPaidOut, slotsBestMultiple
        case slotsBiggestWin, slotsFreeSpinRounds, slotsFreeSpinsPlayed, slotsBitcoins
        case snakeLongest, brickBreakerBestLevel, bubbleBestShot, bubbleBestWave, bubbleBestStreak, bubbleBonuses
        case brickBreakerLevelsCleared, brickBreakerBosses, brickBreakerPowerUps, brickBreakerBestStreak
        case slotsSpins, slotsWins, slotsJackpots, snakeGames, snakeBestScore, snakeCoinsEaten
        case snakeBestCoins, snakeLongestTime, snakePowerUps, snakeRushBestScore, snakeRushes
        case brickBreakerGames, brickBreakerBestScore, bricksBroken, bubbleGames, bubbleBestScore, bubblesPopped
        case merge2048Games, merge2048BestScore, merge2048BestTile, merge2048Points
        case merge2048Goals
        case moonFlights, moonCashOuts, moonBestMultiplier, moonWagered, moonPaidOut, moonBiggestWin
        case pumpDumpGames, pumpDumpBestScore, pumpDumpCoinsHit, pumpDumpScamsHit, pumpDumpBestCombo, pumpDumpBestRound
        case pumpDumpRoundsCleared, pumpDumpBoardBests, bubbleFlashBestScore, bubbleFlashes
        case tokenSwapLevelsPlayed
        case tokenSwapLevelWins
        case tokenSwapRandomPlayed, tokenSwapRandomWins
        case pokerHands, pokerWins, pokerWagered, pokerPaidOut, pokerBestHand, pokerRoyals, pokerBiggestWin
        case tokenSwapGames, tokenSwapBestScore, tokenSwapTokens, tokenSwapBestChain, tokenSwapBlasts
        case tokensBought, coinsSpentOnTokens, tokensBoughtWithPrice, tokensSold, coinsFromSales, airdrops, whaleAirdrops, questsCompleted, longestStreak
        case profitableSales, tradingProfit, bestSaleProfit, bestWeekSteps, invadersHardWaves, brickBreakerHardLevels
        case airdropsMissed, bullRuns, bestAirdrop
        case invadersGames, invadersBestScore, invadersBestWave, invadersDestroyed, invadersWhales, invadersBosses
        case invadersPowerUps, invadersBestStreak, invadersVolleys, invadersVolleysHit
        case invadersClassicBestWave, brickBreakerClassicBestLevel
        case prestiges = "forksPerformed" // Saved under its old Hard Fork name.
        case bestRunPoints, quickRuns
        case earnedFromTaps, earnedFromIdle, earnedOffline, earnedFromSteps, earnedFromGames, earnedFromAirdrops
        case earnedFromDaily, earnedFromGoals, challengesCompleted
        case rewardCounts, rewardCoins, coinsFromGame, blackjackWagered, blackjackPaidOut
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        lifetimeCoins = c.value(.lifetimeCoins, default: 0)
        runCoins = c.value(.runCoins, default: 0)
        spent = c.value(.spent, default: 0)
        peakIncome = c.value(.peakIncome, default: 0)
        taps = c.value(.taps, default: 0)
        bestTap = c.value(.bestTap, default: 0)
        bestCombo = c.value(.bestCombo, default: 0)
        lifetimeSteps = c.value(.lifetimeSteps, default: 0)
        // Before steps were paid the next day, every step counted was paid at once.
        stepsPaid = c.value(.stepsPaid, default: lifetimeSteps)
        bestDaySteps = c.value(.bestDaySteps, default: 0)
        maxOwned = c.enumKeyed(.maxOwned, as: MinerID.self)
        maxTotalMiners = c.value(.maxTotalMiners, default: 0)
        maxUpgrades = c.value(.maxUpgrades, default: 0)
        minersBought = c.value(.minersBought, default: 0)
        powerUpLevelsBought = c.value(.powerUpLevelsBought, default: 0)
        minerUpgradesBought = c.value(.minerUpgradesBought, default: 0)
        blackjackHands = c.value(.blackjackHands, default: 0)
        blackjackWins = c.value(.blackjackWins, default: 0)
        blackjackNaturals = c.value(.blackjackNaturals, default: 0)
        tetrisGames = c.value(.tetrisGames, default: 0)
        tetrisLines = c.value(.tetrisLines, default: 0)
        tetrisBestScore = c.value(.tetrisBestScore, default: 0)
        tetrisBestLevel = c.value(.tetrisBestLevel, default: 0)
        tetrisBestCombo = c.value(.tetrisBestCombo, default: 0)
        tetrisTetrises = c.value(.tetrisTetrises, default: 0)
        tetrisSprints = c.value(.tetrisSprints, default: 0)
        let sprint: Double = c.value(.tetrisBestSprint, default: 0)
        tetrisBestSprint = sprint.isFinite && sprint > 0 ? sprint : 0
        slotsSpins = c.value(.slotsSpins, default: 0)
        slotsWins = c.value(.slotsWins, default: 0)
        slotsJackpots = c.value(.slotsJackpots, default: 0)
        snakeGames = c.value(.snakeGames, default: 0)
        snakeBestScore = c.value(.snakeBestScore, default: 0)
        snakeCoinsEaten = c.value(.snakeCoinsEaten, default: 0)
        brickBreakerGames = c.value(.brickBreakerGames, default: 0)
        brickBreakerBestScore = c.value(.brickBreakerBestScore, default: 0)
        bricksBroken = c.value(.bricksBroken, default: 0)
        bubbleGames = c.value(.bubbleGames, default: 0)
        bubbleBestScore = c.value(.bubbleBestScore, default: 0)
        bubblesPopped = c.value(.bubblesPopped, default: 0)
        merge2048Games = c.value(.merge2048Games, default: 0)
        merge2048BestScore = c.value(.merge2048BestScore, default: 0)
        merge2048BestTile = c.value(.merge2048BestTile, default: 0)
        merge2048Points = c.value(.merge2048Points, default: 0)
        merge2048Goals = c.value(.merge2048Goals, default: 0)
        tokensBought = c.enumKeyed(.tokensBought, as: TokenID.self)
        coinsSpentOnTokens = c.enumKeyed(.coinsSpentOnTokens, as: TokenID.self)
        tokensBoughtWithPrice = c.enumKeyed(.tokensBoughtWithPrice, as: TokenID.self)
        tokensSold = c.value(.tokensSold, default: 0)
        coinsFromSales = c.value(.coinsFromSales, default: 0)
        profitableSales = max(0, c.value(.profitableSales, default: 0))
        tradingProfit = c.value(.tradingProfit, default: 0)
        bestSaleProfit = max(0, c.value(.bestSaleProfit, default: 0))
        bestWeekSteps = max(0, c.value(.bestWeekSteps, default: 0))
        invadersHardWaves = max(0, c.value(.invadersHardWaves, default: 0))
        brickBreakerHardLevels = max(0, c.value(.brickBreakerHardLevels, default: 0))
        airdrops = c.value(.airdrops, default: 0)
        whaleAirdrops = c.value(.whaleAirdrops, default: 0)
        airdropsMissed = c.value(.airdropsMissed, default: 0)
        invadersGames = c.value(.invadersGames, default: 0)
        invadersBestScore = c.value(.invadersBestScore, default: 0)
        invadersBestWave = c.value(.invadersBestWave, default: 0)
        // Saves from before the classic best was kept apart start it at the overall best, so no wave
        // reached is locked again.
        invadersClassicBestWave = c.value(.invadersClassicBestWave, default: invadersBestWave)
        invadersDestroyed = c.value(.invadersDestroyed, default: 0)
        invadersWhales = c.value(.invadersWhales, default: 0)
        invadersBosses = c.value(.invadersBosses, default: 0)
        invadersPowerUps = c.value(.invadersPowerUps, default: 0)
        invadersBestStreak = c.value(.invadersBestStreak, default: 0)
        invadersVolleys = c.value(.invadersVolleys, default: 0)
        invadersVolleysHit = c.value(.invadersVolleysHit, default: 0)
        bullRuns = c.value(.bullRuns, default: 0)
        bestAirdrop = c.value(.bestAirdrop, default: 0)
        prestiges = c.value(.prestiges, default: 0)
        bestRunPoints = max(0, c.value(.bestRunPoints, default: 0))
        quickRuns = max(0, c.value(.quickRuns, default: 0))
        questsCompleted = c.value(.questsCompleted, default: 0)
        longestStreak = c.value(.longestStreak, default: 0)
        earnedFromTaps = c.value(.earnedFromTaps, default: 0)
        earnedFromIdle = c.value(.earnedFromIdle, default: 0)
        earnedOffline = c.value(.earnedOffline, default: 0)
        earnedFromSteps = c.value(.earnedFromSteps, default: 0)
        earnedFromGames = c.value(.earnedFromGames, default: 0)
        earnedFromAirdrops = c.value(.earnedFromAirdrops, default: 0)
        earnedFromDaily = c.value(.earnedFromDaily, default: 0)
        earnedFromGoals = c.value(.earnedFromGoals, default: 0)
        rewardCounts = c.enumKeyed(.rewardCounts, as: RewardKind.self).mapValues { max(0, $0) }
        rewardCoins = c.enumKeyed(.rewardCoins, as: RewardKind.self)
        coinsFromGame = c.enumKeyed(.coinsFromGame, as: MiniGame.self)
        blackjackWagered = c.value(.blackjackWagered, default: 0)
        blackjackPaidOut = c.value(.blackjackPaidOut, default: 0)
        blackjackStreak = c.value(.blackjackStreak, default: 0)
        blackjackBestStreak = c.value(.blackjackBestStreak, default: 0)
        blackjackBiggestWin = c.value(.blackjackBiggestWin, default: 0)
        slotsWagered = c.value(.slotsWagered, default: 0)
        slotsPaidOut = c.value(.slotsPaidOut, default: 0)
        slotsBestMultiple = c.value(.slotsBestMultiple, default: 0)
        slotsBiggestWin = c.value(.slotsBiggestWin, default: 0)
        slotsFreeSpinRounds = c.value(.slotsFreeSpinRounds, default: 0)
        slotsFreeSpinsPlayed = c.value(.slotsFreeSpinsPlayed, default: 0)
        slotsBitcoins = c.value(.slotsBitcoins, default: 0)
        snakeLongest = c.value(.snakeLongest, default: 0)
        snakeBestCoins = c.value(.snakeBestCoins, default: 0)
        let longest: Double = c.value(.snakeLongestTime, default: 0)
        snakeLongestTime = longest.isFinite && longest > 0 ? longest : 0
        snakePowerUps = c.value(.snakePowerUps, default: 0)
        snakeRushBestScore = c.value(.snakeRushBestScore, default: 0)
        snakeRushes = c.value(.snakeRushes, default: 0)
        brickBreakerBestLevel = c.value(.brickBreakerBestLevel, default: 0)
        brickBreakerClassicBestLevel = c.value(.brickBreakerClassicBestLevel, default: brickBreakerBestLevel)
        brickBreakerLevelsCleared = c.value(.brickBreakerLevelsCleared, default: 0)
        brickBreakerBosses = c.value(.brickBreakerBosses, default: 0)
        brickBreakerPowerUps = c.value(.brickBreakerPowerUps, default: 0)
        brickBreakerBestStreak = c.value(.brickBreakerBestStreak, default: 0)
        bubbleBestShot = c.value(.bubbleBestShot, default: 0)
        bubbleBestWave = c.value(.bubbleBestWave, default: 0)
        bubbleBestStreak = c.value(.bubbleBestStreak, default: 0)
        bubbleBonuses = c.value(.bubbleBonuses, default: 0)
        bubbleFlashBestScore = c.value(.bubbleFlashBestScore, default: 0)
        bubbleFlashes = c.value(.bubbleFlashes, default: 0)
        moonFlights = c.value(.moonFlights, default: 0)
        moonCashOuts = c.value(.moonCashOuts, default: 0)
        moonBestMultiplier = c.value(.moonBestMultiplier, default: 0)
        moonWagered = c.value(.moonWagered, default: 0)
        moonPaidOut = c.value(.moonPaidOut, default: 0)
        moonBiggestWin = c.value(.moonBiggestWin, default: 0)
        pumpDumpGames = c.value(.pumpDumpGames, default: 0)
        pumpDumpBestScore = c.value(.pumpDumpBestScore, default: 0)
        pumpDumpCoinsHit = c.value(.pumpDumpCoinsHit, default: 0)
        pumpDumpScamsHit = c.value(.pumpDumpScamsHit, default: 0)
        pumpDumpBestCombo = c.value(.pumpDumpBestCombo, default: 0)
        pumpDumpBestRound = c.value(.pumpDumpBestRound, default: 0)
        pumpDumpRoundsCleared = c.value(.pumpDumpRoundsCleared, default: 0)
        pumpDumpBoardBests = c.value(.pumpDumpBoardBests, default: [:])
        tokenSwapLevelsPlayed = c.value(.tokenSwapLevelsPlayed, default: 0)
        tokenSwapLevelWins = c.value(.tokenSwapLevelWins, default: 0)
        tokenSwapRandomPlayed = c.value(.tokenSwapRandomPlayed, default: 0)
        tokenSwapRandomWins = c.value(.tokenSwapRandomWins, default: 0)
        pokerHands = c.value(.pokerHands, default: 0)
        pokerWins = c.value(.pokerWins, default: 0)
        pokerWagered = c.value(.pokerWagered, default: 0)
        pokerPaidOut = c.value(.pokerPaidOut, default: 0)
        pokerBestHand = c.value(.pokerBestHand, default: 0)
        pokerRoyals = c.value(.pokerRoyals, default: 0)
        pokerBiggestWin = c.value(.pokerBiggestWin, default: 0)
        tokenSwapGames = c.value(.tokenSwapGames, default: 0)
        tokenSwapBestScore = c.value(.tokenSwapBestScore, default: 0)
        tokenSwapTokens = c.value(.tokenSwapTokens, default: 0)
        tokenSwapBestChain = c.value(.tokenSwapBestChain, default: 0)
        tokenSwapBlasts = c.value(.tokenSwapBlasts, default: 0)
        challengesCompleted = c.value(.challengesCompleted, default: 0)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(lifetimeCoins, forKey: .lifetimeCoins)
        try c.encode(runCoins, forKey: .runCoins)
        try c.encode(spent, forKey: .spent)
        try c.encode(peakIncome, forKey: .peakIncome)
        try c.encode(taps, forKey: .taps)
        try c.encode(bestTap, forKey: .bestTap)
        try c.encode(bestCombo, forKey: .bestCombo)
        try c.encode(lifetimeSteps, forKey: .lifetimeSteps)
        try c.encode(stepsPaid, forKey: .stepsPaid)
        try c.encode(bestDaySteps, forKey: .bestDaySteps)
        try c.encode(maxOwned.stringKeyed, forKey: .maxOwned)
        try c.encode(maxTotalMiners, forKey: .maxTotalMiners)
        try c.encode(maxUpgrades, forKey: .maxUpgrades)
        try c.encode(minersBought, forKey: .minersBought)
        try c.encode(powerUpLevelsBought, forKey: .powerUpLevelsBought)
        try c.encode(minerUpgradesBought, forKey: .minerUpgradesBought)
        try c.encode(blackjackHands, forKey: .blackjackHands)
        try c.encode(blackjackWins, forKey: .blackjackWins)
        try c.encode(blackjackNaturals, forKey: .blackjackNaturals)
        try c.encode(tetrisGames, forKey: .tetrisGames)
        try c.encode(tetrisLines, forKey: .tetrisLines)
        try c.encode(tetrisBestScore, forKey: .tetrisBestScore)
        try c.encode(tetrisBestLevel, forKey: .tetrisBestLevel)
        try c.encode(tetrisBestCombo, forKey: .tetrisBestCombo)
        try c.encode(tetrisTetrises, forKey: .tetrisTetrises)
        try c.encode(tetrisSprints, forKey: .tetrisSprints)
        try c.encode(tetrisBestSprint, forKey: .tetrisBestSprint)
        try c.encode(slotsSpins, forKey: .slotsSpins)
        try c.encode(slotsWins, forKey: .slotsWins)
        try c.encode(slotsJackpots, forKey: .slotsJackpots)
        try c.encode(snakeGames, forKey: .snakeGames)
        try c.encode(snakeBestScore, forKey: .snakeBestScore)
        try c.encode(snakeCoinsEaten, forKey: .snakeCoinsEaten)
        try c.encode(brickBreakerGames, forKey: .brickBreakerGames)
        try c.encode(brickBreakerBestScore, forKey: .brickBreakerBestScore)
        try c.encode(bricksBroken, forKey: .bricksBroken)
        try c.encode(bubbleGames, forKey: .bubbleGames)
        try c.encode(bubbleBestScore, forKey: .bubbleBestScore)
        try c.encode(bubblesPopped, forKey: .bubblesPopped)
        try c.encode(merge2048Games, forKey: .merge2048Games)
        try c.encode(merge2048BestScore, forKey: .merge2048BestScore)
        try c.encode(merge2048BestTile, forKey: .merge2048BestTile)
        try c.encode(merge2048Points, forKey: .merge2048Points)
        try c.encode(merge2048Goals, forKey: .merge2048Goals)
        try c.encode(tokensBought.stringKeyed, forKey: .tokensBought)
        if !coinsSpentOnTokens.isEmpty { try c.encode(coinsSpentOnTokens.stringKeyed, forKey: .coinsSpentOnTokens) }
        if !tokensBoughtWithPrice.isEmpty { try c.encode(tokensBoughtWithPrice.stringKeyed, forKey: .tokensBoughtWithPrice) }
        try c.encode(tokensSold, forKey: .tokensSold)
        try c.encode(coinsFromSales, forKey: .coinsFromSales)
        if profitableSales > 0 { try c.encode(profitableSales, forKey: .profitableSales) }
        if tradingProfit != 0 { try c.encode(tradingProfit, forKey: .tradingProfit) }
        if bestSaleProfit > 0 { try c.encode(bestSaleProfit, forKey: .bestSaleProfit) }
        if bestWeekSteps > 0 { try c.encode(bestWeekSteps, forKey: .bestWeekSteps) }
        if invadersHardWaves > 0 { try c.encode(invadersHardWaves, forKey: .invadersHardWaves) }
        if brickBreakerHardLevels > 0 { try c.encode(brickBreakerHardLevels, forKey: .brickBreakerHardLevels) }
        try c.encode(airdrops, forKey: .airdrops)
        try c.encode(whaleAirdrops, forKey: .whaleAirdrops)
        try c.encode(airdropsMissed, forKey: .airdropsMissed)
        try c.encode(invadersGames, forKey: .invadersGames)
        try c.encode(invadersBestScore, forKey: .invadersBestScore)
        try c.encode(invadersBestWave, forKey: .invadersBestWave)
        try c.encode(invadersClassicBestWave, forKey: .invadersClassicBestWave)
        try c.encode(invadersDestroyed, forKey: .invadersDestroyed)
        try c.encode(invadersWhales, forKey: .invadersWhales)
        try c.encode(invadersBosses, forKey: .invadersBosses)
        try c.encode(invadersPowerUps, forKey: .invadersPowerUps)
        try c.encode(invadersBestStreak, forKey: .invadersBestStreak)
        try c.encode(invadersVolleys, forKey: .invadersVolleys)
        try c.encode(invadersVolleysHit, forKey: .invadersVolleysHit)
        try c.encode(bullRuns, forKey: .bullRuns)
        try c.encode(bestAirdrop, forKey: .bestAirdrop)
        try c.encode(prestiges, forKey: .prestiges)
        if bestRunPoints > 0 { try c.encode(bestRunPoints, forKey: .bestRunPoints) }
        if quickRuns > 0 { try c.encode(quickRuns, forKey: .quickRuns) }
        try c.encode(questsCompleted, forKey: .questsCompleted)
        try c.encode(longestStreak, forKey: .longestStreak)
        try c.encode(earnedFromTaps, forKey: .earnedFromTaps)
        try c.encode(earnedFromIdle, forKey: .earnedFromIdle)
        try c.encode(earnedOffline, forKey: .earnedOffline)
        try c.encode(earnedFromSteps, forKey: .earnedFromSteps)
        try c.encode(earnedFromGames, forKey: .earnedFromGames)
        try c.encode(earnedFromAirdrops, forKey: .earnedFromAirdrops)
        try c.encode(earnedFromDaily, forKey: .earnedFromDaily)
        try c.encode(earnedFromGoals, forKey: .earnedFromGoals)
        if !rewardCounts.isEmpty { try c.encode(rewardCounts.stringKeyed, forKey: .rewardCounts) }
        if !rewardCoins.isEmpty { try c.encode(rewardCoins.stringKeyed, forKey: .rewardCoins) }
        if !coinsFromGame.isEmpty { try c.encode(coinsFromGame.stringKeyed, forKey: .coinsFromGame) }
        if blackjackWagered > 0 {
            try c.encode(blackjackWagered, forKey: .blackjackWagered)
            try c.encode(blackjackPaidOut, forKey: .blackjackPaidOut)
        }
        try c.encode(blackjackStreak, forKey: .blackjackStreak)
        try c.encode(blackjackBestStreak, forKey: .blackjackBestStreak)
        try c.encode(blackjackBiggestWin, forKey: .blackjackBiggestWin)
        try c.encode(slotsWagered, forKey: .slotsWagered)
        try c.encode(slotsPaidOut, forKey: .slotsPaidOut)
        try c.encode(slotsBestMultiple, forKey: .slotsBestMultiple)
        try c.encode(slotsBiggestWin, forKey: .slotsBiggestWin)
        try c.encode(slotsFreeSpinRounds, forKey: .slotsFreeSpinRounds)
        try c.encode(slotsFreeSpinsPlayed, forKey: .slotsFreeSpinsPlayed)
        try c.encode(slotsBitcoins, forKey: .slotsBitcoins)
        try c.encode(snakeLongest, forKey: .snakeLongest)
        try c.encode(snakeBestCoins, forKey: .snakeBestCoins)
        try c.encode(snakeLongestTime, forKey: .snakeLongestTime)
        try c.encode(snakePowerUps, forKey: .snakePowerUps)
        try c.encode(snakeRushBestScore, forKey: .snakeRushBestScore)
        try c.encode(snakeRushes, forKey: .snakeRushes)
        try c.encode(brickBreakerBestLevel, forKey: .brickBreakerBestLevel)
        try c.encode(brickBreakerClassicBestLevel, forKey: .brickBreakerClassicBestLevel)
        try c.encode(brickBreakerLevelsCleared, forKey: .brickBreakerLevelsCleared)
        try c.encode(brickBreakerBosses, forKey: .brickBreakerBosses)
        try c.encode(brickBreakerPowerUps, forKey: .brickBreakerPowerUps)
        try c.encode(brickBreakerBestStreak, forKey: .brickBreakerBestStreak)
        try c.encode(bubbleBestShot, forKey: .bubbleBestShot)
        try c.encode(bubbleBestWave, forKey: .bubbleBestWave)
        try c.encode(bubbleBestStreak, forKey: .bubbleBestStreak)
        try c.encode(bubbleBonuses, forKey: .bubbleBonuses)
        try c.encode(moonFlights, forKey: .moonFlights)
        try c.encode(moonCashOuts, forKey: .moonCashOuts)
        try c.encode(moonBestMultiplier, forKey: .moonBestMultiplier)
        try c.encode(moonWagered, forKey: .moonWagered)
        try c.encode(moonPaidOut, forKey: .moonPaidOut)
        try c.encode(moonBiggestWin, forKey: .moonBiggestWin)
        try c.encode(pumpDumpGames, forKey: .pumpDumpGames)
        try c.encode(pumpDumpBestScore, forKey: .pumpDumpBestScore)
        try c.encode(pumpDumpCoinsHit, forKey: .pumpDumpCoinsHit)
        try c.encode(pumpDumpScamsHit, forKey: .pumpDumpScamsHit)
        try c.encode(pumpDumpBestCombo, forKey: .pumpDumpBestCombo)
        try c.encode(pumpDumpBestRound, forKey: .pumpDumpBestRound)
        try c.encode(pumpDumpRoundsCleared, forKey: .pumpDumpRoundsCleared)
        if !pumpDumpBoardBests.isEmpty { try c.encode(pumpDumpBoardBests, forKey: .pumpDumpBoardBests) }
        try c.encode(bubbleFlashBestScore, forKey: .bubbleFlashBestScore)
        try c.encode(bubbleFlashes, forKey: .bubbleFlashes)
        try c.encode(tokenSwapLevelsPlayed, forKey: .tokenSwapLevelsPlayed)
        try c.encode(tokenSwapLevelWins, forKey: .tokenSwapLevelWins)
        try c.encode(tokenSwapRandomPlayed, forKey: .tokenSwapRandomPlayed)
        try c.encode(tokenSwapRandomWins, forKey: .tokenSwapRandomWins)
        try c.encode(pokerHands, forKey: .pokerHands)
        try c.encode(pokerWins, forKey: .pokerWins)
        try c.encode(pokerWagered, forKey: .pokerWagered)
        try c.encode(pokerPaidOut, forKey: .pokerPaidOut)
        try c.encode(pokerBestHand, forKey: .pokerBestHand)
        try c.encode(pokerRoyals, forKey: .pokerRoyals)
        try c.encode(pokerBiggestWin, forKey: .pokerBiggestWin)
        try c.encode(tokenSwapGames, forKey: .tokenSwapGames)
        try c.encode(tokenSwapBestScore, forKey: .tokenSwapBestScore)
        try c.encode(tokenSwapTokens, forKey: .tokenSwapTokens)
        try c.encode(tokenSwapBestChain, forKey: .tokenSwapBestChain)
        try c.encode(tokenSwapBlasts, forKey: .tokenSwapBlasts)
        try c.encode(challengesCompleted, forKey: .challengesCompleted)
    }
}
