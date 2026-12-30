import Foundation

/// The offline milestones: which are reached, the Bull Runs they start, and the ones that come for
/// free.
extension GameState {
    /// Whether Offline Mining covers `milestone`. It never stops doing so: a prestige keeps it.
    public func isReached(_ milestone: OfflineMilestone) -> Bool { offlineCap >= milestone.limit }

    /// Every milestone reached.
    public var offlineMilestonesReached: Set<OfflineMilestone> { Set(OfflineMilestone.allCases.filter(isReached)) }

    /// The last milestone reached, or nil before 30 minutes.
    public var offlineMilestone: OfflineMilestone? { OfflineMilestone.allCases.last(where: isReached) }

    /// The next one to reach, or nil once Offline Mining is at its last level.
    public var nextOfflineMilestone: OfflineMilestone? { OfflineMilestone.allCases.first { !isReached($0) } }

    /// How long the Bull Run for reaching `milestone` lasts. Bull Market makes it last longer, like any
    /// other.
    public func bullRun(for milestone: OfflineMilestone) -> TimeInterval {
        milestone.bullRun * bullRunDuration / Tuning.bullRunDuration
    }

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

    /// How long a Bull Run starts when the player comes back after `away` seconds: the one for the
    /// break, or for the milestone that came for free during it (`gift`) if that's longer. Nil after a
    /// short break without one, or without a miner to run. Bull Market makes it last longer, like any
    /// other.
    public func returnBullRun(after away: TimeInterval, gift: OfflineMilestone? = nil) -> TimeInterval? {
        guard totalMiners > 0 else { return nil }
        let back = Tuning.returnBullRuns.last { away >= $0.away }.map { $0.lasts * bullRunDuration / Tuning.bullRunDuration }
        return [back, gift.map(bullRun(for:))].compactMap(\.self).max()
    }

    /// Starts that Bull Run. Returns how long it lasts.
    @discardableResult
    public mutating func startReturnBullRun(after away: TimeInterval, gift: OfflineMilestone? = nil, at now: Date) -> TimeInterval? {
        guard let duration = returnBullRun(after: away, gift: gift) else { return nil }
        startBullRun(duration: duration, at: now)
        return duration
    }

    // MARK: Free with time

    /// Gives the milestones whose day has come, to a player who hasn't bought them by then. Returns the
    /// furthest. `startsBullRun` is false when they came while the player was away: its Bull Run starts
    /// once they're ready for it (`startReturnBullRun`).
    mutating func giveDueOfflineMilestones(at now: Date, startsBullRun: Bool) -> OfflineMilestone? {
        guard let due = OfflineMilestone.allCases.last(where: { milestone in
            freeDate(of: milestone).map { now >= $0 } == true && !isReached(milestone)
        }) else { return nil }
        reachOfflineMining(level: Self.offlineLevel(of: due), at: now, startsBullRun: startsBullRun)
        return due
    }

    /// Takes Offline Mining up to `level`, noting its first level and the milestones on the way for
    /// the Journey, paying for those like any goal and starting the last one's Bull Run. (A prestige
    /// never takes one back, so each does this once.)
    mutating func reachOfflineMining(level: Int, at now: Date, startsBullRun: Bool = true) {
        let before = offlineCap
        offlineMiningLevel = min(max(offlineMiningLevel, level), Tuning.offlineMiningMaxLevel)
        if journey.offlineMining == nil, offlineMiningLevel > 0 { journey.offlineMining = now }
        let reached = OfflineMilestone.allCases.filter { $0.limit > before && $0.limit <= offlineCap }
        for milestone in reached where journey.offlineMilestones[milestone] == nil {
            journey.offlineMilestones[milestone] = now
        }
        credit(goalReward(.offline, count: reached.count), source: .reward(.offlineMilestone), count: reached.count)
        if startsBullRun, totalMiners > 0, let last = reached.last { startBullRun(duration: bullRun(for: last), at: now) }
    }
}
