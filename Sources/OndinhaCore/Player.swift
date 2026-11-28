import Foundation

/// Plays a playlist one song after another. Owns the queue, the volume and what happens at the end of a song.
@MainActor
public final class Player {
    public typealias Loader = @MainActor (URL) throws -> any PlaybackTrack

    /// Pressing "previous" later than this into a song restarts it instead of going back.
    public static let restartThreshold: TimeInterval = 3
    public static let defaultVolume: Float = 0.8
    static let volumeKey = "volume"

    public private(set) var queue: [URL] = []
    public private(set) var index = 0
    public private(set) var track: (any PlaybackTrack)?

    /// Called after anything the UI shows has changed.
    public var onChange: (() -> Void)?
    /// Called for each song that couldn't be opened; it is skipped.
    public var onError: ((URL, any Error) -> Void)?

    private let loadTrack: Loader
    private let defaults: UserDefaults
    /// The next song, opened ahead of time so moving to it is instant.
    private var preloaded: (url: URL, track: any PlaybackTrack)?

    public init(defaults: UserDefaults = .standard, loader: @escaping Loader = { try AVTrack(url: $0) }) {
        self.defaults = defaults
        self.loadTrack = loader
        let saved = defaults.object(forKey: Self.volumeKey) != nil ? defaults.float(forKey: Self.volumeKey) : nil
        volume = Self.clamp(saved ?? Self.defaultVolume)
    }

    // MARK: State

    public var current: URL? { queue.indices.contains(index) ? queue[index] : nil }
    public var isPlaying: Bool { track?.isPlaying ?? false }
    public var duration: TimeInterval { track?.duration ?? 0 }
    public var hasNext: Bool { index + 1 < queue.count }

    /// Playback position, clamped to the song.
    public var time: TimeInterval {
        get { track?.currentTime ?? 0 }
        set {
            guard let track else { return }
            track.currentTime = min(max(newValue, 0), track.duration)
            onChange?()
        }
    }

    /// 0…1, remembered between launches.
    public var volume: Float {
        didSet {
            volume = Self.clamp(volume)
            track?.volume = volume
            defaults.set(volume, forKey: Self.volumeKey)
        }
    }

    // MARK: Commands

    /// Replaces the playlist with the given files and folders and starts playing.
    /// Returns `false` (and keeps playing what was there) if nothing playable was found.
    @discardableResult
    public func open(_ urls: [URL]) -> Bool {
        let songs = AudioFiles.playlist(from: urls)
        guard !songs.isEmpty else { return false }
        play(songs)
        return true
    }

    /// Replaces the playlist and starts playing at `position`.
    public func play(_ songs: [URL], startingAt position: Int = 0) {
        queue = songs
        index = min(max(position, 0), max(songs.count - 1, 0))
        startCurrent()
    }

    public func togglePlayPause() {
        guard let track else {
            if current != nil { startCurrent() }
            return
        }
        track.isPlaying ? track.pause() : track.play()
        onChange?()
    }

    public func play() { if !isPlaying { togglePlayPause() } }
    public func pause() { if isPlaying { togglePlayPause() } }

    public func next() {
        guard hasNext else { return }
        index += 1
        startCurrent()
    }

    public func previous() {
        guard index > 0, time <= Self.restartThreshold else {
            time = 0
            return
        }
        index -= 1
        startCurrent()
    }

    public func seek(by delta: TimeInterval) { time += delta }

    // MARK: Private

    /// Opens the song at `index` and plays it, skipping forward past any that fail to open.
    private func startCurrent() {
        track?.stop()
        track = nil
        while let url = current {
            do {
                let loaded = try takePreloaded(url) ?? loadTrack(url)
                loaded.volume = volume
                loaded.onFinish = { [weak self] in self?.trackDidFinish() }
                loaded.play()
                track = loaded
                break
            } catch {
                onError?(url, error)
                guard hasNext else { break }
                index += 1
            }
        }
        preloadNext()
        onChange?()
    }

    private func takePreloaded(_ url: URL) -> (any PlaybackTrack)? {
        defer { preloaded = nil }
        return preloaded?.url == url ? preloaded?.track : nil
    }

    /// Opens the following song now (headers parsed, buffers primed) instead of at the moment it's needed.
    /// A song that fails here is retried, and reported, when the player actually gets to it.
    private func preloadNext() {
        preloaded = nil
        guard hasNext else { return }
        let url = queue[index + 1]
        if let track = try? loadTrack(url) { preloaded = (url, track) }
    }

    private func trackDidFinish() {
        if hasNext {
            next()
        } else {
            // End of the playlist: rewind and stop, ready to play again.
            track?.stop()
            track?.currentTime = 0
            onChange?()
        }
    }

    private static func clamp(_ volume: Float) -> Float { min(max(volume, 0), 1) }
}
