import SwiftUI
import CryptoClickerKit

/// The Settings tab: How to Play and Statistics first, then the game's settings. Footnotes use
/// full-size text: nothing here is small grey print.
struct SettingsView: View {
    /// Goes up by one each time another screen asks to open How to Play (the home screen's tip).
    var howToPlayRequests = 0
    @Environment(GameStore.self) private var store
    @AppStorage(Preferences.appearanceKey) private var appearance = Appearance.auto
    @AppStorage(Preferences.hapticsKey) private var haptics = true
    @AppStorage(Preferences.tapHapticStrengthKey) private var tapStrength = TapHapticStrength.strong
    @AppStorage(Preferences.soundsKey) private var sounds = false
    @AppStorage(Preferences.coinFinishKey) private var finish = CoinFinish.gold
    @AppStorage(Preferences.coinRimKey) private var rim = CoinRim.plain
    @AppStorage(Preferences.coinTapEffectKey) private var tapEffect = CoinTapEffect.none
    @AppStorage(Preferences.tapNumbersKey) private var tapNumbers = TapNumberStyle.classic
    @AppStorage(Preferences.tapRainKey) private var tapRain = TapRain.coins
    @AppStorage(Preferences.mineBackdropKey) private var mineBackdrop = AppTab.mine.standardBackdrop
    @AppStorage(Preferences.shopBackdropKey) private var shopBackdrop = AppTab.shop.standardBackdrop
    @AppStorage(Preferences.arcadeBackdropKey) private var arcadeBackdrop = AppTab.arcade.standardBackdrop
    @AppStorage(Preferences.trophiesBackdropKey) private var trophiesBackdrop = AppTab.trophies.standardBackdrop
    @AppStorage(Preferences.settingsBackdropKey) private var settingsBackdrop = AppTab.settings.standardBackdrop
    @AppStorage(Preferences.notifyMinersKey) private var notifyMiners = false
    @AppStorage(Preferences.notifyDailyKey) private var notifyDaily = false
    @AppStorage(Preferences.liveActivityKey) private var liveActivity = true
    @State private var showingHowToPlay = false
    @State private var handledHowToPlayRequests = 0
    @State private var confirmingReset = false
    @State private var notificationsDenied = false
    #if DEBUG
    @State private var showingTestingTools = false
    #endif

    var body: some View {
        let game = store.game
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        HowToPlayView()
                    } label: {
                        SettingsLinkLabel(title: "How to Play", detail: "Rules for every part of the game",
                                          symbol: "questionmark.circle.fill", color: Theme.accent)
                    }
                    NavigationLink {
                        StatsPage()
                    } label: {
                        SettingsLinkLabel(title: "Statistics", detail: "Income chart, records and your journey",
                                          symbol: "chart.bar.xaxis", color: .blue)
                    }
                }

                Section("Appearance") {
                    Picker("Theme", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.title).tag($0) }
                    }
                    NumberFormatPicker()
                }

                looksSection(game)

                Section("Feedback") {
                    Toggle("Haptics", isOn: $haptics)
                    if haptics {
                        Picker("Coin Tap Strength", selection: $tapStrength) {
                            ForEach(TapHapticStrength.allCases) { Text($0.title).tag($0) }
                        }
                    }
                    Toggle("Tap Sound", isOn: $sounds)
                }

                Section {
                    Toggle("When Miners Stop", isOn: $notifyMiners)
                        .onChange(of: notifyMiners) { _, isOn in checkPermission(isOn) { notifyMiners = false } }
                    Toggle("Daily Reward", isOn: $notifyDaily)
                        .onChange(of: notifyDaily) { _, isOn in checkPermission(isOn) { notifyDaily = false } }
                } header: {
                    SettingsHeader("Notifications", info: "When Offline Mining runs out (30 minutes or more), and when a daily reward is ready.")
                } footer: {
                    SettingsNote("Sent only while the game is closed.")
                }

                Section {
                    Toggle("Live Activity", isOn: $liveActivity)
                        .onChange(of: liveActivity) { _, _ in store.liveActivitySettingChanged() }
                } header: {
                    SettingsHeader("Lock Screen and Widgets", info: "The Live Activity shows your balance on the Lock Screen, in the Dynamic Island and in CarPlay while the game is closed.\n\nTo add the Balance widget, touch and hold the Home Screen, tap Edit, then Add Widget.")
                } footer: {
                    SettingsNote("There's a Balance widget too.")
                }

                difficultySection(game)

                healthSection(game)

                Section("Apple Watch") {
                    LabeledContent("Status", value: store.watchStatus.title)
                }

                Section {
                    LabeledContent("Version", value: Self.version)
                    #if DEBUG
                    Button("Testing Tools", systemImage: "ladybug") { showingTestingTools = true }
                    #endif
                } header: {
                    Text("About")
                } footer: {
                    #if DEBUG
                    SettingsNote("Testing Tools are only in builds run from Xcode.")
                    #endif
                }

                Section {
                    NavigationLink {
                        BackupView()
                    } label: {
                        Label("Backup and Save Files", systemImage: "clock.arrow.circlepath")
                    }
                    Button("Reset All Progress", role: .destructive) { confirmingReset = true }
                } header: {
                    Text("Progress")
                } footer: {
                    SettingsNote("Reset erases everything, prestige and achievements included.")
                }
            }
            // The same gap between every pair of sections, footer or not, and room above the
            // tab bar at the bottom.
            .listSectionSpacing(28)
            .contentMargins(.bottom, 24, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .background { PageBackground(page: .settings) }
            .navigationTitle("Settings")
            .navigationDestination(isPresented: $showingHowToPlay) { HowToPlayView() }
            .onAppear { showHowToPlayIfAsked() }
            .onChange(of: howToPlayRequests) { _, _ in showHowToPlayIfAsked() }
            // A centred alert, not a popover pointing at whichever row it lands near.
            .alert("Reset all progress?", isPresented: $confirmingReset) {
                Button("Reset Everything", role: .destructive) { store.resetGame() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This erases everything, prestige and achievements included. A snapshot is kept in Backup and Save Files.")
            }
            .alert("Notifications are off", isPresented: $notificationsDenied) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                Button("Not Now", role: .cancel) {}
            } message: {
                Text("Allow them for Crypto Clicker in the Settings app.")
            }
            #if DEBUG
            .sheet(isPresented: $showingTestingTools) { TestingToolsView() }
            #endif
        }
    }

    /// Opens How to Play once for each request from the home screen.
    private func showHowToPlayIfAsked() {
        guard handledHowToPlayRequests != howToPlayRequests else { return }
        handledHowToPlayRequests = howToPlayRequests
        showingHowToPlay = true
    }

    /// The three difficulties, one line each with what they change, the current one ticked. How
    /// switching works during a run is behind the ⓘ.
    /// The Mine tab's looks, each opening its picker. A look that's locked again (after a reset)
    /// shows as the one it falls back to.
    private func looksSection(_ game: GameState) -> some View {
        let progress = game.lookProgress
        let stars = progress.stars
        let unlocked = MineLooks.all.filter { $0.isUnlocked(by: progress) }.count
        let shownFinish = game.shown(finish)
        var note = "\(unlocked) of \(MineLooks.all.count) unlocked."
        if let next = MineLooks.nextStarUnlock(after: stars) {
            let more = next.starsNeeded - stars
            note += " \(more) more \(more == 1 ? "star" : "stars") for the \(next.title)."
        }
        return Section {
            NavigationLink {
                CoinFinishPicker()
            } label: {
                LabeledContent(LookKind.finish.title) {
                    HStack(spacing: 8) {
                        Text(shownFinish.name)
                        CoinArt(finish: shownFinish)
                            .frame(width: 24, height: 24)
                    }
                }
            }
            NavigationLink {
                CoinRimPicker()
            } label: {
                LabeledContent(LookKind.rim.title, value: game.shown(rim).name)
            }
            NavigationLink {
                CoinTapEffectPicker()
            } label: {
                LabeledContent(LookKind.tapEffect.title, value: game.shown(tapEffect).name)
            }
            NavigationLink {
                TapNumbersPicker()
            } label: {
                LabeledContent(LookKind.tapNumbers.title, value: game.shown(tapNumbers).name)
            }
            NavigationLink {
                TapRainPicker()
            } label: {
                LabeledContent(LookKind.rain.title, value: game.shown(tapRain).name)
            }
            NavigationLink {
                BackgroundPicker()
            } label: {
                LabeledContent(LookKind.background.title, value: backgroundsSummary(game))
            }
        } header: {
            SettingsHeader("Looks", info: "Achievement stars, prestiges and Offline Mining unlock looks. They change nothing else.")
        } footer: {
            SettingsNote(note)
        }
    }

    /// The background every page shows, or "Per page" when they differ.
    private func backgroundsSummary(_ game: GameState) -> String {
        let picked: [AppTab: MineBackdrop] = [.mine: mineBackdrop, .shop: shopBackdrop, .arcade: arcadeBackdrop,
                                              .trophies: trophiesBackdrop, .settings: settingsBackdrop]
        let shown = Set(AppTab.allCases.map { game.shownBackdrop(picked[$0] ?? $0.standardBackdrop, on: $0) })
        return shown.count == 1 ? shown.first?.name ?? "" : String(localized: "Per page")
    }

    private func difficultySection(_ game: GameState) -> some View {
        Section {
            DifficultyPicker(selected: game.difficulty) { store.setDifficulty($0) }
                .listRowInsets(EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10))
            if game.runPrestigeMultiplier < game.difficulty.prestigeMultiplier {
                let kept = Difficulty.allCases.first { $0.prestigeMultiplier == game.runPrestigeMultiplier } ?? .easy
                Label("This run keeps \(kept.name)'s prestige points until you prestige.", systemImage: "info.circle.fill")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.accent)
            }
        } header: {
            SettingsHeader("Difficulty", info: "A run's prestige points use the easiest difficulty picked since it began.")
        }
    }

    @ViewBuilder
    private func healthSection(_ game: GameState) -> some View {
        Section {
            if !store.canTrackSteps {
                Text("Apple Health isn't available on this device.")
                    .foregroundStyle(.subtext)
            } else if !game.areStepsUnlocked {
                LabeledContent("Unlocks after \(CoinFormat.grouped(Tuning.stepsUnlockTaps)) taps",
                               value: game.tapsUntilSteps == 0 ? "Done" : "\(CoinFormat.grouped(game.tapsUntilSteps)) to go")
                LabeledContent("And your first \(Tuning.stepsUnlockMiner.name)", value: game.hasStepsMiner ? "Done" : "Not yet")
            } else if game.steps.isConnected {
                let today = store.today
                LabeledContent("Each step pays", value: Self.coins(game.stepValue))
                if game.steps.todayKey == today {
                    LabeledContent("Today", value: "\(CoinFormat.grouped(game.steps.todaySteps)) steps")
                    if game.stepsPaidNextDay(today: today) {
                        LabeledContent("Pays tomorrow", value: "≈ \(Self.coins(game.pendingStepCoins(today: today)))")
                    }
                }
                LabeledContent("Steps walked", value: CoinFormat.grouped(game.stats.lifetimeSteps))
                if let lastSync = game.steps.lastSync {
                    LabeledContent("Last synced") {
                        Text(lastSync, style: .relative)
                    }
                }
                Button {
                    Task { await store.syncSteps(force: true) }
                } label: {
                    HStack {
                        Text("Sync Now")
                        Spacer()
                        if store.isSyncingSteps { ProgressView() }
                    }
                }
                .disabled(store.isSyncingSteps)
                Button("Stop Rewarding Steps", role: .destructive) { store.disconnectSteps() }
            } else {
                Button("Connect Apple Health") {
                    Task { await store.connectSteps() }
                }
            }
        } header: {
            SettingsHeader("Apple Health", info: "Steps from your iPhone and Apple Watch are combined, and each pays once.\n\nNo steps? Allow access in the Health app under Sharing › Apps › Crypto Clicker.")
        } footer: {
            SettingsNote(game.stepsPaidNextDay(today: store.today)
                         ? "Your first day's steps are paid tomorrow."
                         : "Steps are paid as you walk.")
        }
    }

    /// "1 coin", "250 coins", "1.2M coins".
    private static func coins(_ amount: Double) -> String {
        amount == 1 ? "1 coin" : "\(CoinFormat.short(amount)) coins"
    }

    /// Asks for permission when a reminder is switched on, and switches it back off if it's refused.
    private func checkPermission(_ isOn: Bool, revert: @escaping @MainActor () -> Void) {
        guard isOn else { return }
        Task {
            if await !store.requestNotificationPermission() {
                revert()
                notificationsDenied = true
            }
        }
    }

    private static let version: String = {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }()
}

extension WatchBridge.Status {
    var title: String {
        switch self {
        case .unsupported: "Not available"
        case .notPaired: "No watch paired"
        case .appNotInstalled: "App not installed"
        case .connected: "Connected"
        }
    }
}

/// A Settings footnote in full-size text with strong contrast, instead of the system's small grey.
struct SettingsNote: View {
    let text: Text

    init(_ text: LocalizedStringKey) {
        self.text = Text(text)
    }

    @_disfavoredOverload
    init<Content: StringProtocol>(_ text: Content) {
        self.text = Text(text)
    }

    var body: some View {
        text
            .font(.subheadline)
            .foregroundStyle(Theme.subtext)
            .textCase(nil)
            .padding(.top, 2)
    }
}

/// A row that opens a page: a colored icon, a title and a line about it.
private struct SettingsLinkLabel: View {
    let title: String
    let detail: String
    let symbol: String
    let color: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(color.gradient, in: .rect(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.subtext)
            }
        }
        .padding(.vertical, 2)
    }
}

/// The three difficulties side by side, with what each does to mining, prices and prestige points
/// in rows across them, and the one in use outlined. One a row when the text is too big for that.
private struct DifficultyPicker: View {
    let selected: Difficulty
    let pick: (Difficulty) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            table
            VStack(spacing: 12) {
                ForEach(Difficulty.allCases) { difficulty in
                    Button { pick(difficulty) } label: {
                        DifficultyRow(difficulty: difficulty, isSelected: difficulty == selected)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var table: some View {
        HStack(alignment: .top, spacing: 6) {
            VStack(alignment: .leading, spacing: 8) {
                // As tall as the columns' headers, so the rows line up.
                DifficultyBadge(difficulty: .normal, isSelected: false)
                    .hidden()
                    .fixedSize()
                    .frame(width: 0, alignment: .leading)
                ForEach(DifficultyEffect.allCases) { effect in
                    Text(effect.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.subtext)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .padding(.vertical, 10)
            .padding(.leading, 4)
            .accessibilityHidden(true)
            ForEach(Difficulty.allCases) { difficulty in
                let isSelected = difficulty == selected
                Button { pick(difficulty) } label: {
                    column(difficulty, isSelected: isSelected)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(difficulty.name)
                .accessibilityValue(DifficultyEffect.allCases.map { "\($0.name) \($0.text(for: difficulty))" }.joined(separator: ", "))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private func column(_ difficulty: Difficulty, isSelected: Bool) -> some View {
        VStack(spacing: 8) {
            DifficultyBadge(difficulty: difficulty, isSelected: isSelected)
            ForEach(DifficultyEffect.allCases) { effect in
                Text(effect.text(for: difficulty))
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(difficulty.color.opacity(isSelected ? 0.16 : 0.06))
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(difficulty.color, lineWidth: 2)
                    }
                }
        }
        .contentShape(.rect)
    }
}

/// What a difficulty changes, the rows of the difficulty picker.
private enum DifficultyEffect: CaseIterable, Identifiable {
    case mining, prices, prestige

    var id: Self { self }

    var name: String {
        switch self {
        case .mining: String(localized: "Mining")
        case .prices: String(localized: "Prices")
        case .prestige: String(localized: "Prestige")
        }
    }

    func text(for difficulty: Difficulty) -> String {
        switch self {
        case .mining: CoinFormat.multiplier(difficulty.productionMultiplier)
        case .prices: CoinFormat.multiplier(difficulty.costMultiplier)
        case .prestige: CoinFormat.multiplier(difficulty.prestigeMultiplier)
        }
    }
}

/// A difficulty's gauge and name, filled in its color when it's the one in use.
private struct DifficultyBadge: View {
    let difficulty: Difficulty
    let isSelected: Bool
    @ScaledMetric(relativeTo: .body) private var size = 34

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: difficulty.symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(isSelected ? .white : difficulty.color)
                .frame(width: size, height: size)
                .background(isSelected ? AnyShapeStyle(difficulty.color.gradient) : AnyShapeStyle(difficulty.color.opacity(0.15)), in: .circle)
            Text(difficulty.name)
                .font(.headline)
                .lineLimit(1)
        }
    }
}

/// One difficulty on a row of its own, for text too big for the picker's columns: its name and
/// what it does, in the same label and value pairs as the Arcade's records, ticked when it's the
/// one in use.
private struct DifficultyRow: View {
    let difficulty: Difficulty
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(difficulty.name)
                    .font(.headline)
                    .foregroundStyle(isSelected ? difficulty.color : .primary)
                RecordLine(facts: DifficultyEffect.allCases.map { RecordFact($0.name, $0.text(for: difficulty)) },
                           tint: difficulty.color)
            }
            Spacer(minLength: 8)
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

private extension Difficulty {
    var symbol: String {
        switch self {
        case .easy: "gauge.with.dots.needle.0percent"
        case .normal: "gauge.with.dots.needle.50percent"
        case .hard: "gauge.with.dots.needle.100percent"
        }
    }

    var color: Color {
        switch self {
        case .easy: .green
        case .normal: .blue
        case .hard: .red
        }
    }
}

/// A section header with an ⓘ at its end that explains the section in a popover, so the page
/// doesn't carry paragraphs.
struct SettingsHeader: View {
    let title: Text
    let info: Text
    @State private var isShowingInfo = false

    init(_ title: LocalizedStringKey, info: LocalizedStringKey) {
        self.title = Text(title)
        self.info = Text(info)
    }

    @_disfavoredOverload
    init<Title: StringProtocol, Info: StringProtocol>(_ title: Title, info: Info) {
        self.title = Text(title)
        self.info = Text(info)
    }

    var body: some View {
        HStack {
            title
            Spacer()
            Button {
                isShowingInfo = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minWidth: 32, minHeight: 32)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .textCase(nil)
            .accessibilityLabel(Text("About \(title)"))
            .popover(isPresented: $isShowingInfo) {
                VStack(alignment: .leading, spacing: 8) {
                    title
                        .font(.headline)
                    info
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // Full-strength text (black, or near-white in dark mode), not the section
                // header's grey that the popover would otherwise inherit.
                .foregroundStyle(Color.primary)
                .padding(16)
                .frame(width: 300, alignment: .leading)
                .presentationCompactAdaptation(.popover)
            }
        }
    }
}
