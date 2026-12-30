import Foundation

/// The active bonus: staying in the app makes production bigger, for miners and taps alike
/// (`Tuning.activeBonuses`: 5% after five minutes, 15% after ten, 35% after twenty). Time away never
/// gets it. A short break only stops its clock; a longer one starts it over.
extension GameState {
    /// How long the player has been in the app, as of `now`. Nothing once the game clock has
    /// stopped, so what arrives while the app is closed (a tap from the watch) gets no bonus.
    public func timeActive(at now: Date) -> TimeInterval {
        guard let activeSince, now.timeIntervalSince(lastUpdate) < Tuning.awayThreshold else { return 0 }
        return max(0, now.timeIntervalSince(activeSince))
    }

    /// What the bonus adds to production, as a share: 0 at first.
    public func activeBonus(at now: Date) -> Double {
        let time = timeActive(at: now)
        return Tuning.activeBonuses.last { time >= $0.after }?.bonus ?? 0
    }

    /// The bonus's next step: what it will be, how long that takes, and how far along the player is
    /// from the step before, from 0 to 1. Nil at the last.
    public func nextActiveBonus(at now: Date) -> (bonus: Double, wait: TimeInterval, progress: Double)? {
        let time = timeActive(at: now)
        guard let next = Tuning.activeBonuses.first(where: { time < $0.after }) else { return nil }
        let start = Tuning.activeBonuses.last { time >= $0.after }?.after ?? 0
        return (next.bonus, next.after - time, (time - start) / (next.after - start))
    }

    /// Keeps the bonus's clock from `lastUpdate` to `now`: time in the app counts, a short break
    /// (or a clock set back) leaves it where it was, and a longer break starts it over.
    mutating func noteActiveTime(to now: Date, wasAway: Bool) {
        let elapsed = now.timeIntervalSince(lastUpdate)
        if !wasAway && elapsed >= 0 {
            activeSince = activeSince ?? lastUpdate
        } else if elapsed <= Tuning.activePause {
            activeSince = (activeSince ?? lastUpdate).addingTimeInterval(elapsed)
        } else {
            activeSince = now
        }
    }
}
