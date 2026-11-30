import Foundation
import UIKit
import CryptoClickerKit

/// Copies of the game kept as files, so progress survives a lost iPhone, a reinstall or a mistake,
/// without needing iCloud in the app:
///
/// - On this iPhone, in the app's own folder (On My iPhone › Crypto Clicker › Backups in the Files
///   app), made every ten minutes or so while playing and whenever the app leaves the screen:
///   the latest copy of each of the last three days, and the first of each of the last three
///   weeks, months and years (`BackupRotation`), twelve at most. The iPhone's own backup (iCloud or
///   a computer) includes them.
/// - Snapshots, beside them: the game as it was just before a restore or a reset replaced it, and
///   any copy in the picked folder or iCloud just before the player replaced it, so none of those
///   can lose a game. The latest three are kept.
/// - Optionally, in a folder the player picks in Files (iCloud Drive, another app's storage, a
///   drive), kept up to date the same way. The player grants that folder once; the app keeps a
///   bookmark to it.
///
/// Every copy is `SaveTransfer`'s, so Apple Health's data never goes in one, and an automatic copy
/// only ever replaces an earlier copy of the same game in the picked folder
/// (`SaveTransfer.conflict`): a copy further on, or of another game, waits for the player.
///
/// The files are read and written on a queue of their own, in order, never on the main thread: a
/// copy in iCloud Drive may have to download first, and the screen (or the app leaving it) mustn't
/// wait for that. The game is encoded here, on the main thread, so each copy is the game as it was.
@MainActor
final class GameBackups {
    /// A backup file, with what it holds and where it is.
    struct Entry: Identifiable, Equatable, Sendable {
        let url: URL
        let header: SaveTransfer.Header
        let place: Place
        /// Made on this iPhone.
        let isFromThisDevice: Bool
        var id: URL { url }
    }

    /// Where a backup is.
    enum Place: Equatable, Sendable {
        case folder
        /// A copy on this iPhone, kept for a day, week, month or year.
        case kept(BackupRotation.Period)
        /// A snapshot, and what it was taken before.
        case snapshot(SnapshotReason)
    }

    /// What a snapshot was taken before.
    enum SnapshotReason: String, CaseIterable, Sendable {
        /// The game here, before a restore or an imported save replaced it.
        case restore
        /// The game here, before a reset.
        case reset
        /// The copy in the picked folder, before the game here replaced it.
        case folderCopy = "folder copy"
        /// The copy in iCloud, before the game here replaced it.
        case iCloudCopy = "iCloud copy"
    }

    /// What happened to the last copy for the picked folder.
    enum FolderStatus: Equatable, Sendable {
        case none
        case backedUp(Date)
        /// The folder has a copy the game here mustn't replace by itself: left alone until the
        /// player restores it or chooses to replace it.
        case conflict(SaveTransfer.Conflict, SaveTransfer.Header)
        /// The folder couldn't be reached or written (moved, deleted, or offline).
        case failed(String)
    }

    /// The picked folder's copy, and why the game here doesn't replace it by itself.
    struct FolderConflict: Equatable, Sendable {
        let conflict: SaveTransfer.Conflict
        let entry: Entry
    }

    nonisolated static let folderFileName = "Crypto Clicker Backup.json"
    private nonisolated static let snapshotsKept = 3
    private static let interval: TimeInterval = 600

    /// This iPhone's id, so a copy made on another device can be told apart.
    let deviceID = BackupDevice.id
    private var lastBackup = Date.distantPast
    private(set) var folderStatus = FolderStatus.none
    private(set) var lastLocalBackup: Date?
    /// Where every file is read and written, one thing at a time.
    private let queue = DispatchQueue(label: "Crypto Clicker backups", qos: .utility)

    init() {
        let files = (try? FileManager.default.contentsOfDirectory(at: Self.localFolder, includingPropertiesForKeys: nil)) ?? []
        lastLocalBackup = files.filter { $0.pathExtension == "json" }.compactMap(Self.modified).max()
    }

    /// Backups/ in the app's Documents folder, which the Files app shows.
    nonisolated static var localFolder: URL {
        URL.documentsDirectory.appending(path: "Backups", directoryHint: .isDirectory)
    }

    var localFolder: URL { Self.localFolder }

    /// Backups/Snapshots/.
    private nonisolated static var snapshotFolder: URL {
        localFolder.appending(path: "Snapshots", directoryHint: .isDirectory)
    }

    // MARK: Backing up

    /// Copies `game`: at most every ten minutes, unless `force` (leaving the app, an import).
    func backUp(_ game: GameState, force: Bool = false) {
        let now = Date.now
        guard force || now.timeIntervalSince(lastBackup) >= Self.interval,
              let data = try? SaveTransfer.data(of: game, device: deviceID) else { return }
        lastBackup = now
        let folder = pickedFolder
        let device = deviceID
        // Leaving the app gives a few seconds to finish: this asks for them.
        let time = BackgroundTime("Back up the game")
        queue.async {
            let wroteLocal = Self.writeLocal(data, at: now)
            let status = folder.map { Self.writeToFolder(data, game: game, folder: $0, replacing: false, device: device, at: now) }
            Task { @MainActor in
                if wroteLocal { self.lastLocalBackup = now }
                if let status { self.folderStatus = status }
                time.end()
            }
        }
    }

    /// Today's copy (the latest of the day), and this week's, month's and year's the first time
    /// each backs up; then only three of each are kept (`BackupRotation`). Whether it was written.
    private nonisolated static func writeLocal(_ data: Data, at now: Date) -> Bool {
        let manager = FileManager.default
        let day = StepDay.key(for: now)
        var wrote = false
        do {
            try manager.createDirectory(at: localFolder, withIntermediateDirectories: true)
            for period in BackupRotation.Period.allCases {
                let file = localFolder.appending(path: BackupRotation.fileName(period, day: day))
                if BackupRotation.overwrites(period) || !manager.fileExists(atPath: file.path(percentEncoded: false)) {
                    try data.write(to: file, options: .atomic)
                }
            }
            wrote = true
        } catch {
            // Nothing to do but try again next time: the game's own save is untouched.
        }
        prune()
        return wrote
    }

    /// Daily copies from before periods were kept take the names they have now, then all but
    /// three of each period go. The snapshots are in their own folder.
    private nonisolated static func prune() {
        let manager = FileManager.default
        let path = localFolder.path(percentEncoded: false)
        guard let names = try? manager.contentsOfDirectory(atPath: path) else { return }
        for name in names {
            guard let renamed = BackupRotation.renamedFromBefore(name) else { continue }
            let target = localFolder.appending(path: renamed)
            if manager.fileExists(atPath: target.path(percentEncoded: false)) {
                try? manager.removeItem(at: localFolder.appending(path: name))
            } else {
                try? manager.moveItem(at: localFolder.appending(path: name), to: target)
            }
        }
        let remaining = (try? manager.contentsOfDirectory(atPath: path)) ?? []
        for name in BackupRotation.surplus(in: remaining) {
            try? manager.removeItem(at: localFolder.appending(path: name))
        }
    }

    // MARK: Snapshots

    /// Keeps `game` as it is now, before a restore or a reset replaces it. A game with nothing in
    /// it yet isn't worth one. Written before anything queued after it (the backup of the game
    /// that replaces it).
    func snapshot(_ game: GameState, before reason: SnapshotReason) {
        guard game.stats.lifetimeCoins > 0 || game.stats.prestiges > 0,
              let data = try? SaveTransfer.data(of: game, device: deviceID) else { return }
        let now = Date.now
        queue.async { _ = Self.keep(data, before: reason, at: now) }
    }

    /// Keeps a copy (as `SaveTransfer` wrote it) in the snapshots, once it's written: whether it was.
    func keep(_ data: Data, before reason: SnapshotReason) async -> Bool {
        let now = Date.now
        return await withCheckedContinuation { continuation in
            queue.async { continuation.resume(returning: Self.keep(data, before: reason, at: now)) }
        }
    }

    /// Writes a snapshot; only the latest three stay.
    private nonisolated static func keep(_ data: Data, before reason: SnapshotReason, at now: Date) -> Bool {
        let manager = FileManager.default
        do {
            try manager.createDirectory(at: snapshotFolder, withIntermediateDirectories: true)
            let file = snapshotFolder.appending(path: "\(stamp(now)) before \(reason.rawValue).json")
            try data.write(to: file, options: .atomic)
            let snapshots = try manager.contentsOfDirectory(at: snapshotFolder, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "json" }
                .sorted { $0.lastPathComponent > $1.lastPathComponent }
            for old in snapshots.dropFirst(snapshotsKept) { try? manager.removeItem(at: old) }
            return true
        } catch {
            return false
        }
    }

    /// "2026-11-26 14.03.22": sorts by time, and reads well in Files.
    private nonisolated static func stamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss"
        return formatter.string(from: date)
    }

    // MARK: The picked folder

    /// The folder the player picked for backups, if they did and it can still be found.
    var pickedFolder: URL? {
        guard let bookmark = UserDefaults.standard.data(forKey: Preferences.backupFolderKey) else { return nil }
        var isStale = false
        guard let url = try? URL(resolvingBookmarkData: bookmark, options: [], relativeTo: nil, bookmarkDataIsStale: &isStale) else {
            return nil
        }
        if isStale { remember(url) }
        return url
    }

    /// Where the picked folder is, for Settings: "iCloud Drive › Games".
    var pickedFolderName: String? {
        pickedFolder.map { $0.lastPathComponent }
    }

    /// Keeps `folder` (picked in Files) for backups, and backs up there now (unless it already
    /// has a copy the game here mustn't replace by itself).
    func useFolder(_ folder: URL, for game: GameState) {
        remember(folder)
        backUp(game, force: true)
    }

    /// Stops backing up to the picked folder (the copies already there stay).
    func forgetFolder() {
        UserDefaults.standard.removeObject(forKey: Preferences.backupFolderKey)
        folderStatus = .none
    }

    /// Replaces the picked folder's copy with `game`, as the player chose, after keeping that copy
    /// as a snapshot. Leaves it if the snapshot can't be made.
    func replaceFolderCopy(with game: GameState) {
        guard let folder = pickedFolder, let data = try? SaveTransfer.data(of: game, device: deviceID) else { return }
        let device = deviceID
        let now = Date.now
        lastBackup = now
        queue.async {
            let existing = Self.withAccess(to: folder) { Self.contents(of: folder.appending(path: Self.folderFileName)) }
            let status: FolderStatus = if let existing, !Self.keep(existing, before: .folderCopy, at: now) {
                .failed(String(localized: "The copy there couldn't be kept first, so it wasn't replaced."))
            } else {
                Self.writeToFolder(data, game: game, folder: folder, replacing: true, device: device, at: now)
            }
            Task { @MainActor in self.folderStatus = status }
        }
    }

    /// Why the picked folder's copy mustn't be replaced by `game` by itself, with the copy; nil if
    /// it may be (or there's none).
    func folderConflict(with game: GameState) async -> FolderConflict? {
        guard let folder = pickedFolder else { return nil }
        let device = deviceID
        let entry: Entry? = await withCheckedContinuation { continuation in
            queue.async {
                let file = folder.appending(path: Self.folderFileName)
                let header = Self.withAccess(to: folder) { Self.read(file) }
                continuation.resume(returning: header.map {
                    Entry(url: file, header: $0, place: .folder, isFromThisDevice: $0.device == device)
                })
            }
        }
        guard let entry, let conflict = SaveTransfer.conflict(replacing: entry.header, with: game, device: device) else { return nil }
        return FolderConflict(conflict: conflict, entry: entry)
    }

    private func remember(_ folder: URL) {
        let isScoped = folder.startAccessingSecurityScopedResource()
        defer { if isScoped { folder.stopAccessingSecurityScopedResource() } }
        if let bookmark = try? folder.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(bookmark, forKey: Preferences.backupFolderKey)
        }
    }

    /// Writes the copy to the picked folder: only over an earlier copy of this game, unless the
    /// player chose to replace it (`replacing`).
    private nonisolated static func writeToFolder(_ data: Data, game: GameState, folder: URL, replacing: Bool,
                                                  device: String, at now: Date) -> FolderStatus {
        withAccess(to: folder) {
            let file = folder.appending(path: folderFileName)
            if !replacing, let existing = read(file),
               let conflict = SaveTransfer.conflict(replacing: existing, with: game, device: device) {
                return .conflict(conflict, existing)
            }
            var problem: Error?
            var coordinationError: NSError?
            NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: &coordinationError) { url in
                do { try data.write(to: url, options: .atomic) } catch { problem = error }
            }
            if let failure = problem ?? coordinationError { return .failed(failure.localizedDescription) }
            return .backedUp(now)
        }
    }

    /// Runs `work` with access to the picked folder (granted once, through its bookmark).
    private nonisolated static func withAccess<Result>(to folder: URL?, _ work: () -> Result) -> Result {
        let isScoped = folder?.startAccessingSecurityScopedResource() ?? false
        defer { if isScoped { folder?.stopAccessingSecurityScopedResource() } }
        return work()
    }

    // MARK: Reading backups

    /// Every backup, newest first: the picked folder's, this iPhone's daily, weekly, monthly and
    /// yearly copies, and the snapshots.
    func entries() async -> [Entry] {
        let folder = pickedFolder
        let device = deviceID
        return await withCheckedContinuation { continuation in
            queue.async { continuation.resume(returning: Self.entries(folder: folder, device: device)) }
        }
    }

    private nonisolated static func entries(folder: URL?, device: String) -> [Entry] {
        var urls: [(URL, Place)] = []
        if let folder {
            urls.append((folder.appending(path: folderFileName), .folder))
        }
        let manager = FileManager.default
        // A day's copy before its week's, month's and year's, which are often the same copy.
        let local = (try? manager.contentsOfDirectory(at: localFolder, includingPropertiesForKeys: nil)) ?? []
        urls += BackupRotation.Period.allCases.flatMap { period in
            local.filter { BackupRotation.period(ofFileName: $0.lastPathComponent) == period }
                .sorted { $0.lastPathComponent > $1.lastPathComponent }
                .map { ($0, Place.kept(period)) }
        }
        let snapshots = (try? manager.contentsOfDirectory(at: snapshotFolder, includingPropertiesForKeys: nil)) ?? []
        urls += snapshots.filter { $0.pathExtension == "json" }.map { url in
            let name = url.deletingPathExtension().lastPathComponent
            let reason = SnapshotReason.allCases.first { name.hasSuffix("before \($0.rawValue)") } ?? .restore
            return (url, .snapshot(reason))
        }
        return withAccess(to: folder) {
            // The same copy in several places is listed once, by the first place it's in.
            var listed: [SaveTransfer.Header] = []
            return urls.compactMap { url, place -> Entry? in
                guard let header = read(url), !listed.contains(header) else { return nil }
                listed.append(header)
                return Entry(url: url, header: header, place: place, isFromThisDevice: header.device == device)
            }
            .sorted { $0.header.savedAt > $1.header.savedAt }
        }
    }

    /// The game in a backup.
    func game(in entry: Entry) async throws -> GameState {
        let folder = entry.place == .folder ? pickedFolder : nil
        let data: Data? = await withCheckedContinuation { continuation in
            queue.async { continuation.resume(returning: Self.withAccess(to: folder) { Self.contents(of: entry.url) }) }
        }
        guard let data else { throw SaveTransfer.ReadError.unreadable }
        return try SaveTransfer.game(from: data)
    }

    private nonisolated static func read(_ url: URL) -> SaveTransfer.Header? {
        contents(of: url).flatMap(SaveTransfer.header(of:))
    }

    /// A file's contents, read in turn with anything else using it (iCloud Drive, say).
    private nonisolated static func contents(of url: URL) -> Data? {
        var data: Data?
        var coordinationError: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { url in
            data = try? Data(contentsOf: url)
        }
        return data
    }

    private nonisolated static func modified(_ url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }
}

/// Time to finish file work after the app leaves the screen: asked for when the work starts and
/// given back when it's done, or when iOS says the time is up.
@MainActor
final class BackgroundTime: Sendable {
    private var task = UIBackgroundTaskIdentifier.invalid

    init(_ name: String) {
        task = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            MainActor.assumeIsolated { self?.end() }
        }
    }

    func end() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
}
