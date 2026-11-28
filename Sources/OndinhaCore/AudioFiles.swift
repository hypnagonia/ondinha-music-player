import Foundation

/// Decides which files the player can open and turns dropped files and folders into a playlist.
public enum AudioFiles {
    /// File extensions the player opens, lowercase.
    public static let extensions: Set<String> = [
        "mp3", "wav", "wave", "aif", "aiff", "aifc", "m4a", "aac", "flac", "caf",
    ]

    public static func isSupported(_ url: URL) -> Bool {
        extensions.contains(url.pathExtension.lowercased())
    }

    /// Builds a playlist from what the user opened.
    ///
    /// Files keep the order they were given in; unsupported and missing files are dropped.
    /// Folders are searched recursively (hidden items skipped), and their songs are sorted
    /// the way Finder sorts them, so `2 Song` comes before `10 Song`.
    public static func playlist(from urls: [URL], fileManager: FileManager = .default) -> [URL] {
        urls.flatMap { url -> [URL] in
            var isDirectory: ObjCBool = false
            guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory) else { return [] }
            guard isDirectory.boolValue else { return isSupported(url) ? [url] : [] }
            return songs(in: url, fileManager: fileManager)
        }
    }

    private static func songs(in folder: URL, fileManager: FileManager) -> [URL] {
        let items = fileManager.enumerator(at: folder, includingPropertiesForKeys: nil,
                                           options: [.skipsHiddenFiles, .skipsPackageDescendants])
        return (items?.allObjects as? [URL] ?? [])
            .filter(isSupported)
            .sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
    }
}
