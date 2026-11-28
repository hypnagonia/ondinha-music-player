import AVFoundation
import Foundation
@testable import OndinhaCore

/// In-memory `PlaybackTrack` so player logic can be tested without audio hardware.
@MainActor
final class FakeTrack: PlaybackTrack {
    let url: URL
    var duration: TimeInterval
    var currentTime: TimeInterval = 0
    var volume: Float = 1
    private(set) var isPlaying = false
    private(set) var stopCount = 0
    var format = AudioFormat(sampleRate: 44_100, channelCount: 2)
    var onFinish: (() -> Void)?

    init(url: URL, duration: TimeInterval) {
        self.url = url
        self.duration = duration
    }

    func play() { isPlaying = true }
    func pause() { isPlaying = false }
    func stop() { isPlaying = false; stopCount += 1 }

    /// Simulates the song reaching its end.
    func finish() {
        currentTime = duration
        isPlaying = false
        onFinish?()
    }
}

struct UnreadableFile: Error {}

/// A player wired to fake tracks. Files named `broken*` fail to load.
@MainActor
final class PlayerHarness {
    let defaults: UserDefaults
    private(set) var loaded: [FakeTrack] = []
    private(set) var errors: [URL] = []
    private(set) var changes = 0
    lazy var player = makePlayer()

    init(defaults: UserDefaults = .isolated()) {
        self.defaults = defaults
    }

    var track: FakeTrack? { player.track as? FakeTrack }

    func makePlayer() -> Player {
        let player = Player(defaults: defaults) { [unowned self] url in
            if url.lastPathComponent.hasPrefix("broken") { throw UnreadableFile() }
            let track = FakeTrack(url: url, duration: 180)
            loaded.append(track)
            return track
        }
        player.onError = { [unowned self] url, _ in errors.append(url) }
        player.onChange = { [unowned self] in changes += 1 }
        return player
    }
}

func songs(_ names: String...) -> [URL] {
    names.map { URL(fileURLWithPath: "/music/\($0)") }
}

extension UserDefaults {
    /// A throwaway defaults domain so tests never touch the real app settings.
    static func isolated() -> UserDefaults {
        let name = "OndinhaTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}

/// A temporary folder that deletes itself.
final class TemporaryFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("OndinhaTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    @discardableResult
    func file(_ path: String, contents: Data = Data()) throws -> URL {
        let file = url.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try contents.write(to: file)
        return file
    }

    /// Writes a real, silent 16-bit WAV file.
    func wav(_ name: String, seconds: Double, sampleRate: Double = 44_100, channels: AVAudioChannelCount = 2) throws -> URL {
        let file = url.appendingPathComponent(name)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: channels)!
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: channels,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
        ]
        let output = try AVAudioFile(forWriting: file, settings: settings)
        let frames = AVAudioFrameCount(seconds * sampleRate)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        try output.write(from: buffer)
        return file
    }
}
