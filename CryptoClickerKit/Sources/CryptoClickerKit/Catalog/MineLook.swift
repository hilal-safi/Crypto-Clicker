import Foundation

// The looks for the Mine screen, picked in Settings › Looks: the coin's finish and rim, what a
// tap sets off, the numbers it floats up, what rains down behind, and the background. Achievement
// stars unlock most of them, prestiging others and the offline milestones a few. They're purely
// cosmetic: the choice is a preference on the device, not part of the saved game.

/// What unlocks a look: achievement stars, prestiges, or an offline milestone.
public enum LookUnlock: Hashable, Sendable {
    case stars(Int)
    case prestiges(Int)
    case offline(OfflineMilestone)

    public func isMet(by progress: LookProgress) -> Bool {
        switch self {
        case .stars(let needed): progress.stars >= needed
        case .prestiges(let needed): progress.prestiges >= needed
        case .offline(let milestone): progress.timeAway >= milestone.limit
        }
    }
}

/// How far a game has come with what unlocks looks.
public struct LookProgress: Equatable, Sendable {
    public let stars: Int
    public let prestiges: Int
    /// The time away Offline Mining covers.
    public let timeAway: TimeInterval

    public init(stars: Int = 0, prestiges: Int = 0, timeAway: TimeInterval = 0) {
        self.stars = stars
        self.prestiges = prestiges
        self.timeAway = timeAway
    }
}

/// The kinds of look, in the order Settings lists them.
public enum LookKind: String, CaseIterable, Sendable, Identifiable {
    case finish, rim, tapEffect, tapNumbers, rain, background

    public var id: String { rawValue }

    /// Its row in Settings and its picker's title.
    public var title: String {
        switch self {
        case .finish: localized("Coin Finish")
        case .rim: localized("Coin Rim")
        case .tapEffect: localized("Tap Effect")
        case .tapNumbers: localized("Tap Numbers")
        case .rain: localized("Rain")
        case .background: localized("Backgrounds")
        }
    }

    /// What follows a look's name in a sentence: "the Forged coin finish", "the Pizza rain".
    public var noun: String {
        switch self {
        case .finish: localized("coin finish")
        case .rim: localized("rim")
        case .tapEffect: localized("tap effect")
        case .tapNumbers: localized("tap numbers")
        case .rain: localized("rain")
        case .background: localized("background")
        }
    }
}

/// One kind of look: every case is one look, with what unlocks it.
public protocol MineLook: CaseIterable, Hashable, Identifiable, Sendable, RawRepresentable
where RawValue == String, AllCases == [Self] {
    static var kind: LookKind { get }
    /// The look every game starts with, and what a look locked again (after a reset) falls back to.
    static var standard: Self { get }
    var name: String { get }
    /// What it looks like, in a few words.
    var detail: String { get }
    var unlock: LookUnlock { get }
}

extension MineLook {
    public var id: String { rawValue }

    /// Achievement stars needed (none for the looks something else unlocks).
    public var starsNeeded: Int {
        if case .stars(let stars) = unlock { stars } else { 0 }
    }

    /// Prestiges needed, or nil for the looks something else unlocks.
    public var prestigesNeeded: Int? {
        if case .prestiges(let prestiges) = unlock { prestiges } else { nil }
    }

    public func isUnlocked(by progress: LookProgress) -> Bool { unlock.isMet(by: progress) }

    /// What unlocks it: "15 stars", "5 prestiges" or "8h offline".
    public var requirement: String { unlock.requirement }

    /// The prestige counts that unlock one of these looks, lowest first.
    public static var prestigeMilestones: [Int] { allCases.compactMap(\.prestigesNeeded).sorted() }

    /// The look in a list of every kind.
    public var entry: LookEntry { LookEntry(kind: Self.kind, rawValue: rawValue, name: name, unlock: unlock) }
}

extension LookUnlock {
    /// "15 stars", "1 star", "5 prestiges", "1 prestige", "8h offline".
    public var requirement: String {
        switch self {
        case .stars(let stars):
            stars == 1 ? localized("1 star") : localized("\(stars) stars")
        case .prestiges(let prestiges):
            prestiges == 1 ? localized("1 prestige") : localized("\(prestiges) prestiges")
        case .offline(let milestone):
            localized("\(CoinFormat.timeLimit(milestone.limit)) offline")
        }
    }
}

/// A look of any kind, for lists that mix kinds: the prestige milestones, what was just unlocked,
/// the next look stars unlock.
public struct LookEntry: Hashable, Sendable, Identifiable {
    public let kind: LookKind
    public let rawValue: String
    public let name: String
    public let unlock: LookUnlock

    public var id: String { "\(kind.rawValue).\(rawValue)" }

    /// The look's name and kind: "Forged coin finish", "Pizza rain".
    public var title: String { "\(name) \(kind.noun)" }

    /// Achievement stars needed (none for the looks something else unlocks).
    public var starsNeeded: Int { unlock.neededStars }

    /// Prestiges needed, or nil for the looks something else unlocks.
    public var prestigesNeeded: Int? {
        if case .prestiges(let prestiges) = unlock { prestiges } else { nil }
    }

    public func isUnlocked(by progress: LookProgress) -> Bool { unlock.isMet(by: progress) }
}

/// A prestige count that unlocks looks, and the looks it unlocks.
public struct LookMilestone: Hashable, Sendable, Identifiable {
    public let prestiges: Int
    public let looks: [LookEntry]

    public var id: Int { prestiges }
}

/// Every look of every kind.
public enum MineLooks {
    /// Every look, kind by kind in Settings' order.
    public static let all: [LookEntry] = CoinFinish.allCases.map(\.entry) + CoinRim.allCases.map(\.entry)
        + CoinTapEffect.allCases.map(\.entry) + TapNumberStyle.allCases.map(\.entry) + TapRain.allCases.map(\.entry)
        + MineBackdrop.allCases.map(\.entry)

    /// The looks of one kind.
    public static func looks(of kind: LookKind) -> [LookEntry] { all.filter { $0.kind == kind } }

    /// Every prestige count that unlocks a look, lowest first, with the looks it unlocks.
    public static let prestigeMilestones: [LookMilestone] = {
        let counts = Set(all.compactMap { entry -> Int? in
            if case .prestiges(let prestiges) = entry.unlock { prestiges } else { nil }
        })
        return counts.sorted().map { count in LookMilestone(prestiges: count, looks: unlocked(atPrestige: count)) }
    }()

    /// The looks reaching exactly `prestiges` prestiges unlocks.
    public static func unlocked(atPrestige prestiges: Int) -> [LookEntry] {
        all.filter { $0.unlock == .prestiges(prestiges) }
    }

    /// The looks reaching `milestone` unlocks.
    public static func unlocked(by milestone: OfflineMilestone) -> [LookEntry] {
        all.filter { $0.unlock == .offline(milestone) }
    }

    /// The looks that going from `before` stars to `after` unlocks, fewest stars first.
    public static func unlocked(starsFrom before: Int, to after: Int) -> [LookEntry] {
        guard after > before else { return [] }
        return all.filter { entry in
            guard case .stars(let needed) = entry.unlock else { return false }
            return needed > before && needed <= after
        }
        .sorted { $0.unlock.neededStars < $1.unlock.neededStars }
    }

    /// The next look stars unlock after `stars` (the first in Settings' order when several need the
    /// same stars), or nil once every one is unlocked.
    public static func nextStarUnlock(after stars: Int) -> LookEntry? {
        all.filter { $0.unlock.neededStars > stars }.min { $0.unlock.neededStars < $1.unlock.neededStars }
    }

    /// The most prestiges any look needs.
    public static var lastPrestigeMilestone: Int { prestigeMilestones.last?.prestiges ?? 0 }
}

extension LookUnlock {
    /// Stars needed, or 0 for a look something else unlocks.
    var neededStars: Int {
        if case .stars(let stars) = self { stars } else { 0 }
    }
}

extension GameState {
    /// How far this game has come with what unlocks looks.
    public var lookProgress: LookProgress {
        LookProgress(stars: earnedAchievementTiers, prestiges: stats.prestiges, timeAway: offlineCap)
    }

    /// Whether the player can use `look`: enough achievement stars or prestiges, or its milestone.
    public func isUnlocked<Look: MineLook>(_ look: Look) -> Bool { look.isUnlocked(by: lookProgress) }

    /// `look` if it's unlocked, or the one every game starts with (a look locked again after a reset).
    public func shown<Look: MineLook>(_ look: Look) -> Look {
        isUnlocked(look) ? look : .standard
    }

    /// Whether every look of every kind is unlocked.
    public var hasEveryLook: Bool {
        let progress = lookProgress
        return MineLooks.all.allSatisfy { $0.isUnlocked(by: progress) }
    }
}
