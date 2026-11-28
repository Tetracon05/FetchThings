import DownloadKit
import Foundation

extension URL {
    /// The file path as people write it: `~/Downloads`, not `/Users/name/Downloads`. Shortened against the user's real
    /// home folder: in the sandbox `abbreviatingWithTildeInPath` only knows the app's container.
    var displayPath: String {
        let path = path(percentEncoded: false)
        let home = UserFolders.homePath
        if path == home || path == home + "/" { return "~" }
        if path.hasPrefix(home + "/") { return "~" + path.dropFirst(home.count) }
        return (path as NSString).abbreviatingWithTildeInPath
    }

    /// The file name this address names, the way the engine will save it: the last part of the path (already
    /// decoded by `URL`, so it must not be decoded again: `a%2541.txt` is `a%41.txt`), with control and
    /// right-to-left characters removed, or the host when the path names no file (`https://example.com/`).
    var displayFileName: String {
        FilenameSanitizer.sanitize(lastPathComponent, fallback: host(percentEncoded: false) ?? absoluteString)
    }

    /// The address without a `user:pass@` part, safe to show in a message.
    var withoutCredentials: URL {
        guard var parts = URLComponents(url: self, resolvingAgainstBaseURL: false), parts.user != nil || parts.password != nil else { return self }
        parts.user = nil
        parts.password = nil
        return parts.url ?? self
    }
}
