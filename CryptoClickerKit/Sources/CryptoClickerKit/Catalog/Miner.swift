import Foundation

/// The repeatable generators that produce coins every second.
/// The Chromebook earns a coin every four seconds: a cheap start. The Desktop earns eight times as
/// much for ten times the price, so it's the better buy after two or three Chromebooks, and every
/// tier after it earns three to six times the one before for 7 to 15 times the price. Each unit
/// costs 15% more than the last, so the next tier soon becomes the better deal, while older tiers
/// come back into it as newer ones get dear (the Shop marks the best value). The last three tiers
/// open up only after the first prestige.
public enum MinerID: String, CaseIterable, Codable, Sendable, Identifiable {
    case chromebook, desktop, gpuRig, server, dataCenter
    case mineCenter, robotAssistant, aiMiner, quantumComputer, spaceColony
    case lunarBase, asteroidHarvester, galacticHashnet

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .chromebook: localized("Chromebook")
        case .desktop: localized("Desktop")
        case .gpuRig: localized("GPU Rig")
        case .server: localized("Server")
        case .dataCenter: localized("Data Center")
        case .mineCenter: localized("Mine Center")
        case .robotAssistant: localized("Robot Assistant")
        case .aiMiner: localized("AI Miner")
        case .quantumComputer: localized("Quantum Computer")
        case .spaceColony: localized("Space Mining Colony")
        case .lunarBase: localized("Lunar Base")
        case .asteroidHarvester: localized("Asteroid Harvester")
        case .galacticHashnet: localized("Galactic Hashnet")
        }
    }

    /// The name for several units: "Chromebooks", "Space Mining Colonies".
    public var pluralName: String {
        switch self {
        case .spaceColony: localized("Space Mining Colonies")
        default: name + "s"
        }
    }

    public var emoji: String {
        switch self {
        case .chromebook: "💻"
        case .desktop: "🖥️"
        case .gpuRig: "🎮"
        case .server: "📡"
        case .dataCenter: "🏢"
        case .mineCenter: "⛏️"
        case .robotAssistant: "🤖"
        case .aiMiner: "🧠"
        case .quantumComputer: "🔮"
        case .spaceColony: "🚀"
        case .lunarBase: "🌕"
        case .asteroidHarvester: "☄️"
        case .galacticHashnet: "🌌"
        }
    }

    public var blurb: String {
        switch self {
        case .chromebook: localized("A trusty laptop for light-duty mining.")
        case .desktop: localized("More cores, more coins.")
        case .gpuRig: localized("Six graphics cards and a lot of fans.")
        case .server: localized("Rack-mounted hashing around the clock.")
        case .dataCenter: localized("A warehouse of humming servers.")
        case .mineCenter: localized("An industrial mining operation.")
        case .robotAssistant: localized("Tireless robots that never stop mining.")
        case .aiMiner: localized("Machine learning finds blocks faster.")
        case .quantumComputer: localized("Qubits crack hashes in parallel.")
        case .spaceColony: localized("Mining at a cosmic scale, off-world.")
        case .lunarBase: localized("Low gravity, high hash rate.")
        case .asteroidHarvester: localized("Crunches space rocks into blocks.")
        case .galacticHashnet: localized("A mining network across the galaxy.")
        }
    }

    /// Price of the first unit: the list price, raised by the game's pace and the Shop's premium
    /// (see `Tuning.shopPrice`), then this miner's own adjustment and, from the Server up,
    /// `Tuning.minerPriceRaise`. Mk upgrades follow it.
    public var baseCost: Double {
        Tuning.shopPrice(listCost, adjustedBy: priceAdjustment * (tier >= MinerID.server.tier ? Tuning.minerPriceRaise : 1))
    }

    /// A miner tuned on its own: the first two a little cheaper so the opening flows, the GPU Rig,
    /// the Server and the Data Center dearer so the first two days don't race ahead.
    public var priceAdjustment: Double {
        switch self {
        case .chromebook: 0.9
        case .desktop: 0.95
        case .gpuRig: 1.08
        case .server: 1.2 * 1.16
        case .dataCenter: 1.1
        default: 1
        }
    }

    /// The first few GPU Rigs and Servers cost these shares of their price, so the opening reaches
    /// each tier sooner (the first GPU Rig in about ten minutes of play, the first Server in about
    /// half an hour) while every later unit, and so the days after, cost the same.
    public var openingPriceShares: [Double] {
        switch self {
        case .gpuRig: [0.6, 0.75, 0.9]
        case .server: [0.48, 0.65, 0.85]
        default: []
        }
    }

    /// The share of its price unit `index` (from 0) costs: below 1 for the first GPU Rigs and Servers.
    public func openingPriceShare(index: Int) -> Double {
        openingPriceShares.indices.contains(index) ? openingPriceShares[index] : 1
    }

    /// Price of the first unit before the pace adjustment.
    public var listCost: Double {
        switch self {
        case .chromebook: 40
        case .desktop: 400
        case .gpuRig: 3_000
        case .server: 45_000
        case .dataCenter: 700_000
        case .mineCenter: 11_000_000
        case .robotAssistant: 180_000_000
        case .aiMiner: 3_000_000_000
        case .quantumComputer: 50_000_000_000
        case .spaceColony: 900_000_000_000
        case .lunarBase: 16_000_000_000_000
        case .asteroidHarvester: 290_000_000_000_000
        case .galacticHashnet: 5_200_000_000_000_000
        }
    }

    /// Coins per second from one unit before any multipliers. (Halved in version 31 to slow the
    /// game down; then the Chromebook was halved again and the Desktop raised to eight
    /// Chromebooks' worth, with its price, so moving up a tier is a real step up.) The middle of
    /// the climb earns less than the tiers either side of it: the Data Center half what it did, the
    /// Mine Center about a third, the Robot Assistant to the Quantum Computer under a quarter, and
    /// the Space Mining Colony and beyond 60%. The first hours play as before, but the days from
    /// the Data Center to the first prestige take about twice as long, and reaching the tenth tier
    /// is a big step up again. From the Server up, `Tuning.minerRateBoost` is on top.
    public var baseRate: Double {
        tier >= MinerID.server.tier ? listedRate * Tuning.minerRateBoost : listedRate
    }

    /// Coins per second from one unit as listed, before `Tuning.minerRateBoost`.
    var listedRate: Double {
        switch self {
        case .chromebook: 0.25
        case .desktop: 2
        case .gpuRig: 6
        case .server: 35
        case .dataCenter: 100
        case .mineCenter: 415
        case .robotAssistant: 1_500
        case .aiMiner: 8_600
        case .quantumComputer: 49_500
        case .spaceColony: 750_000
        case .lunarBase: 4_350_000
        case .asteroidHarvester: 25_000_000
        case .galacticHashnet: 147_000_000
        }
    }

    /// Tiers that only appear after the first prestige.
    public var needsPrestige: Bool { tier >= MinerID.lunarBase.tier }

    /// The name of the Mk upgrade at `level` (0 is Mk II): "GPU Rig Mk II".
    public func upgradeName(level: Int) -> String {
        localized("\(name) Mk \(Self.markName(level: level))")
    }

    /// The mark an upgrade level gives: "II" for level 0, up to "X".
    public static func markName(level: Int) -> String {
        let marks = ["II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
        return marks.indices.contains(level) ? marks[level] : "\(level + 2)"
    }

    /// Position in the unlock order, starting at 0.
    public var tier: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    /// The tier that must be owned before this one is revealed.
    public var previous: MinerID? {
        tier == 0 ? nil : Self.allCases[tier - 1]
    }
}
