import Foundation

/// The limits on time away that change a day: a short break, a busy stretch (a class, a drive, a
/// meeting), a night's sleep, then a whole day and three. Offline Mining's price climbs fast to
/// each. Reaching one starts a Bull Run and unlocks a look, and a prestige never takes the limit back
/// below it. The first three also come for free with time.
public enum OfflineMilestone: String, CaseIterable, Codable, Sendable, Identifiable {
    case backgroundMiner, autonomousOperation, overnightEmpire, globalNetwork, perpetualMining

    public var id: String { rawValue }

    /// Its place, from 0.
    public var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    /// The time away Offline Mining must cover to reach it.
    public var limit: TimeInterval {
        switch self {
        case .backgroundMiner: 30 * 60
        case .autonomousOperation: 2 * 3_600
        case .overnightEmpire: 8 * 3_600
        case .globalNetwork: 24 * 3_600
        case .perpetualMining: 72 * 3_600
        }
    }

    public var name: String {
        switch self {
        case .backgroundMiner: localized("Background Miner")
        case .autonomousOperation: localized("Autonomous Operation")
        case .overnightEmpire: localized("Overnight Empire")
        case .globalNetwork: localized("Global Network")
        case .perpetualMining: localized("Perpetual Mining")
        }
    }

    /// An emoji for its banner and the Journey.
    public var icon: String {
        switch self {
        case .backgroundMiner: "☕️"
        case .autonomousOperation: "🤖"
        case .overnightEmpire: "🌙"
        case .globalNetwork: "🌍"
        case .perpetualMining: "♾️"
        }
    }

    /// How long the Bull Run for reaching it lasts (see `GameState.bullRun(for:)`).
    public var bullRun: TimeInterval { Tuning.offlineMilestoneBullRuns[index] }

    /// The days after which it comes for free, or nil for the last two.
    public var freeAfterDays: Int? {
        Tuning.offlineMilestoneFreeDays.indices.contains(index) ? Tuning.offlineMilestoneFreeDays[index] : nil
    }
}
