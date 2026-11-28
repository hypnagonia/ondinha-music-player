import Foundation

/// The two lines of text shown for the current song.
public struct TrackSummary: Equatable, Sendable {
    /// Song title from its tags, or the file name.
    public let title: String
    /// e.g. `Artist · MP3 · 44.1 kHz · stereo · 2 / 9`
    public let details: String

    public init(url: URL, metadata: TrackMetadata = .init(), format: AudioFormat? = nil,
                position: Int = 1, count: Int = 1) {
        title = metadata.title ?? url.deletingPathExtension().lastPathComponent

        var parts: [String] = []
        if let artist = metadata.artist { parts.append(artist) }
        if !url.pathExtension.isEmpty { parts.append(url.pathExtension.uppercased()) }
        if let format {
            parts.append(Self.kilohertz(format.sampleRate))
            parts.append(Self.channels(format.channelCount))
        }
        if count > 1 { parts.append("\(position) / \(count)") }
        details = parts.joined(separator: " · ")
    }

    /// `44100` → `44.1 kHz`, `48000` → `48 kHz`.
    static func kilohertz(_ hertz: Double) -> String {
        String(format: "%g kHz", hertz / 1000)
    }

    static func channels(_ count: Int) -> String {
        switch count {
        case 1: "mono"
        case 2: "stereo"
        default: "\(count) ch"
        }
    }
}

public struct AudioFormat: Equatable, Sendable {
    public let sampleRate: Double
    public let channelCount: Int

    public init(sampleRate: Double, channelCount: Int) {
        self.sampleRate = sampleRate
        self.channelCount = channelCount
    }
}
