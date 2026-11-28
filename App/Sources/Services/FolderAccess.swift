import Foundation
import OSLog

private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.oguzkaragoz.FetchThings", category: "folders")

/// The folders outside Downloads that the user let FetchThings save into.
///
/// Under the App Sandbox a folder picked in an open panel can be written only until the app quits. To keep it, the app
/// stores a security-scoped bookmark of it and, at the next launch, resolves the bookmark and starts accessing the folder
/// again. That must happen before the engine loads, because loading resumes unfinished downloads at once. Downloads
/// itself needs none of this (its own entitlement covers it), and neither does the app's container.
///
/// Access applies to the whole process and to everything inside the folder, so the engine needs no change: once a
/// folder is open here, its plain-path `open`, `rename` and `remove` calls work.
@MainActor
final class FolderAccess {
    private static let key = "folderBookmarks"

    private let defaults: UserDefaults
    /// Bookmark data by the folder's canonical path (the same spelling the engine records in `destinationDirectory`).
    private var bookmarks: [String: Data]
    /// Folders whose access was started in this run, by canonical path. Kept open for the life of the app.
    private var open: [String: URL] = [:]

    init(defaults: UserDefaults) {
        self.defaults = defaults
        bookmarks = defaults.dictionary(forKey: Self.key)?.compactMapValues { $0 as? Data } ?? [:]
    }

    /// The spelling of a folder used as its key: symlinks resolved, as `DestinationResolver.canonical` does, so the
    /// container's `Downloads` link and the real folder are one folder.
    nonisolated static func canonicalPath(of folder: URL) -> String {
        folder.resolvingSymlinksInPath().standardizedFileURL.path(percentEncoded: false)
    }

    /// Whether `path` is `folder` or lies inside it.
    nonisolated static func path(_ path: String, isInside folder: String) -> Bool {
        path == folder || path.hasPrefix(folder.hasSuffix("/") ? folder : folder + "/")
    }

    /// The folders remembered, by canonical path.
    var rememberedFolders: Set<String> { Set(bookmarks.keys) }

    /// Keeps a folder the user just chose in an open panel (which hands the app a security-scoped URL): starts
    /// accessing it and stores a bookmark so it can be reopened at the next launch.
    func grant(_ url: URL) {
        let started = url.startAccessingSecurityScopedResource()
        let path = Self.canonicalPath(of: url)
        do {
            bookmarks[path] = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
            save()
        } catch {
            // The folder still works for this run; it will need to be chosen again after a relaunch.
            log.error("Could not keep access to a folder: \(error.localizedDescription, privacy: .public)")
        }
        if started {
            open[path]?.stopAccessingSecurityScopedResource()
            open[path] = url
        }
    }

    /// Reopens every remembered folder. Call before the engine loads. A bookmark that no longer resolves (the folder
    /// was deleted, or the volume is gone for good) is dropped; a stale one (the folder moved) is renewed.
    func restore() {
        var renewed: [String: Data] = [:]
        for (path, data) in bookmarks {
            var stale = false
            guard let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale) else {
                log.info("Dropped a folder bookmark that no longer resolves")
                continue
            }
            guard url.startAccessingSecurityScopedResource() else {
                // Possibly an unmounted volume: keep the bookmark for a later launch.
                renewed[path] = data
                continue
            }
            let current = Self.canonicalPath(of: url)
            open[current] = url
            if stale, let fresh = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil) {
                renewed[current] = fresh
            } else {
                renewed[path] = data
            }
        }
        if renewed != bookmarks {
            bookmarks = renewed
            save()
        }
    }

    /// Whether the app can be expected to write to `folder`: it is inside Downloads, inside the app's own container,
    /// or inside a folder remembered here. Without the sandbox every folder counts.
    func canWrite(to folder: URL) -> Bool {
        guard UserFolders.isSandboxed else { return true }
        let path = Self.canonicalPath(of: folder)
        let reachable = [UserFolders.downloadsPath, Self.canonicalPath(of: URL(filePath: NSHomeDirectory()))] + Array(bookmarks.keys)
        return reachable.contains { Self.path(path, isInside: $0) }
    }

    /// Forgets the folders that no download and no setting uses any more, so the list of folders the app can reach
    /// does not only ever grow. `inUse` holds canonical paths; a remembered folder that contains one of them stays.
    func forget(allExcept inUse: Set<String>) {
        let unused = bookmarks.keys.filter { folder in !inUse.contains { Self.path($0, isInside: folder) } }
        guard !unused.isEmpty else { return }
        for path in unused {
            bookmarks[path] = nil
            open.removeValue(forKey: path)?.stopAccessingSecurityScopedResource()
        }
        save()
    }

    private func save() {
        defaults.set(bookmarks, forKey: Self.key)
    }
}

/// The user's own folders, which under the App Sandbox are not where `NSHomeDirectory()` points (that is the app's
/// container).
enum UserFolders {
    static let isSandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil

    /// The user's real home folder.
    static let homePath: String = {
        if let entry = getpwuid(getuid()), let dir = entry.pointee.pw_dir { return String(cString: dir) }
        return NSHomeDirectory()
    }()

    /// `~/Downloads` in the real home folder, which the Downloads entitlement opens.
    static var downloadsPath: String {
        FolderAccess.canonicalPath(of: URL(filePath: homePath, directoryHint: .isDirectory).appending(path: "Downloads", directoryHint: .isDirectory))
    }
}
