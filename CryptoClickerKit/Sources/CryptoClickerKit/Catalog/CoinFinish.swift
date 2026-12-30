import Foundation

/// Finishes for the coin on the Mine screen: eight that achievement stars unlock, one for two hours
/// of Offline Mining, and five for the prestige milestones.
public enum CoinFinish: String, MineLook, Codable {
    case gold, silver, roseGold, emerald, sapphire, amethyst, obsidian, holographic, titanium
    // The prestige milestones' finishes.
    case forged, platinum, ruby, nebula, aurora

    public static let kind = LookKind.finish
    public static let standard = CoinFinish.gold

    public var name: String {
        switch self {
        case .gold: localized("Gold")
        case .silver: localized("Silver")
        case .roseGold: localized("Rose Gold")
        case .emerald: localized("Emerald")
        case .sapphire: localized("Sapphire")
        case .amethyst: localized("Amethyst")
        case .obsidian: localized("Obsidian")
        case .holographic: localized("Holographic")
        case .titanium: localized("Titanium")
        case .forged: localized("Forged")
        case .platinum: localized("Platinum")
        case .ruby: localized("Ruby")
        case .nebula: localized("Nebula")
        case .aurora: localized("Aurora")
        }
    }

    public var detail: String {
        switch self {
        case .gold: localized("Polished gold, the classic")
        case .silver: localized("Bright polished silver")
        case .roseGold: localized("Warm pink gold")
        case .emerald: localized("Deep green")
        case .sapphire: localized("Ocean blue")
        case .amethyst: localized("Royal purple")
        case .obsidian: localized("Black volcanic glass")
        case .holographic: localized("Every hue, shimmering")
        case .titanium: localized("Cool machined steel")
        case .forged: localized("Dark hammered bronze")
        case .platinum: localized("Icy and rare")
        case .ruby: localized("Deep red")
        case .nebula: localized("Violet from the stars")
        case .aurora: localized("Green drifting to violet")
        }
    }

    public var unlock: LookUnlock {
        switch self {
        case .gold: .stars(0)
        case .silver: .stars(5)
        case .roseGold: .stars(15)
        case .emerald: .stars(30)
        case .sapphire: .stars(45)
        case .amethyst: .stars(60)
        case .obsidian: .stars(80)
        case .holographic: .stars(100)
        case .titanium: .offline(.autonomousOperation)
        case .forged: .prestiges(1)
        case .platinum: .prestiges(5)
        case .ruby: .prestiges(10)
        case .nebula: .prestiges(25)
        case .aurora: .prestiges(30)
        }
    }
}

/// What rings the coin on the Mine screen: nothing, a glow, or something livelier.
public enum CoinRim: String, MineLook, Codable {
    case plain, glow, neon, pulse, orbit, fire, rainbow, diamond, circuit, ticker, plasma, statusLights
    // Prestiges' rims.
    case moonOrbit, corona, planetRings, manyWorlds

    public static let kind = LookKind.rim
    public static let standard = CoinRim.plain

    public var name: String {
        switch self {
        case .plain: localized("Plain")
        case .glow: localized("Glow")
        case .neon: localized("Neon")
        case .pulse: localized("Pulse")
        case .orbit: localized("Orbit")
        case .fire: localized("Fire")
        case .rainbow: localized("Rainbow")
        case .diamond: localized("Diamond")
        case .circuit: localized("Circuit")
        case .ticker: localized("Ticker Tape")
        case .plasma: localized("Plasma")
        case .statusLights: localized("Status Lights")
        case .moonOrbit: localized("Moon Orbit")
        case .corona: localized("Solar Corona")
        case .planetRings: localized("Planet Rings")
        case .manyWorlds: localized("Many Worlds")
        }
    }

    public var detail: String {
        switch self {
        case .plain: localized("Just the coin's edge")
        case .glow: localized("A soft glow in the finish's color")
        case .neon: localized("A bright neon tube")
        case .pulse: localized("A glow that beats like a heart")
        case .orbit: localized("Sparks circling the edge")
        case .fire: localized("A ring of flickering flame")
        case .rainbow: localized("Every color, turning")
        case .diamond: localized("Glinting facets all around")
        case .circuit: localized("Traces that light up in turn")
        case .ticker: localized("Prices scrolling around the edge")
        case .plasma: localized("Crackling arcs of energy")
        case .statusLights: localized("Green lights: the rigs are running")
        case .moonOrbit: localized("A little moon circling the coin")
        case .corona: localized("Flares licking out like the sun's")
        case .planetRings: localized("Tilted rings, like a gas giant's")
        case .manyWorlds: localized("Echoes of the coin from other universes")
        }
    }

    public var unlock: LookUnlock {
        switch self {
        case .plain: .stars(0)
        case .glow: .stars(3)
        case .neon: .stars(10)
        case .pulse: .stars(20)
        case .orbit: .stars(35)
        case .fire: .stars(50)
        case .rainbow: .stars(70)
        case .diamond: .stars(90)
        case .circuit: .stars(110)
        case .ticker: .stars(140)
        case .plasma: .stars(180)
        case .statusLights: .offline(.backgroundMiner)
        case .moonOrbit: .prestiges(2)
        case .corona: .prestiges(6)
        case .planetRings: .prestiges(12)
        case .manyWorlds: .prestiges(20)
        }
    }
}

/// What a tap on the coin sets off, on top of the coins it earned floating up.
public enum CoinTapEffect: String, MineLook, Codable {
    case none, ripple, sparks, coinBurst, rockets, lightning, hashStorm, confetti, greenCandles, laserEyes
    // Prestiges' effects.
    case supernova, wormhole, bigBang, lightSpeed

    public static let kind = LookKind.tapEffect
    public static let standard = CoinTapEffect.none

    public var name: String {
        switch self {
        case .none: localized("Numbers Only")
        case .ripple: localized("Ripple")
        case .sparks: localized("Sparks")
        case .coinBurst: localized("Coin Burst")
        case .rockets: localized("To the Moon")
        case .lightning: localized("Lightning")
        case .hashStorm: localized("Hash Storm")
        case .confetti: localized("Confetti")
        case .greenCandles: localized("Green Candles")
        case .laserEyes: localized("Laser Eyes")
        case .supernova: localized("Supernova")
        case .wormhole: localized("Wormhole")
        case .bigBang: localized("Big Bang")
        case .lightSpeed: localized("Light Speed")
        }
    }

    public var detail: String {
        switch self {
        case .none: localized("The coins you earn, and nothing more")
        case .ripple: localized("A ring rolls out from the coin")
        case .sparks: localized("Golden sparks fly off")
        case .coinBurst: localized("Little coins spray out and fall")
        case .rockets: localized("Rockets lift off")
        case .lightning: localized("A bolt cracks across the coin")
        case .hashStorm: localized("Hashes swirl up around it")
        case .confetti: localized("A pop of confetti")
        case .greenCandles: localized("A chart's green candles shoot up")
        case .laserEyes: localized("The coin's laser eyes switch on")
        case .supernova: localized("A star blows out in a flash")
        case .wormhole: localized("Space swirls into the coin")
        case .bigBang: localized("A whole universe bursts out")
        case .lightSpeed: localized("Stars streak past")
        }
    }

    public var unlock: LookUnlock {
        switch self {
        case .none: .stars(0)
        case .ripple: .stars(8)
        case .sparks: .stars(18)
        case .coinBurst: .stars(28)
        case .rockets: .stars(40)
        case .lightning: .stars(60)
        case .hashStorm: .stars(80)
        case .confetti: .stars(105)
        case .greenCandles: .stars(125)
        case .laserEyes: .stars(160)
        case .supernova: .prestiges(3)
        case .wormhole: .prestiges(8)
        case .bigBang: .prestiges(15)
        case .lightSpeed: .prestiges(30)
        }
    }
}

/// How the coins a tap earned float up from the coin.
public enum TapNumberStyle: String, MineLook, Codable {
    case classic, clean, comic, neon, arcade, fire, stonks, rainbow
    // Prestiges' styles.
    case cosmic, prism, starlight

    public static let kind = LookKind.tapNumbers
    public static let standard = TapNumberStyle.classic

    public var name: String {
        switch self {
        case .classic: localized("Classic")
        case .clean: localized("Clean")
        case .comic: localized("Comic")
        case .neon: localized("Neon")
        case .arcade: localized("Arcade")
        case .fire: localized("Fire")
        case .stonks: localized("Stonks")
        case .rainbow: localized("Rainbow")
        case .cosmic: localized("Cosmic")
        case .prism: localized("Prism")
        case .starlight: localized("Starlight")
        }
    }

    public var detail: String {
        switch self {
        case .classic: localized("Gold numbers rising")
        case .clean: localized("Plain white, nothing fancy")
        case .comic: localized("Big bold numbers that pop")
        case .neon: localized("Glowing like a sign")
        case .arcade: localized("Pixel numbers stepping up")
        case .fire: localized("Numbers in flames")
        case .stonks: localized("Green, and only going up")
        case .rainbow: localized("Every color at once")
        case .cosmic: localized("Violet stardust")
        case .prism: localized("Shifting through the spectrum")
        case .starlight: localized("Flaring like a new star")
        }
    }

    public var unlock: LookUnlock {
        switch self {
        case .classic: .stars(0)
        case .clean: .stars(2)
        case .comic: .stars(12)
        case .neon: .stars(24)
        case .arcade: .stars(38)
        case .fire: .stars(55)
        case .stonks: .stars(75)
        case .rainbow: .stars(115)
        case .cosmic: .prestiges(3)
        case .prism: .prestiges(10)
        case .starlight: .prestiges(20)
        }
    }
}

/// What falls behind the Mine screen with each tap.
public enum TapRain: String, MineLook, Codable {
    case coins, none, gems, cash, pizza, moneyBags, lambos, bitcoinSigns
    // Prestiges' rain.
    case moons, meteors, planets, galaxies

    public static let kind = LookKind.rain
    public static let standard = TapRain.coins

    public var name: String {
        switch self {
        case .coins: localized("Coins")
        case .none: localized("None")
        case .gems: localized("Gems")
        case .cash: localized("Cash")
        case .pizza: localized("Pizza")
        case .moneyBags: localized("Money Bags")
        case .lambos: localized("Lambos")
        case .bitcoinSigns: localized("Bitcoin Signs")
        case .moons: localized("Moons")
        case .meteors: localized("Meteors")
        case .planets: localized("Planets")
        case .galaxies: localized("Galaxies")
        }
    }

    public var detail: String {
        switch self {
        case .coins: localized("Coins tumble down")
        case .none: localized("Clear skies")
        case .gems: localized("Diamonds, for diamond hands")
        case .cash: localized("Bills flutter down")
        case .pizza: localized("Two pizzas once cost 10,000 bitcoin")
        case .moneyBags: localized("Sacks of loot")
        case .lambos: localized("Wen Lambo? Now")
        case .bitcoinSigns: localized("Orange bitcoin signs")
        case .moons: localized("Full moons, for going to the moon")
        case .meteors: localized("Streaks of fire across the sky")
        case .planets: localized("Ringed worlds drifting down")
        case .galaxies: localized("Spiral galaxies turning as they fall")
        }
    }

    public var unlock: LookUnlock {
        switch self {
        case .coins, .none: .stars(0)
        case .gems: .stars(6)
        case .cash: .stars(14)
        case .pizza: .stars(22)
        case .moneyBags: .stars(33)
        case .lambos: .stars(52)
        case .bitcoinSigns: .stars(85)
        case .moons: .prestiges(2)
        case .meteors: .prestiges(5)
        case .planets: .prestiges(12)
        case .galaxies: .prestiges(25)
        }
    }
}

/// A background, for the Mine screen and each of the other main pages (each picks its own). The
/// prestiges that reveal the Lunar Base, the Star Forge, the Black Hole Rig and the Multiverse Miner
/// unlock where they mine.
public enum MineBackdrop: String, MineLook, Codable {
    case bitcoin, clean, candlesticks, goldRush, codeRain, synthwave, neonCity, nightShift
    // Prestiges' backgrounds.
    case lunarSurface, deepSpace, blackHole, multiverse

    public static let kind = LookKind.background
    public static let standard = MineBackdrop.bitcoin

    public var name: String {
        switch self {
        case .bitcoin: localized("Bitcoin")
        case .clean: localized("Clean")
        case .candlesticks: localized("Candlesticks")
        case .goldRush: localized("Gold Rush")
        case .codeRain: localized("Code Rain")
        case .synthwave: localized("Synthwave")
        case .neonCity: localized("Neon City")
        case .nightShift: localized("Night Shift")
        case .lunarSurface: localized("Lunar Surface")
        case .deepSpace: localized("Deep Space")
        case .blackHole: localized("Black Hole")
        case .multiverse: localized("Multiverse")
        }
    }

    public var detail: String {
        switch self {
        case .bitcoin: localized("The original wallpaper")
        case .clean: localized("Just a soft gradient")
        case .candlesticks: localized("A price chart drifting by")
        case .goldRush: localized("Golden rays turning slowly")
        case .codeRain: localized("Falling green code")
        case .synthwave: localized("A neon sunset over an endless grid")
        case .neonCity: localized("A skyline that never sleeps")
        case .nightShift: localized("Your rigs, hard at work under the moon")
        case .lunarSurface: localized("Earthrise over the Lunar Base")
        case .deepSpace: localized("The nebula where stars are forged")
        case .blackHole: localized("An accretion disk swirling behind the coin")
        case .multiverse: localized("Bubble universes drifting all around")
        }
    }

    public var unlock: LookUnlock {
        switch self {
        case .bitcoin: .stars(0)
        case .clean: .stars(4)
        case .candlesticks: .stars(16)
        case .goldRush: .stars(26)
        case .codeRain: .stars(44)
        case .synthwave: .stars(64)
        case .neonCity: .stars(95)
        case .nightShift: .offline(.overnightEmpire)
        case .lunarSurface: .prestiges(1)
        case .deepSpace: .prestiges(4)
        case .blackHole: .prestiges(7)
        case .multiverse: .prestiges(10)
        }
    }
}
