import Foundation

/// Which backup files the device keeps, so they never take much room: the latest copy of each of
/// the last three days, and the first copy of each of the last three weeks, months and years.
/// Twelve at most, going back up to three years.
public enum BackupRotation {
    /// A period a copy is kept for.
    public enum Period: String, CaseIterable, Sendable {
        case daily = "Daily"
        case weekly = "Weekly"
        case monthly = "Monthly"
        case yearly = "Yearly"
    }

    /// Copies kept for each period.
    public static let kept = 3

    /// The file a backup made on `day` (a `StepDay` key) goes in for `period`: "Daily 2026-11-30.json",
    /// "Weekly 2026-11-30.json" (named for its Monday), "Monthly 2026-11.json", "Yearly 2026.json".
    /// The names sort by date within each period.
    public static func fileName(_ period: Period, day: String) -> String {
        let stamp = switch period {
        case .daily: day
        case .weekly: StepDay.weekKey(of: day)
        case .monthly: String(day.prefix(7))
        case .yearly: String(day.prefix(4))
        }
        return "\(period.rawValue) \(stamp).json"
    }

    /// Whether a backup writes over the period's file when it's already there: a day keeps its
    /// latest copy; a week, month or year its first, so they hold older points to go back to.
    public static func overwrites(_ period: Period) -> Bool {
        period == .daily
    }

    /// The period a file is kept for, from its name; nil for anything else.
    public static func period(ofFileName name: String) -> Period? {
        guard name.hasSuffix(".json") else { return nil }
        return Period.allCases.first { name.hasPrefix($0.rawValue + " ") }
    }

    /// A daily copy's name from before periods were kept ("2026-11-24.json"), as it's kept now
    /// ("Daily 2026-11-24.json"); nil for any other name.
    public static func renamedFromBefore(_ name: String) -> String? {
        let day = name.dropLast(5)
        guard name.hasSuffix(".json"), day.count == 10,
              day.split(separator: "-").map(\.count) == [4, 2, 2],
              day.allSatisfy({ $0.isNumber || $0 == "-" }) else { return nil }
        return "\(Period.daily.rawValue) \(day).json"
    }

    /// Of the files in the backups folder, those to delete: all but the latest `kept` of each
    /// period, and the latest copy kept from before periods were ("Latest.json"), which today's
    /// daily copy replaces. Anything else is left alone.
    public static func surplus(in names: [String]) -> [String] {
        var surplus = names.filter { $0 == "Latest.json" }
        for period in Period.allCases {
            let files = names.filter { Self.period(ofFileName: $0) == period }.sorted(by: >)
            surplus += files.dropFirst(kept)
        }
        return surplus
    }
}
