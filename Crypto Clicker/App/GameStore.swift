import SwiftUI
import CryptoClickerKit

enum AppTab: String, Hashable, CaseIterable, Identifiable {
    case mine, shop, arcade, trophies, settings

    var id: Self { self }

    /// The tab the app opens on: Mine. Debug builds open on the one named by the launch argument
    /// `-openTab arcade`, for the screenshots the app check takes (see `.github/workflows`).
    static var atLaunch: AppTab {
        #if DEBUG
        UserDefaults.standard.string(forKey: "openTab").flatMap(AppTab.init(rawValue:)) ?? .mine
        #else
        .mine
        #endif
    }
}

/// A short message that slides in at the top of the screen.
struct Toast: Identifiable, Equatable {
    let id = UUID()
    let icon: String
    let title: String
    /// What it was for, under the title. The payout has its own place.
    var message = ""
    /// What the player got, large on the right.
    var payout: Payout?
    /// The numbers the player watches (per second, per tap, per step) as they are now, when the
    /// toast changed them.
    var gains: [Gain] = []
    /// Seconds it stays up: an achievement, with the new numbers to read, stays twice as long.
    var lifetime: TimeInterval = Toast.shortLifetime

    static let shortLifetime: TimeInterval = 2.5
    static let achievementLifetime: TimeInterval = 5

    /// "+12.7K" over "coins", or "×7" over "for 1m".
    struct Payout: Equatable {
        let amount: String
        let unit: String

        static func coins(_ amount: Double) -> Payout {
            Payout(amount: "+\(CoinFormat.short(amount))", unit: "coins")
        }

        static func count(_ count: Int, _ unit: String) -> Payout {
            Payout(amount: "+\(CoinFormat.grouped(count))", unit: unit)
        }

        static func bullRun(_ multiplier: Double, for duration: TimeInterval) -> Payout {
            Payout(amount: CoinFormat.multiplier(multiplier), unit: "for \(CoinFormat.duration(duration))")
        }
    }

    struct Gain: Identifiable, Equatable {
        let title: String
        /// What it added, or `nil` when the new total is all there is to show.
        let added: String?
        let total: String
        var id: String { title }
    }
}

/// The Shop's purchase popup. Purchases made while it's up add to it instead of stacking more
/// popups, so tapping Buy a few times shows one running total; it goes nine seconds after the
/// last purchase.
struct PurchaseNote: Identifiable, Equatable {
    struct Item: Equatable {
        let name: String
        var count: Int
        /// What it changed when that isn't coins: "Biggest combo ×3.5".
        var effect: String?
    }

    /// The same while purchases add to the popup, so it updates in place.
    let id = UUID()
    private(set) var items: [Item] = []
    /// Milestones the purchases reached, and Mk upgrades they made available, newest last:
    /// "Desktop milestone: 50 owned, output ×2".
    private(set) var milestones: [String] = []

    /// Coins the purchases paid for reaching goals (`GameState.goalReward`).
    private(set) var goalCoins = 0.0

    /// A purchase worth celebrating: the first miner of a tier ever bought, or a milestone.
    enum Highlight: Hashable {
        /// The miner's name.
        case newMiner(String)
        /// What was reached: "50 Desktops".
        case milestone(String)
    }

    /// The latest purchase worth celebrating, if one was made while the popup was up.
    private(set) var highlight: Highlight?
    /// Idle income, a tap's worth and a step's worth before the first of these purchases...
    let incomeBefore: Double
    let tapBefore: Double
    let stepBefore: Double
    /// ...and after the latest.
    var incomeNow: Double
    var tapNow: Double
    var stepNow: Double
    /// Whether steps are connected, so a step's worth is worth showing.
    let showsSteps: Bool
    /// For a power-up that doesn't change coins (a combo power-up, Offline Mining or Offline
    /// Efficiency): what it raises, before the first purchase of it here and after the latest.
    struct Measure: Equatable {
        let label: String
        let before: Double
        var now: Double
    }
    private(set) var measure: Measure?
    /// The latest purchase; the popup stays up `lifetime` after it.
    var updatedAt: Date

    static let lifetime: TimeInterval = 9

    init(incomeBefore: Double, tapBefore: Double, stepBefore: Double, showsSteps: Bool, at date: Date) {
        self.incomeBefore = incomeBefore
        self.tapBefore = tapBefore
        self.stepBefore = stepBefore
        self.showsSteps = showsSteps
        incomeNow = incomeBefore
        tapNow = tapBefore
        stepNow = stepBefore
        updatedAt = date
    }

    mutating func add(_ name: String, count: Int, effect: String?, milestones reached: [String] = [],
                      goalCoins reward: Double = 0, highlight: Highlight? = nil, measure measured: Measure? = nil) {
        if let measured {
            if measure?.label == measured.label { measure?.now = measured.now } else { measure = measured }
        }
        if let index = items.firstIndex(where: { $0.name == name }) {
            items[index].count += count
            if let effect { items[index].effect = effect }
        } else {
            items.append(Item(name: name, count: count, effect: effect))
        }
        milestones.append(contentsOf: reached)
        goalCoins += reward
        if let highlight { self.highlight = highlight }
    }

    /// How many times these purchases multiplied what they raised, and what that was: the income,
    /// else a tap's worth, a step's worth, or a power-up's own number (the biggest combo, the time
    /// away paid...). Nil below ×1.005, which would read ×1.00.
    var gain: (multiple: Double, label: String)? {
        func multiple(_ before: Double, _ now: Double) -> Double? {
            guard before > 0, now.isFinite, now / before >= 1.005 else { return nil }
            return now / before
        }
        if let income = multiple(incomeBefore, incomeNow) { return (income, String(localized: "income")) }
        if let tap = multiple(tapBefore, tapNow) { return (tap, String(localized: "per tap")) }
        if showsSteps, let step = multiple(stepBefore, stepNow) { return (step, String(localized: "per step")) }
        if let measure, let raised = multiple(measure.before, measure.now) { return (raised, measure.label) }
        return nil
    }

    var itemCount: Int { items.reduce(0) { $0 + $1.count } }
    var addedIncome: Double { max(0, incomeNow - incomeBefore) }
    var addedTap: Double { max(0, tapNow - tapBefore) }
    var addedStep: Double { showsSteps ? max(0, stepNow - stepBefore) : 0 }
}

/// What the welcome-back screen shows: what the miners earned while the app was closed, what that
/// unlocked, and the best thing to buy with it.
struct WelcomeBack: Identifiable {
    let report: OfflineReport
    /// Achievement tiers the coins earned away reached.
    let achievements: [EarnedTier]
    /// Prestige points the time away made claimable.
    let newPrestigePoints: Int
    /// The affordable purchase that adds income fastest for its price, when there is one.
    let suggestion: PurchaseSuggestion?
    /// The Bull Run for coming back, which starts when this screen closes, so none of it runs out
    /// behind it.
    var bullRun: TimeInterval? = nil
    /// An offline milestone that came for free while the player was away.
    var gift: OfflineMilestone? = nil
    /// Steps walked while away and the coins they paid: added when the step sync finishes while
    /// this screen is up, so it shows them instead of a separate popup.
    var steps = 0
    var stepCoins = 0.0

    var id: Double { report.id }

    mutating func addSteps(_ count: Int, coins: Double) {
        steps += count
        stepCoins += coins
    }
}

/// An airdrop on screen, waiting to be caught before it expires (see `AirdropSchedule`).
typealias Airdrop = AirdropDrop

/// Token prices, day changes, charts and news for the Shop's Tokens page. Prices only move once per
/// market tick, so this is worked out then rather than on every redraw.
struct MarketBoard: Equatable {
    struct Quote: Equatable {
        /// One token, in whole coins.
        let price: Double
        /// The move over the last day, as a share (0.1 = up 10%).
        let change: Double
        /// Price factors over the last day, oldest first, for the sparkline.
        let history: [Double]
    }

    let tick: Int64
    /// The moment the prices are from, which trades are made at.
    let date: Date
    /// This run's token prices against the catalog's (`GameState.tokenPriceScale`).
    let scale: Double
    let quotes: [TokenID: Quote]
    /// The last day's stories, newest first.
    let news: [MarketNews]

    init(at date: Date, scale: Double) {
        tick = Market.tick(at: date)
        self.date = date
        self.scale = scale
        var quotes: [TokenID: Quote] = [:]
        for token in TokenID.allCases {
            let history = Market.history(token, endingAt: date, span: 86_400, points: 48)
            let first: Double = history.first ?? 1
            let last: Double = history.last ?? 1
            let change = last / max(first, Double.leastNonzeroMagnitude) - 1
            quotes[token] = Quote(price: Market.price(token, at: date, scale: scale), change: change, history: history)
        }
        self.quotes = quotes
        news = Market.news(before: date, span: 86_400)
    }

    func quote(_ token: TokenID) -> Quote {
        quotes[token] ?? Quote(price: token.price * scale, change: 0, history: [])
    }
}

/// Owns the game and everything around it: the clock, saving, airdrops, the market board,
/// dailies, notifications, Apple Health and the watch. Views read `game` (and the live balance,
/// `coins`) and call the action methods; every rule lives in CryptoClickerKit.
///
/// The store is split by area: this file has the clock, saving and toasts; the player's actions,
/// the mini-games, progress (dailies, achievements) and the services beyond the app (Health, the
/// watch, widgets, reminders) are in the `GameStore+…` files beside it.
@Observable @MainActor
final class GameStore {
    /// The game as screens read it. It changes at once for anything the player does, but only
    /// about once a second as the clock ticks: every screen reads the game, so publishing each
    /// tick (five a second) redrew them all. The balance itself is `coins`, live on every tick.
    var game: GameState {
        _ = revision
        return state
    }
    /// The balance, live: it changes on every tick, so only the screens showing it redraw that often.
    private(set) var coins: Double = 0
    /// Goes up whenever screens should look at the game again.
    private var revision = 0
    /// The game itself, which the clock and every action change. Screens read `game`.
    @ObservationIgnored var state: GameState
    @ObservationIgnored private var lastPublished = Date.distantPast
    var welcomeBack: WelcomeBack?
    /// Whether a card round (Blackjack, Video Poker) is on, cards out and not yet settled: no
    /// leaving the table until it's over, so a hand can't be dodged by leaving for a better one.
    var isTableRoundOpen = false
    var errorMessage: String?
    /// Set when the save couldn't be read: the player is told before a new game starts saving.
    var unreadableSave: UnreadableSave?
    /// Set when the save was made by a newer version of the app: it's left alone and nothing is
    /// saved until the app is updated or the player sets it aside.
    var newerSave: NewerSave?
    private(set) var toasts: [Toast] = []
    /// The Shop's purchase popup, while it's up.
    private(set) var purchaseNote: PurchaseNote?
    private(set) var watchStatus = WatchBridge.Status.unsupported
    private(set) var market = MarketBoard(at: .now, scale: 1)
    // Set by the store and its extensions in the GameStore+… files; screens only read them.
    /// The airdrop on screen (`airdrops.drop`, published).
    var airdrop: Airdrop?
    var isSyncingSteps = false
    /// Quick taps in a row (0 once the combo has lapsed).
    var comboStreak = 0
    /// The longest combo before the one going now, so beating it can be shown as it happens.
    var comboRecordBefore = 0
    /// Today's daily reward hasn't been claimed yet.
    var isDailyRewardReady = false
    /// Daily rewards waiting to be claimed, for the Trophies tab's badge. Kept up to date after every
    /// change, rather than worked out by views on every redraw.
    var dailyBadgeCount = 0
    /// A mini-game is on screen: airdrops wait and toasts queue until it closes, so nothing
    /// covers the game's controls or gives away a result early.
    var isInGame = false
    /// A balance to show instead of the real one while a slot spin is still being revealed.
    var heldCoins: Double?

    let saves = SaveStore()
    let stepTracker = StepTracker()
    let watch = WatchBridge()
    let notifier = Notifier()
    let balanceSharing = BalanceSharing()
    /// Backups as files (always), and in iCloud where the app has the iCloud capability.
    let backups = GameBackups()
    let cloudBackup = CloudBackup()
    @ObservationIgnored private var ticker: Task<Void, Never>?
    /// Income is credited only while the app is on screen. In the background the game clock stays
    /// at `game.lastUpdate`, so wake-ups from the watch can't add up to more than the offline cap.
    @ObservationIgnored var isInForeground = false
    /// A save exists but couldn't be read yet (iOS launched the app before the first unlock).
    /// Until it loads, nothing is saved or sent to the watch, so real progress is never overwritten.
    @ObservationIgnored var isSaveLocked = false
    /// When airdrops fall and go.
    @ObservationIgnored var airdrops = AirdropSchedule()
    @ObservationIgnored var lastTapAt = Date.distantPast
    /// The combo as of that tap. What's left of it now is `comboStreak`.
    @ObservationIgnored var lastTapStreak = 0
    /// What the last action earned toward Arcade Rank (`nil` when it finished no game), for the
    /// result screen that action leads to. Read right after a game's finish call.
    @ObservationIgnored private(set) var lastArcadeAward: ArcadeAward?
    /// The miner whose description the Shop is showing, from a tap on its icon.
    var shopInfoMiner: MinerID?
    /// The token whose volatility the Tokens page is explaining, from a tap on its icon.
    var shopInfoToken: TokenID?
    /// Whether the Mine page is explaining what a step pays, from a tap on the steps card.
    var showsStepInfo = false
    /// Whether the prestige box's pop-up is open on the Mine tab.
    var showsPrestigeInfo = false
    @ObservationIgnored private var lastSave = Date.now
    @ObservationIgnored var lastWatchPush = Date.distantPast
    @ObservationIgnored var lastBalanceShare = Date.distantPast
    @ObservationIgnored var lastStepSync = Date.distantPast
    @ObservationIgnored var lastDayCheck = Date.distantPast
    @ObservationIgnored var hasUnsavedChanges = false
    /// The achievement stars whose Mine looks have been announced (nil until the save is loaded).
    @ObservationIgnored var lookStarsSeen: Int?
    /// The offline milestones that have been announced (nil until the save is loaded).
    @ObservationIgnored var milestonesSeen: Set<OfflineMilestone>?
    /// The active bonus that has been announced.
    @ObservationIgnored var activeBonusSeen = 0.0
    /// How long the player was away, until the welcome-back screen closes and the Bull Run for
    /// coming back starts.
    @ObservationIgnored var returnedAfter: TimeInterval?
    /// The offline milestone that came for free during it, whose Bull Run starts then too.
    @ObservationIgnored var returnGift: OfflineMilestone?
    @ObservationIgnored private var hasReportedSaveError = false

    init() {
        switch saves.load() {
        case .loaded(let saved):
            state = saved
        case .missing:
            state = GameState()
        case .unavailable:
            state = GameState()
            isSaveLocked = true
        case .unreadable(let backup):
            // Nothing is saved over it until the player has been told and has chosen what to do.
            state = GameState()
            isSaveLocked = true
            unreadableSave = UnreadableSave(backup: backup)
        case .newerVersion(let version):
            // This version would drop what it doesn't know if it saved: it waits for an update.
            state = GameState()
            isSaveLocked = true
            newerSave = NewerSave(version: version)
        }
        coins = state.coins
        watch.onTapBatchesReceived = { [weak self] in self?.applyWatchInbox() }
        watch.onRefreshRequest = { [weak self] in self?.refreshWatch() }
        watch.onStatusChange = { [weak self] status in
            self?.watchStatus = status
            self?.pushToWatch(force: true)
        }
        watch.activate()
        finishLoading()
    }

    var canTrackSteps: Bool { StepTracker.isAvailable }

    /// Today's and yesterday's day keys, for the dailies.
    var today: String { StepDay.key(for: .now) }
    var yesterday: String { StepDay.previousKey(before: .now) }

    /// The combo multiplier on the coin right now (×1 without a combo).
    var comboMultiplier: Double {
        comboStreak > 1 ? game.comboMultiplier(streak: comboStreak) : 1
    }

    // MARK: Lifecycle

    func scenePhaseChanged(to phase: ScenePhase) {
        switch phase {
        case .active:
            enterForeground()
            let now = Date.now
            if airdrops.isDue(at: now) { scheduleAirdrop(from: now) }
            startTicking()
            pushToWatch(force: true)
            shareBalance(force: true)
            notifier.clear()
            Task { await syncSteps() }
        case .inactive:
            enterForeground()
            save()
        case .background:
            stopTicking()
            if isInForeground { catchUp(to: .now) }
            isInForeground = false
            clearAirdrop()
            endCombo()
            // Backed up as the app leaves, before the save (which backs up at most every ten
            // minutes, so it doesn't again now).
            if !isSaveLocked {
                backups.backUp(state, force: true)
                cloudBackup.backUp(state, force: true)
            }
            save()
            pushToWatch(force: true)
            shareBalance(force: true)
            scheduleNotifications()
        @unknown default:
            break
        }
    }

    func enterForeground() {
        loadIfLocked()
        let wasAway = !isInForeground
        isInForeground = true
        catchUp(to: .now, wasAway: wasAway)
        applyWatchInbox()
        refreshMarket(at: .now)
        refreshDaily(at: .now, force: true)
    }

    /// Loads the save that was unreadable at launch, now that the device is unlocked.
    func loadIfLocked() {
        guard isSaveLocked, unreadableSave == nil, newerSave == nil else { return }
        switch saves.load() {
        case .loaded(let saved): replaceGame(with: saved)
        case .missing: replaceGame(with: GameState())
        case .unreadable(let backup):
            unreadableSave = UnreadableSave(backup: backup)
            return
        case .newerVersion(let version):
            newerSave = NewerSave(version: version)
            return
        case .unavailable:
            // Unlocked and still unreadable: a real error. Keep the file safe and say so.
            if UIApplication.shared.isProtectedDataAvailable && errorMessage == nil {
                errorMessage = "Your save couldn't be opened, so progress isn't being saved. Try restarting the app."
            }
            return
        }
        isSaveLocked = false
        finishLoading()
    }

    /// Settles anything a previous run left unfinished, once the real save is loaded.
    func finishLoading() {
        guard !isSaveLocked else { return }
        // Looks and milestones the loaded game already has aren't news.
        lookStarsSeen = state.earnedAchievementTiers
        milestonesSeen = state.offlineMilestonesReached
        if let stake = state.refundBlackjackStake() {
            publish()
            show(Toast(icon: "🃏", title: "Bet returned",
                       message: "Unfinished \(MiniGame.blackjack.name) hand", payout: .count(stake.amount, stake.token.ticker)))
            save()
        }
        if let round = state.refundMoonRound() {
            publish()
            show(Toast(icon: MiniGame.moon.icon, title: "Bet returned",
                       message: "Unfinished flight", payout: .count(round.bet, round.token.ticker)))
            save()
        }
        if let hand = state.finishPokerRound() {
            publish()
            show(Toast(icon: MiniGame.videoPoker.icon, title: "\(MiniGame.videoPoker.name) hand played out",
                       message: hand.isWin ? hand.hand.name : "\(hand.hand.name) on the hand you left",
                       payout: hand.isWin ? .count(hand.tokensWon, hand.token.ticker) : nil))
            save()
        }
        // Through `perform`, like a game that ended normally, so the run also earns its Arcade XP
        // and counts toward the week's variety goal.
        if let paid = perform({ game, _ in game.payUnfinishedRun() }) {
            show(Toast(icon: paid.run.game.icon, title: "\(paid.run.game.name) paid out",
                       message: "\(CoinFormat.grouped(paid.run.score)) points", payout: .coins(paid.payout.coins)))
            save()
        }
        applyWatchInbox()
        refreshDaily(at: .now, force: true)
    }

    /// Lets screens know the game changed: the live balance always, and the rest at once for an
    /// action, or at most once a second for the clock's ticks.
    func publish(at now: Date = .now, ticking: Bool = false) {
        if coins != state.coins { coins = state.coins }
        guard !ticking || now.timeIntervalSince(lastPublished) >= 1 else { return }
        lastPublished = now
        revision &+= 1
    }

    /// Puts a whole new game in place (a load, a restore, a reset).
    func replaceGame(with game: GameState) {
        state = game
        milestonesSeen = game.offlineMilestonesReached
        returnedAfter = nil
        returnGift = nil
        publish()
    }

    private func startTicking() {
        guard ticker == nil else { return }
        ticker = Task { [weak self] in
            while true {
                do {
                    try await Task.sleep(for: .milliseconds(200))
                } catch {
                    return
                }
                guard let self, !Task.isCancelled else { return }
                self.tick(at: .now)
            }
        }
    }

    private func stopTicking() {
        ticker?.cancel()
        ticker = nil
    }

    private func tick(at now: Date) {
        guard isInForeground else { return }
        catchUp(to: now)
        if comboStreak > 0 {
            let left = state.comboStreak(lastTapStreak, after: now.timeIntervalSince(lastTapAt))
            if left != comboStreak { comboStreak = left }
        }
        updateAirdrop(at: now)
        refreshMarket(at: now)
        refreshDaily(at: now)
        recordIncomeIfDue(at: now)
        announceActiveBonus(at: now)
        announceAchievements()
        let sinceSave = now.timeIntervalSince(lastSave)
        if sinceSave >= 30 || (hasUnsavedChanges && sinceSave >= 5) { save() }
        pushToWatch()
        shareBalance()
        if game.steps.isConnected && now.timeIntervalSince(lastStepSync) >= 300 {
            lastStepSync = now
            Task { await syncSteps(force: true) }
        }
    }

    /// Credits income up to `now`, at time away's share when the app `wasAway`; that is reported once
    /// it was long enough to matter (see `ReturnGreeting`). The welcome-back screen gathers what the
    /// time away unlocked, rather than a pile of toasts. After a longer break a Bull Run starts: at
    /// once, or when that screen closes.
    func catchUp(to now: Date, wasAway: Bool = false) {
        let claimableBefore = state.claimablePrestigePoints
        let report = state.advance(to: now, wasAway: wasAway)
        publish(at: now, ticking: true)
        guard let report else {
            announceOfflineMilestone()
            return
        }
        let defaults = UserDefaults.standard
        let today = StepDay.key(for: now)
        switch ReturnGreeting.choose(for: report, lastWelcomeDay: defaults.string(forKey: Preferences.lastShortWelcomeDayKey), today: today) {
        case .none:
            state.startReturnBullRun(after: report.elapsed, gift: report.gift, at: now)
            announceOfflineMilestone()
        case .welcomeBack(let marksDay):
            if marksDay { defaults.set(today, forKey: Preferences.lastShortWelcomeDayKey) }
            _ = newOfflineMilestone() // This screen shows it instead of a banner.
            let gift = report.gift ?? returnGift
            returnGift = gift
            let away = max(report.elapsed, returnedAfter ?? 0)
            returnedAfter = away
            welcomeBack = WelcomeBack(report: report, achievements: state.refreshAchievements(),
                                      newPrestigePoints: max(0, state.claimablePrestigePoints - claimableBefore),
                                      suggestion: state.bestPurchase, bullRun: state.returnBullRun(after: away, gift: gift), gift: gift)
        case .toast:
            let bullRun = state.startReturnBullRun(after: report.elapsed, gift: report.gift, at: now)
            let detail = bullRun.map { "Bull Run for \(CoinFormat.duration($0))" }
                ?? (report.offlineCap == 0 ? "Miners stop after \(CoinFormat.duration(Tuning.baseAwayTime)) away" : "Mined while away")
            show(Toast(icon: "⏱️", title: "Welcome back", message: detail, payout: .coins(report.earned)))
            announceOfflineMilestone()
        }
        publish()
    }

    /// Starts the Bull Run for coming back, once the welcome-back screen has closed.
    func startReturnBullRun() {
        guard let away = returnedAfter else { return }
        let gift = returnGift
        returnedAfter = nil
        returnGift = nil
        guard isInForeground else { return }
        perform { game, now in game.startReturnBullRun(after: away, gift: gift, at: now) }
    }

    /// Runs one game action (after crediting income up to now, when on screen) and announces
    /// new achievements. In the background there is no clock to save later, so it saves at once.
    /// A `quiet` action (a tap on the coin, several a second) updates the balance at once but the
    /// rest of the screen no more than once a second, like the clock, so tapping fast doesn't
    /// redraw every screen on every tap. Anything it unlocks is announced at once all the same.
    @discardableResult
    func perform<Result>(quiet: Bool = false, _ action: (inout GameState, Date) -> Result) -> Result {
        let now = Date.now
        if isInForeground { catchUp(to: now) }
        let challengeWasComplete = state.daily.challenge?.isComplete ?? true
        let rankBefore = state.arcadeRank
        let arcade = state.arcadeSnapshot
        let result = action(&state, now)
        // Arcade XP and the weekly variety goal, for whatever games the action finished.
        let award = state.awardArcadeProgress(since: arcade, today: StepDay.key(for: now))
        lastArcadeAward = award
        publish(at: now, ticking: quiet)
        hasUnsavedChanges = true
        if !challengeWasComplete, game.daily.challenge?.isComplete == true { announceChallenge() }
        announceOfflineMilestone(isGift: false)
        let achievementRanks = announceAchievements()
        announceArcade(award, rankBefore: rankBefore, reward: (award?.rankReward ?? 0) + achievementRanks)
        refreshDailyStatus(at: now)
        if !isInForeground { save() }
        return result
    }

    // MARK: Market

    /// New prices once the market moves, or a prestige has changed the run's token prices.
    func refreshMarket(at now: Date) {
        let scale = state.tokenPriceScale
        guard Market.tick(at: now) != market.tick || market.scale != scale else { return }
        market = MarketBoard(at: now, scale: scale)
    }

    // MARK: Toasts

    func show(_ toast: Toast) {
        toasts.append(toast)
        if toasts.count > 5 { toasts.removeFirst(toasts.count - 5) }
    }

    func dismiss(_ toast: Toast) {
        toasts.removeAll { $0.id == toast.id }
    }

    /// What a purchase popup measures from: idle income and a tap's worth, without boosts, and what
    /// a step walked from now on pays.
    var purchaseBaseline: (income: Double, tap: Double, step: Double) {
        (state.baseIdleIncome, state.baseTapValue, state.stepValue)
    }

    /// Adds a purchase to the popup: to the one on screen if the last purchase was under nine
    /// seconds ago, else to a new one measured from `before` (`purchaseBaseline` before buying).
    func notePurchase(_ name: String, count: Int = 1, effect: String? = nil, milestones: [String] = [],
                      goalCoins: Double = 0, highlight: PurchaseNote.Highlight? = nil, measure: PurchaseNote.Measure? = nil,
                      before: (income: Double, tap: Double, step: Double)) {
        let now = Date.now
        var note = purchaseNote.flatMap { now.timeIntervalSince($0.updatedAt) < PurchaseNote.lifetime ? $0 : nil }
            ?? PurchaseNote(incomeBefore: before.income, tapBefore: before.tap, stepBefore: before.step,
                            showsSteps: state.steps.isConnected, at: now)
        note.add(name, count: count, effect: effect, milestones: milestones, goalCoins: goalCoins,
                 highlight: highlight, measure: measure)
        note.incomeNow = state.baseIdleIncome
        note.tapNow = state.baseTapValue
        note.stepNow = state.stepValue
        note.updatedAt = now
        purchaseNote = note
    }

    /// Takes the purchase popup away: now, or (`ifUnchangedSince`) only if nothing was bought since.
    func dismissPurchaseNote(ifUnchangedSince date: Date? = nil) {
        guard let note = purchaseNote, date.map({ note.updatedAt == $0 }) ?? true else { return }
        purchaseNote = nil
    }

    // MARK: Saving

    @discardableResult
    func save() -> Bool {
        guard !isSaveLocked else { return false }
        state.countSave()
        do {
            try saves.save(state)
            lastSave = .now
            hasUnsavedChanges = false
            backups.backUp(state)
            cloudBackup.backUp(state)
            return true
        } catch {
            lastSave = .now // Retry on the normal schedule rather than every tick.
            if !hasReportedSaveError {
                hasReportedSaveError = true
                errorMessage = "Your progress couldn't be saved. \(error.localizedDescription)"
            }
            return false
        }
    }

    /// Tries the damaged save once more; if it reads now, the game carries on from it.
    func retryUnreadableSave() {
        guard let problem = unreadableSave else { return }
        if let saved = saves.restore(from: problem.backup) {
            replaceGame(with: saved)
            unreadableSave = nil
            isSaveLocked = false
            finishLoading()
        } else {
            unreadableSave = UnreadableSave(backup: problem.backup, attempts: problem.attempts + 1)
        }
    }

    /// Starts a new game after an unreadable save. The old file stays where it was set aside.
    func startOverAfterUnreadableSave() {
        guard unreadableSave != nil else { return }
        unreadableSave = nil
        replaceGame(with: GameState())
        isSaveLocked = false
        finishLoading()
        save()
    }

    /// Looks at a save from a newer version again (after an update, or the file was put back).
    func checkNewerSaveAgain() {
        guard let waiting = newerSave else { return }
        newerSave = nil
        loadIfLocked()
        // Still too new: counted, so the player sees it was looked at again.
        if let still = newerSave { newerSave = NewerSave(version: still.version, checks: waiting.checks + 1) }
    }

    /// Starts a new game in place of a save from a newer version, which is moved aside (never
    /// deleted) so a newer version can still open it.
    func startOverAfterNewerSave() {
        guard newerSave != nil else { return }
        guard saves.setAsideNewerSave() != nil else {
            // It's gone or moved meanwhile: look again rather than save over anything.
            checkNewerSaveAgain()
            return
        }
        newerSave = nil
        replaceGame(with: GameState())
        isSaveLocked = false
        finishLoading()
        save()
    }

    /// Carries on from `copy` (a save file, or a backup) in place of the game here. This
    /// iPhone keeps its Apple Health ledger, so no day's steps are paid twice. The game here is
    /// kept first as a snapshot in the backups, and the backups elsewhere are only replaced if
    /// they're earlier copies of the game restored (`SaveTransfer.conflict`).
    func importGame(_ copy: GameState) {
        if !isSaveLocked { backups.snapshot(state, before: .restore) }
        replaceGame(with: state.continuing(with: copy, at: .now))
        toasts = []
        clearAirdrop()
        welcomeBack = nil
        endCombo()
        scheduleAirdrop(from: .now)
        refreshDaily(at: .now, force: true)
        backups.backUp(state, force: true)
        cloudBackup.backUp(state, force: true)
        save()
        pushToWatch(force: true)
        shareBalance(force: true)
    }

    /// Starts over. The game here is kept first as a snapshot in the backups; the backups in a
    /// folder or iCloud stay until the player replaces them (a new game never does by itself).
    func resetGame() {
        if !isSaveLocked { backups.snapshot(state, before: .reset) }
        replaceGame(with: GameState())
        toasts = []
        clearAirdrop()
        welcomeBack = nil
        endCombo()
        scheduleAirdrop(from: .now)
        refreshDaily(at: .now, force: true)
        save()
        pushToWatch(force: true)
    }
}

/// A save made by a newer version of the app (`version`, its save version), left where it is.
struct NewerSave: Equatable {
    let version: Int
    /// Times "Check Again" has found it still too new.
    var checks = 0
}

/// A save that couldn't be read, kept aside under `backup`.
struct UnreadableSave: Equatable {
    let backup: URL
    /// Times "Try Again" has failed.
    var attempts = 0

    var fileName: String { backup.lastPathComponent }
}
