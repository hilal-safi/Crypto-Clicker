import SwiftUI
import CryptoClickerKit

// The player's actions: tapping, buying, prestige and perks, tokens, airdrops and looks.
extension GameStore {
    // MARK: Actions

    /// Taps the coin. Taps in quick succession build a combo; the taps a held finger makes
    /// (`isHeld`) don't, and end one. Returns the coins this tap earned, and whether it was a golden
    /// one (Golden Touch).
    @discardableResult
    func tap(isHeld: Bool = false) -> (coins: Double, isGolden: Bool) {
        if isHeld {
            endCombo()
            let isGolden = state.isGoldenTap(state.stats.taps + 1)
            return (perform(quiet: true) { game, now in game.tap(at: now) }, isGolden)
        }
        let now = Date.now
        let kept = state.comboStreak(lastTapStreak, after: now.timeIntervalSince(lastTapAt))
        if kept < lastTapStreak || kept == 0 { comboRecordBefore = state.stats.bestCombo }
        let streak = kept + 1
        comboStreak = streak
        lastTapStreak = streak
        lastTapAt = now
        let isGolden = state.isGoldenTap(state.stats.taps + 1)
        return (perform(quiet: true) { game, now in game.tap(at: now, combo: streak) }, isGolden)
    }

    /// Ends the combo at once, as when the app leaves the screen or a new run begins.
    func endCombo() {
        comboStreak = 0
        lastTapStreak = 0
    }

    // Every Shop purchase shows the purchase popup (see `notePurchase`).

    /// Runs a purchase, and also returns the coins it paid for reaching a goal.
    private func purchase(_ action: (inout GameState) -> Bool) -> (bought: Bool, goalCoins: Double) {
        perform { game, _ in
            let before = game.stats.earnedFromGoals
            let bought = action(&game)
            return (bought, game.stats.earnedFromGoals - before)
        }
    }

    @discardableResult
    func buy(_ miner: MinerID, quantity: Int) -> Bool {
        let before = purchaseBaseline
        let ownedBefore = state.owned(miner)
        let isFirstEver = state.stats.maxOwned[miner, default: 0] == 0
        let offerBefore = state.availableMinerUpgrade(miner)?.level
        let (bought, goalCoins) = purchase { $0.buy(miner, quantity: quantity) }
        if bought {
            // The first of a tier ever, or a milestone, gets a celebration.
            let crossed = Tuning.milestones.last { $0 > ownedBefore && $0 <= state.owned(miner) }
            let highlight: PurchaseNote.Highlight? = isFirstEver
                ? .newMiner(miner.name)
                : crossed.map { .milestone("\(CoinFormat.grouped($0)) \(miner.pluralName)") }
            notePurchase(miner.name, count: quantity,
                         milestones: milestones(of: miner, from: ownedBefore, offerBefore: offerBefore),
                         goalCoins: goalCoins, highlight: highlight, before: before)
        }
        return bought
    }

    /// What buying `miner` up from `ownedBefore` reached, for the purchase popup: a milestone (or
    /// several at once), and an Mk upgrade it made available.
    private func milestones(of miner: MinerID, from ownedBefore: Int, offerBefore: Int?) -> [String] {
        let owned = state.owned(miner)
        let crossed = Tuning.milestones.filter { $0 > ownedBefore && $0 <= owned }
        var lines: [String] = []
        if let last = crossed.last {
            let boost = CoinFormat.multiplier(pow(Tuning.milestoneMultiplier, Double(crossed.count)))
            lines.append("\(miner.name) milestone: \(CoinFormat.grouped(last)) owned, output \(boost)")
        }
        if offerBefore == nil, let offer = state.availableMinerUpgrade(miner) {
            lines.append("Mk \(MinerID.markName(level: offer.level)) upgrade for \(miner.name) is in the Shop")
        }
        return lines
    }

    @discardableResult
    func buyMinerUpgrade(_ miner: MinerID) -> Bool {
        let before = purchaseBaseline
        let name = state.name(of: .minerUpgrade(miner))
        let bought = perform { game, _ in game.buyMinerUpgrade(miner) }
        if bought { notePurchase(name, before: before) }
        return bought
    }

    @discardableResult
    func buy(_ upgrade: UpgradeID) -> Bool {
        let before = purchaseBaseline
        let (bought, goalCoins) = purchase { $0.buy(upgrade) }
        if bought {
            notePurchase(upgrade.name, effect: upgrade.addsCoins ? nil : upgrade.summary, goalCoins: goalCoins, before: before)
        }
        return bought
    }

    /// Buys a suggested purchase (from the welcome-back screen).
    @discardableResult
    func buy(_ purchase: Purchase) -> Bool {
        let before = purchaseBaseline
        let name = state.name(of: purchase)
        let (bought, goalCoins) = self.purchase { $0.buy(purchase) }
        if bought { notePurchase(name, goalCoins: goalCoins, before: before) }
        return bought
    }

    /// Buys the next `levels` levels of Offline Mining. Saved at once, since it changes what time
    /// away pays. Reaching a milestone gets a celebration.
    @discardableResult
    func buyOfflineMining(levels: Int = 1) -> Bool {
        let before = purchaseBaseline
        let limitBefore = state.timeAwayLimit
        let milestoneBefore = state.offlineMilestone
        let levelBefore = state.offlineMiningLevel
        let (bought, goalCoins) = purchase { $0.buyOfflineMining(levels: levels) }
        if bought {
            let milestone = state.offlineMilestone == milestoneBefore ? nil : state.offlineMilestone
            notePurchase(String(localized: "Offline Mining"), count: state.offlineMiningLevel - levelBefore,
                         effect: String(localized: "Miners earn for up to \(CoinFormat.timeLimit(state.offlineCap)) away"),
                         goalCoins: goalCoins, highlight: milestone.map { .milestone($0.name) },
                         measure: .init(label: String(localized: "time away"), before: limitBefore, now: state.timeAwayLimit),
                         before: before)
            save()
            pushToWatch(force: true)
        }
        return bought
    }

    /// Buys a power-up's next `levels` levels. Saved at once, like Offline Mining.
    @discardableResult
    func buyPowerUp(_ powerUp: PowerUpID, levels: Int = 1) -> Bool {
        let before = purchaseBaseline
        let levelBefore = state.powerUpLevel(powerUp)
        let bought = perform { game, _ in game.buyPowerUp(powerUp, levels: levels) }
        if bought {
            let level = state.powerUpLevel(powerUp)
            notePurchase(powerUp.name, count: level - levelBefore, effect: powerUp.effect(atLevel: level),
                         measure: .init(label: powerUp.valueName.lowercased(),
                                        before: powerUp.amount(atLevel: levelBefore), now: powerUp.amount(atLevel: level)),
                         before: before)
            save()
            // Offline Efficiency changes what the watch and the widgets project while the app is closed.
            if powerUp == .offlineEfficiency { pushToWatch(force: true) }
        }
        return bought
    }

    @discardableResult
    func unlock(_ miniGame: MiniGame) -> Bool {
        let (unlocked, goalCoins) = purchase { $0.unlock(miniGame) }
        if unlocked && goalCoins > 0 {
            show(Toast(icon: "🎮", title: "\(miniGame.name) unlocked", message: "+\(CoinFormat.short(goalCoins)) coins"))
        }
        return unlocked
    }

    func setDifficulty(_ difficulty: Difficulty) {
        perform { game, _ in game.setDifficulty(difficulty) }
    }

    // MARK: Prestige

    @discardableResult
    func prestige() -> Int {
        let bonusBefore = game.prestigeBonus
        let gained = perform { game, now in game.prestige(at: now) }
        guard gained > 0 else { return 0 }
        clearAirdrop()
        endCombo()
        // What the points did to the prestige bonus: ×1.85 reads "production ×1.85".
        show(Toast(icon: "🌟", title: "Prestige complete",
                   message: "+\(CoinFormat.grouped(gained)) points · production \(CoinFormat.multiplier(game.prestigeBonus / max(bonusBefore, 1)))"))
        announceLooks(MineLooks.unlocked(atPrestige: game.stats.prestiges))
        save()
        pushToWatch(force: true)
        return gained
    }

    @discardableResult
    func buyPerk(_ perk: PerkID) -> Bool {
        let bought = perform { game, _ in game.buyPerk(perk) }
        if bought {
            show(Toast(icon: "🎖️", title: perk.name, message: perk.summary))
            save()
        }
        return bought
    }

    // MARK: Tokens

    /// Buys tokens at the price on screen.
    @discardableResult
    func buyTokens(_ token: TokenID, quantity: Int) -> Bool {
        let shown = market.date
        return perform { game, now in game.buyTokens(token, quantity: quantity, at: now, shown: shown) }
    }

    /// Sells tokens at the price on screen. Returns the coins received.
    @discardableResult
    func sellTokens(_ token: TokenID, quantity: Int) -> Double? {
        let shown = market.date
        let paid = perform { game, now in game.sellTokens(token, quantity: quantity, at: now, shown: shown) }
        if let paid {
            // Says how the sale did against its share of what the tokens cost, when they cost anything.
            let profit = state.recentTrades.last?.profit
            let result = profit.map { " · \($0 >= 0 ? "▲" : "▼") \(CoinFormat.short(abs($0))) vs what you paid" } ?? ""
            show(Toast(icon: profit.map { $0 >= 0 ? "📈" : "📉" } ?? "📈", title: "Sold \(CoinFormat.grouped(quantity)) \(token.ticker)",
                       message: "+\(CoinFormat.short(paid)) coins\(result)"))
        }
        return paid
    }

    // MARK: Airdrops

    /// Catches the airdrop on screen.
    func claimAirdrop() {
        guard let caught = airdrops.catchDrop(at: .now, game: state, roll: .random(in: 0...1)) else { return }
        airdrop = nil
        let reward = perform { game, now in game.claimAirdrop(caught.kind, at: now) }
        switch reward {
        case .coins(let amount):
            show(Toast(icon: "🪂", title: "Airdrop caught!", message: "+\(CoinFormat.short(amount)) coins"))
        case .bullRun(let multiplier, let duration):
            show(Toast(icon: "🐂", title: "Bull Run!",
                       message: "Production \(CoinFormat.multiplier(multiplier)) for \(CoinFormat.duration(duration))"))
        case .whale(let amount):
            show(Toast(icon: "🐋", title: "Whale airdrop!", message: "+\(CoinFormat.short(amount)) coins: an hour of mining"))
        }
    }

    func scheduleAirdrop(from now: Date) {
        airdrops.schedule(from: now, game: state, roll: .random(in: 0...1))
    }

    /// Moves the airdrops' clock: one falls, or the one on screen runs out (a miss, unless a game
    /// held it back).
    func updateAirdrop(at now: Date) {
        let event = airdrops.update(at: now, game: state, isInGame: isInGame,
                                    kindRoll: .random(in: 0..<1), delayRoll: .random(in: 0...1))
        switch event {
        case .appeared(let drop):
            airdrop = drop
        case .expired(let drop, let missed):
            airdrop = nil
            if missed { perform { game, now in game.missAirdrop(drop.kind, at: now) } }
        case nil:
            break
        }
    }

    /// Takes the airdrop off screen without a miss (the app going away, a prestige, a reset).
    func clearAirdrop() {
        airdrops.clear()
        airdrop = nil
    }

    func spawnAirdrop(_ kind: AirdropKind, at now: Date) {
        airdrop = airdrops.spawn(kind, at: now, game: state)
    }

    // MARK: Looks

    /// Picks a look for a game.
    func equip(_ cosmetic: Cosmetic) {
        perform { game, _ in game.equip(cosmetic) }
        save()
    }
}
