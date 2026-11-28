import AVFoundation

/// Title and artist read from a file's tags (ID3, iTunes, AIFF…).
public struct TrackMetadata: Equatable, Sendable {
    public let title: String?
    public let artist: String?

    /// Blank values count as missing.
    public init(title: String? = nil, artist: String? = nil) {
        self.title = title.flatMap(Self.clean)
        self.artist = artist.flatMap(Self.clean)
    }

    public static func load(from url: URL) async -> TrackMetadata {
        let items = (try? await AVURLAsset(url: url).load(.commonMetadata)) ?? []
        var title: String?
        var artist: String?
        for item in items {
            switch item.commonKey {
            case .commonKeyTitle?: title = try? await item.load(.stringValue)
            case .commonKeyArtist?: artist = try? await item.load(.stringValue)
            default: continue
            }
        }
        return TrackMetadata(title: title, artist: artist)
    }

    private static func clean(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
