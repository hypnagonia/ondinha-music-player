import AVFoundation

/// One loaded song that can be played. The real one is `AVTrack`; tests use a fake.
@MainActor
public protocol PlaybackTrack: AnyObject {
    var duration: TimeInterval { get }
    var currentTime: TimeInterval { get set }
    var volume: Float { get set }
    var isPlaying: Bool { get }
    var format: AudioFormat { get }
    /// Called when the song plays to its end.
    var onFinish: (() -> Void)? { get set }

    func play()
    func pause()
    func stop()
}

/// `PlaybackTrack` backed by `AVAudioPlayer`, which streams from disk and decodes in hardware where it can.
@MainActor
public final class AVTrack: NSObject, PlaybackTrack {
    private let player: AVAudioPlayer
    public var onFinish: (() -> Void)?

    public init(url: URL) throws {
        player = try AVAudioPlayer(contentsOf: url)
        super.init()
        player.delegate = self
        player.prepareToPlay()
    }

    public var duration: TimeInterval { player.duration }
    public var isPlaying: Bool { player.isPlaying }
    public var format: AudioFormat {
        AudioFormat(sampleRate: player.format.sampleRate, channelCount: Int(player.format.channelCount))
    }
    public var currentTime: TimeInterval {
        get { player.currentTime }
        set { player.currentTime = newValue }
    }
    public var volume: Float {
        get { player.volume }
        set { player.volume = newValue }
    }

    public func play() { player.play() }
    public func pause() { player.pause() }
    public func stop() { player.stop() }
}

extension AVTrack: AVAudioPlayerDelegate {
    nonisolated public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in self?.onFinish?() }
    }
}
