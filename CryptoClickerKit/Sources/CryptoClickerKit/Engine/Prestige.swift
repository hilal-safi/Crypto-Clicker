import Foundation

/// Prestige: start over for permanent prestige points, then spend them on perks.
///
/// Lifetime coins build up prestige potential (the cube root of lifetime coins over
/// `Tuning.prestigeScale`). Prestiging turns new potential into points, times the run's
/// difficulty multiplier. Every point ever earned adds production; spending points on perks
/// never takes that bonus away.
extension GameState {
    // MARK: Points

    /// Prestige potential for `lifetimeCoins`: the largest whole p with p³ ≤ lifetime / scale.
    public static func prestigePotential(lifetimeCoins: Double) -> Int {
        let scaled = max(0, lifetimeCoins) / Tuning.prestigeScale
        let root = cbrt(scaled)
        guard root.isFinite else { return 0 }
        guard root < Double(Tuning.maxPrestigePoints) else { return Tuning.maxPrestigePoints }
        var points = Int(root.rounded(.down))
        // `cbrt` can land a hair either side of an exact cube: settle on the largest p with p³ <= scaled.
        while points > 0 && pow(Double(points), 3) > scaled { points -= 1 }
        while points < Tuning.maxPrestigePoints && pow(Double(points + 1), 3) <= scaled { points += 1 }
        return points
    }

    /// Prestige potential from every coin mined so far.
    public var prestigePotential: Int { Self.prestigePotential(lifetimeCoins: stats.lifetimeCoins) }

    /// Points a prestige would award right now.
    public var claimablePrestigePoints: Int {
        let potential = max(0, prestigePotential - prestigePotentialClaimed)
        let points = (Double(potential) * runPrestigeMultiplier).rounded(.down)
        return points.isFinite ? Int(min(max(0, points), Double(Tuning.maxPrestigePoints))) : 0
    }

    /// `points` plus `gained`, stopping at `Tuning.maxPrestigePoints` (no overflow on a 32-bit watch).
    static func addingPoints(_ points: Int, _ gained: Int) -> Int {
        points >= Tuning.maxPrestigePoints - gained ? Tuning.maxPrestigePoints : points + gained
    }

    /// Lifetime coins at which one more point can be claimed. Easy pays half the points, so there
    /// it takes two more of potential.
    public var nextPrestigePointAt: Double { lifetimeCoins(forClaimable: claimablePrestigePoints + 1) }

    /// How far along the next point is, from 0 to 1.
    public var nextPrestigePointProgress: Double {
        let last = lifetimeCoins(forClaimable: claimablePrestigePoints), next = nextPrestigePointAt
        guard next > last, next.isFinite else { return 1 }
        return min(max((stats.lifetimeCoins - last) / (next - last), 0), 1)
    }

    /// Lifetime coins at which a prestige would award `points`.
    private func lifetimeCoins(forClaimable points: Int) -> Double {
        let potential = (Double(points) / runPrestigeMultiplier).rounded(.up)
        return pow(Double(prestigePotentialClaimed) + potential, 3) * Tuning.prestigeScale
    }

    /// Production bonus that `points` prestige points add, as a share (0.5 = +50%).
    public func prestigeGain(_ points: Int) -> Double { Tuning.prestigeGain(points: Double(points)) }

    /// Points that can still be spent on perks.
    public var availablePrestigePoints: Int { max(0, prestigePoints - prestigePointsSpent) }

    /// How many times faster production would run after prestiging now, from the bonus alone.
    public var prestigeSpeedUp: Double {
        (1 + prestigeGain(prestigePoints + claimablePrestigePoints)) * veteranBonus(prestiges: stats.prestiges + 1) / prestigeBonus
    }

    /// How much faster a prestige's points must make production before the Shop suggests it
    /// (`Tuning.prestigeSpeedUps`): 40% faster for the first, nearly twice as fast for the next
    /// seven, then stepping down to 25% faster from the 15th, where each point counts for less.
    public var recommendedPrestigeSpeedUp: Double {
        Tuning.prestigeSpeedUps[min(stats.prestiges, Tuning.prestigeSpeedUps.count - 1)]
    }

    /// The difficulty this run's prestige points follow: the easiest picked since it began.
    public var runDifficulty: Difficulty? {
        Difficulty.allCases.first { $0.prestigeMultiplier == runPrestigeMultiplier }
    }

    /// Prestige is worth it once the new points would speed production up by enough.
    public var isPrestigeRecommended: Bool {
        claimablePrestigePoints > 0 && prestigeSpeedUp >= recommendedPrestigeSpeedUp
    }

    // MARK: Prestiging

    /// Starts a new run for prestige points. Coins, tokens, miners, Mk upgrades, upgrades and boosts
    /// reset, except what perks keep. (Tokens go too, or selling them would carry coins across.)
    /// Power-ups drop back (`keepPartOfPowerUps`) unless HODL keeps them. Perks, unlocked games,
    /// achievements, daily progress and lifetime statistics carry over. Returns the points gained
    /// (0 if none are ready).
    @discardableResult
    public mutating func prestige(at now: Date) -> Int {
        let gained = claimablePrestigePoints
        guard gained > 0 else { return 0 }
        let previousIncome = rewardIncome, previousTokenScale = tokenPriceScale
        let run = endingRun(points: gained, at: now)
        prestigePoints = Self.addingPoints(prestigePoints, gained)
        prestigePotentialClaimed = prestigePotential
        if journey.firstPrestige == nil { journey.firstPrestige = now }
        stats.prestiges += 1
        record(run)
        stats.runCoins = 0
        coins = 0
        tokens = [:]
        boughtTokens = [:]
        // Anything still riding on this run's tokens goes with them: a Blackjack bet, a poker hand,
        // a flight, and free spins (which would otherwise pay tokens into the new run).
        blackjackStake = nil
        pokerRound = nil
        moonRound = nil
        slotsFreeSpins = nil
        miners = [:]
        if !hasPerk(.engineeringTeam) { minerUpgrades = [:] }
        let keepsProduction = hasPerk(.blueprints)
        let keepsTapping = hasPerk(.muscleMemory)
        let keepsOthers = hasPerk(.seasonPass)
        upgrades = upgrades.filter { upgrade in
            switch upgrade.category {
            case .production: keepsProduction
            case .tapping: keepsTapping
            case .steps, .miniGames: keepsOthers
            }
        }
        boost = nil
        if !hasPerk(.hodl) { keepPartOfPowerUps() }
        runPrestigeMultiplier = difficulty.prestigeMultiplier
        runStart = now
        lastUpdate = now
        for (miner, count) in startingMiners { give(miner, count: count) }
        if hasPerk(.openingBell) { startBullRun(duration: Tuning.openingBellDuration, at: now) }
        rescaleQuestsForNewRun(previousIncome: previousIncome, previousTokenScale: previousTokenScale)
        return gained
    }

    /// The miners a run starts with: the biggest start a perk gives, or none.
    public var startingMiners: [MinerID: Int] {
        if hasPerk(.grandStart) { return Tuning.grandStartMiners }
        if hasPerk(.flyingStart) { return Tuning.flyingStartMiners }
        if hasPerk(.biggerHeadStart) { return Tuning.biggerHeadStartMiners }
        return hasPerk(.headStart) ? Tuning.headStartMiners : [:]
    }

    /// What a prestige leaves of the power-ups without HODL: Offline Mining back to the last
    /// milestone reached, or 20 minutes before the first, and Offline Efficiency to 20% (or less,
    /// where they were below), and every other power-up half its level, rounded up.
    mutating func keepPartOfPowerUps() {
        let kept = max(offlineMilestone?.limit ?? 0, Tuning.prestigeOfflineMining)
        offlineMiningLevel = min(offlineMiningLevel, Self.offlineMiningLevel(reaching: kept))
        let efficiency = Int(((Tuning.prestigeOfflineEfficiencyPercent - Tuning.offlineEfficiencyBasePercent)
            / Tuning.offlineEfficiencyStepPercent).rounded())
        for powerUp in PowerUpID.allCases {
            let level = powerUpLevel(powerUp)
            guard level > 0 else { continue }
            powerUps[powerUp] = powerUp == .offlineEfficiency ? min(level, efficiency) : (level + 1) / 2
        }
    }

    /// The run a prestige of `points` ends, as the run history keeps it: measured before the points
    /// add to production.
    private func endingRun(points: Int, at now: Date) -> RunRecord {
        RunRecord(number: stats.prestiges + 1, startedAt: min(runStart, now), endedAt: now, coins: stats.runCoins,
                  points: points, totalPoints: Self.addingPoints(prestigePoints, points), income: baseIdleIncome,
                  tiers: MinerID.allCases.filter { owned($0) > 0 }.count)
    }

    /// Adds a finished run to the run history (the latest `Tuning.runHistoryLimit`), and to the
    /// records it may set.
    private mutating func record(_ run: RunRecord) {
        runHistory.append(run)
        runRecords.count(run)
        if runHistory.count > Tuning.runHistoryLimit {
            runHistory.removeFirst(runHistory.count - Tuning.runHistoryLimit)
        }
        stats.bestRunPoints = max(stats.bestRunPoints, run.points)
        if run.duration <= Tuning.quickRunDuration { stats.quickRuns = stats.quickRuns.addingCount(1) }
    }

    /// Adds miners without charging for them (Head Start).
    mutating func give(_ miner: MinerID, count: Int) {
        guard count > 0 else { return }
        let total = owned(miner) + count
        miners[miner] = total
        if journey.miners[miner] == nil { journey.miners[miner] = lastUpdate }
        stats.maxOwned[miner] = max(stats.maxOwned[miner, default: 0], total)
        stats.maxTotalMiners = max(stats.maxTotalMiners, totalMiners)
    }

    // MARK: Perks

    /// The perk's prerequisite is owned (or it has none).
    public func isPerkAvailable(_ perk: PerkID) -> Bool {
        perk.requires.map(hasPerk) ?? true
    }

    public func canBuy(_ perk: PerkID) -> Bool {
        !hasPerk(perk) && isPerkAvailable(perk) && availablePrestigePoints >= perk.cost
    }

    /// Buys a perk with prestige points. It lasts forever.
    @discardableResult
    public mutating func buyPerk(_ perk: PerkID) -> Bool {
        guard canBuy(perk) else { return false }
        prestigePointsSpent += perk.cost
        perks.insert(perk)
        return true
    }
}
