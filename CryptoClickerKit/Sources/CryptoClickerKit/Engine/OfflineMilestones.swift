import Foundation

/// The offline milestones: which are reached, what they multiply, and the ones that come for free.
extension GameState {
    /// Whether Offline Mining covers `milestone`. It never stops doing so: a prestige keeps it.
    public func isReached(_ milestone: OfflineMilestone) -> Bool { offlineCap >= milestone.limit }

    /// Every milestone reached.
    public var offlineMilestonesReached: Set<OfflineMilestone> { Set(OfflineMilestone.allCases.filter(isReached)) }

    /// The last milestone reached, or nil before 30 minutes.
    public var offlineMilestone: OfflineMilestone? { OfflineMilestone.allCases.last(where: isReached) }

    /// The next one to reach, or nil once Offline Mining is at its last level.
    public var nextOfflineMilestone: OfflineMilestone? { OfflineMilestone.allCases.first { !isReached($0) } }

    /// What the milestones multiply the pay for time away by: 1 before the first.
    public var offlineBonus: Double { offlineMilestone?.bonus ?? 1 }

    /// The Offline Mining level that reaches `milestone`.
    public static func offlineLevel(of milestone: OfflineMilestone) -> Int { offlineMiningLevel(reaching: milestone.limit) }

    /// When `milestone` comes for free, or nil for one that has to be bought.
    public func freeDate(of milestone: OfflineMilestone) -> Date? {
        milestone.freeAfterDays.map { created.addingTimeInterval(Double($0) * 86_400) }
    }

    /// The coins it takes to reach `milestone` from here, or nil once it's reached.
    public func price(of milestone: OfflineMilestone) -> Double? {
        guard !isReached(milestone) else { return nil }
        return offlineMiningPrice(levels: Self.offlineLevel(of: milestone) - offlineMiningLevel)
    }

    // MARK: Coming back

    /// How long a Bull Run starts when the player comes back after `away` seconds, or nil after a
    /// short break, or without a miner to run. Bull Market makes it last longer, like any other.
    public func returnBullRun(after away: TimeInterval) -> TimeInterval? {
        guard totalMiners > 0, let run = Tuning.returnBullRuns.last(where: { away >= $0.away }) else { return nil }
        return run.lasts * bullRunDuration / Tuning.bullRunDuration
    }

    /// Starts that Bull Run. Returns how long it lasts.
    @discardableResult
    public mutating func startReturnBullRun(after away: TimeInterval, at now: Date) -> TimeInterval? {
        guard let duration = returnBullRun(after: away) else { return nil }
        startBullRun(duration: duration, at: now)
        return duration
    }

    // MARK: Free with time

    /// Gives the milestones whose day has come, to a player who hasn't bought them by then.
    mutating func giveDueOfflineMilestones(at now: Date) {
        guard let due = OfflineMilestone.allCases.last(where: { milestone in
            freeDate(of: milestone).map { now >= $0 } == true && !isReached(milestone)
        }) else { return }
        reachOfflineMining(level: Self.offlineLevel(of: due), at: now)
    }

    /// Takes Offline Mining up to `level`, noting its first level and the milestones on the way for
    /// the Journey, and paying for those like any goal. (A prestige never takes one back, so each
    /// pays once.)
    mutating func reachOfflineMining(level: Int, at now: Date) {
        let before = offlineCap
        offlineMiningLevel = min(max(offlineMiningLevel, level), Tuning.offlineMiningMaxLevel)
        if journey.offlineMining == nil, offlineMiningLevel > 0 { journey.offlineMining = now }
        let reached = OfflineMilestone.allCases.filter { $0.limit > before && $0.limit <= offlineCap }
        for milestone in reached where journey.offlineMilestones[milestone] == nil {
            journey.offlineMilestones[milestone] = now
        }
        credit(goalReward(.offline, count: reached.count), source: .reward(.offlineMilestone), count: reached.count)
    }
}
