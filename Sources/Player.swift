import AVFoundation
import AppKit

let supportedExtensions: Set<String> = ["mp3", "wav", "wave", "aif", "aiff", "aifc", "m4a", "aac", "flac", "caf"]

/// Thin wrapper over AVAudioPlayer with a simple queue.
final class Player: NSObject, AVAudioPlayerDelegate {
    private(set) var audio: AVAudioPlayer?
    private(set) var queue: [URL] = []
    private(set) var index = 0
    var onChange: (() -> Void)?

    var volume: Float = UserDefaults.standard.object(forKey: "volume") as? Float ?? 0.8 {
        didSet {
            volume = max(0, min(1, volume))
            audio?.volume = volume
            UserDefaults.standard.set(volume, forKey: "volume")
        }
    }

    var current: URL? { queue.indices.contains(index) ? queue[index] : nil }
    var isPlaying: Bool { audio?.isPlaying ?? false }
    var duration: TimeInterval { audio?.duration ?? 0 }
    var time: TimeInterval {
        get { audio?.currentTime ?? 0 }
        set { audio?.currentTime = max(0, min(newValue, duration)); onChange?() }
    }

    func load(_ urls: [URL]) {
        let files = Player.expand(urls)
        guard !files.isEmpty else { NSSound.beep(); return }
        queue = files
        index = 0
        start()
    }

    /// Files pass through; folders expand to their audio files in Finder order.
    static func expand(_ urls: [URL]) -> [URL] {
        let fm = FileManager.default
        var out: [URL] = []
        for url in urls {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                let items = fm.enumerator(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])?
                    .compactMap { $0 as? URL } ?? []
                out += items
                    .filter { supportedExtensions.contains($0.pathExtension.lowercased()) }
                    .sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
            } else if supportedExtensions.contains(url.pathExtension.lowercased()) {
                out.append(url)
            }
        }
        return out
    }

    private func start() {
        guard let url = current else { return }
        audio?.stop()
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.delegate = self
            p.volume = volume
            p.prepareToPlay()
            p.play()
            audio = p
            onChange?()
        } catch {
            audio = nil
            onChange?()
            NSSound.beep()
            if index + 1 < queue.count { index += 1; start() }
        }
    }

    func toggle() {
        guard let a = audio else { start(); return }
        if a.isPlaying { a.pause() } else { a.play() }
        onChange?()
    }

    func play() { if !isPlaying { toggle() } }
    func pause() { if isPlaying { toggle() } }

    func next() {
        guard index + 1 < queue.count else { return }
        index += 1
        start()
    }

    func previous() {
        if time > 3 || index == 0 { time = 0; return }
        index -= 1
        start()
    }

    func seek(by delta: TimeInterval) { time += delta }

    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully flag: Bool) {
        if index + 1 < queue.count {
            index += 1
            start()
        } else {
            p.currentTime = 0
            onChange?()
        }
    }
}
