import AVFoundation
import AppKit
import MediaPlayer

// MARK: Brand

enum Brand {
    static func hex(_ v: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat(v >> 16 & 0xff) / 255, green: CGFloat(v >> 8 & 0xff) / 255,
                blue: CGFloat(v & 0xff) / 255, alpha: 1)
    }
    /// The logo's rainbow, outer to inner.
    static let wave = [hex(0x65bcfb), hex(0xc663e7), hex(0xe94766), hex(0xfca236), hex(0xfcde73)]
    static let ink = hex(0x2b2a27)
    static let muted = hex(0x8a8678)
    static let track = hex(0xeee8da)
    static let background = NSColor.white
    static var logo: NSImage? { Bundle.main.image(forResource: "logo") }
}

// MARK: Views

/// White background that accepts dropped files/folders anywhere in the window.
final class DropView: NSView {
    var onDrop: (([URL]) -> Void)?
    private var highlighted = false { didSet { needsDisplay = true } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirtyRect: NSRect) {
        Brand.background.setFill()
        bounds.fill()
        if highlighted {
            let p = NSBezierPath(roundedRect: bounds.insetBy(dx: 4, dy: 4), xRadius: 10, yRadius: 10)
            p.lineWidth = 2
            p.setLineDash([6, 4], count: 2, phase: 0)
            Brand.wave[0].setStroke()
            p.stroke()
        }
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { highlighted = true; return .copy }
    override func draggingExited(_ sender: NSDraggingInfo?) { highlighted = false }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        highlighted = false
        let urls = sender.draggingPasteboard.readObjects(
            forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        onDrop?(urls)
        return !urls.isEmpty
    }

    override var mouseDownCanMoveWindow: Bool { true }
}

/// Thin bar filled with the logo's rainbow. Click or drag to set the value.
final class WaveBar: NSView {
    var value: Double = 0 { didSet { needsDisplay = true } }   // 0...1
    var onChange: ((Double) -> Void)?
    var barHeight: CGFloat = 5
    private(set) var isDragging = false
    private var hovering = false { didSet { needsDisplay = true } }
    private let gradient = NSGradient(colors: Brand.wave)!

    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: 16) }
    override var mouseDownCanMoveWindow: Bool { false }

    override func updateTrackingAreas() {
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways],
                                       owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }

    override func draw(_ dirtyRect: NSRect) {
        let knob: CGFloat = 12
        let track = NSRect(x: knob / 2, y: (bounds.height - barHeight) / 2,
                           width: bounds.width - knob, height: barHeight)
        let r = barHeight / 2
        Brand.track.setFill()
        NSBezierPath(roundedRect: track, xRadius: r, yRadius: r).fill()

        let v = max(0, min(1, value))
        let filled = NSRect(x: track.minX, y: track.minY, width: track.width * v, height: track.height)
        if filled.width > 0 {
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(roundedRect: filled, xRadius: r, yRadius: r).addClip()
            gradient.draw(in: track, angle: 0) // full-width gradient, revealed as it fills
            NSGraphicsContext.restoreGraphicsState()
        }

        if hovering || isDragging {
            let c = NSPoint(x: track.minX + track.width * v, y: bounds.midY)
            let k = NSRect(x: c.x - knob / 2, y: c.y - knob / 2, width: knob, height: knob)
            let shadow = NSShadow()
            shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
            shadow.shadowBlurRadius = 3
            shadow.shadowOffset = NSSize(width: 0, height: -1)
            NSGraphicsContext.saveGraphicsState()
            shadow.set()
            NSColor.white.setFill()
            NSBezierPath(ovalIn: k).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    private func update(_ event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        value = max(0, min(1, (p.x - 6) / max(1, bounds.width - 12)))
        onChange?(value)
    }

    override func mouseDown(with event: NSEvent) { isDragging = true; update(event) }
    override func mouseDragged(with event: NSEvent) { update(event) }
    override func mouseUp(with event: NSEvent) { isDragging = false; needsDisplay = true }
}

/// Round dark button with a white SF Symbol: the main play/pause control.
final class RoundButton: NSButton {
    var symbol = "play.fill" { didSet { needsDisplay = true } }
    override var intrinsicContentSize: NSSize { NSSize(width: 38, height: 38) }

    override func draw(_ dirtyRect: NSRect) {
        let circle = bounds.insetBy(dx: 1, dy: 1)
        (isHighlighted ? Brand.ink.blended(withFraction: 0.25, of: .white)! : Brand.ink).setFill()
        NSBezierPath(ovalIn: circle).fill()
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .bold)
            .applying(.init(paletteColors: [.white]))
        guard let img = NSImage(systemSymbolName: symbol, accessibilityDescription: symbol)?
            .withSymbolConfiguration(config) else { return }
        // Optical centring: nudge the play triangle right.
        let dx: CGFloat = symbol == "play.fill" ? 1.5 : 0
        img.draw(in: NSRect(x: bounds.midX - img.size.width / 2 + dx, y: bounds.midY - img.size.height / 2,
                            width: img.size.width, height: img.size.height))
    }
}

// MARK: Window

final class PlayerWindowController: NSWindowController {
    let player: Player

    private let titleLabel = NSTextField(labelWithString: "Ondinha")
    private let infoLabel = NSTextField(labelWithString: "Drop audio here or press ⌘O")
    private let elapsedLabel = NSTextField(labelWithString: "0:00")
    private let totalLabel = NSTextField(labelWithString: "0:00")
    private let progress = WaveBar()
    private let volumeBar = WaveBar()
    private let playButton = RoundButton()
    private var timer: Timer?
    private var metaTitle: String?
    private var metaArtist: String?
    private var metaURL: URL?

    init(player: Player) {
        self.player = player
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 132),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        window.backgroundColor = Brand.background
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.setFrameAutosaveName("OndinhaPlayer")
        if !window.setFrameUsingName("OndinhaPlayer") { window.center() }
        super.init(window: window)
        buildUI()
        player.onChange = { [weak self] in self?.refresh() }
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        timer?.tolerance = 0.1
        setupRemoteCommands()
        refresh()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func symbolButton(_ name: String, _ action: Selector) -> NSButton {
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: name)?.withSymbolConfiguration(config)
        let b = NSButton(image: image ?? NSImage(), target: self, action: action)
        b.isBordered = false
        b.refusesFirstResponder = true
        b.contentTintColor = Brand.ink
        return b
    }

    private func buildUI() {
        let root = DropView(frame: window!.contentView!.bounds)
        root.onDrop = { [weak self] in self?.player.load($0) }
        window!.contentView = root

        let logo = NSImageView(image: Brand.logo ?? NSImage())
        logo.imageScaling = .scaleProportionallyUpOrDown
        logo.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = Brand.ink
        titleLabel.lineBreakMode = .byTruncatingMiddle
        infoLabel.font = .systemFont(ofSize: 11, weight: .medium)
        infoLabel.textColor = Brand.muted
        infoLabel.lineBreakMode = .byTruncatingTail
        for l in [titleLabel, infoLabel] {
            l.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        }
        for l in [elapsedLabel, totalLabel] {
            l.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium)
            l.textColor = Brand.muted
            l.widthAnchor.constraint(equalToConstant: 38).isActive = true
        }
        elapsedLabel.alignment = .left
        totalLabel.alignment = .right

        progress.onChange = { [weak self] v in
            guard let self else { return }
            self.player.time = v * self.player.duration
        }
        volumeBar.barHeight = 3
        volumeBar.value = Double(player.volume)
        volumeBar.onChange = { [weak self] v in self?.player.volume = Float(v) }
        volumeBar.widthAnchor.constraint(equalToConstant: 64).isActive = true

        playButton.target = self
        playButton.action = #selector(togglePlay)
        playButton.isBordered = false
        playButton.refusesFirstResponder = true
        playButton.title = ""

        let prev = symbolButton("backward.fill", #selector(previousTrack))
        let next = symbolButton("forward.fill", #selector(nextTrack))
        let speaker = NSImageView(image: NSImage(systemSymbolName: "speaker.wave.2.fill", accessibilityDescription: nil)!)
        speaker.contentTintColor = Brand.muted
        speaker.symbolConfiguration = .init(pointSize: 10, weight: .medium)

        let text = NSStackView(views: [titleLabel, infoLabel])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 2

        let transport = NSStackView(views: [prev, playButton, next])
        transport.spacing = 14
        let volume = NSStackView(views: [speaker, volumeBar])
        volume.spacing = 4

        let topRow = NSStackView(views: [text, NSView(), transport])
        topRow.distribution = .fill
        text.setContentHuggingPriority(.defaultLow, for: .horizontal)
        transport.setContentHuggingPriority(.required, for: .horizontal)
        transport.setContentCompressionResistancePriority(.required, for: .horizontal)

        let timeRow = NSStackView(views: [elapsedLabel, progress, totalLabel, volume])
        timeRow.spacing = 8
        timeRow.setCustomSpacing(16, after: totalLabel)

        let column = NSStackView(views: [topRow, timeRow])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 12

        for v in [logo, column] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(v)
        }
        NSLayoutConstraint.activate([
            logo.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 20),
            logo.centerYAnchor.constraint(equalTo: column.centerYAnchor),
            logo.widthAnchor.constraint(equalToConstant: 64),
            logo.heightAnchor.constraint(equalToConstant: 64),
            column.leadingAnchor.constraint(equalTo: logo.trailingAnchor, constant: 16),
            column.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -20),
            column.topAnchor.constraint(equalTo: root.topAnchor, constant: 34),
            topRow.widthAnchor.constraint(equalTo: column.widthAnchor),
            timeRow.widthAnchor.constraint(equalTo: column.widthAnchor),
        ])
    }

    // MARK: State

    private func format(_ t: TimeInterval) -> String {
        guard t.isFinite, t >= 0 else { return "0:00" }
        let s = Int(t.rounded(.down))
        return s >= 3600
            ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
            : String(format: "%d:%02d", s / 60, s % 60)
    }

    private func refresh() {
        playButton.symbol = player.isPlaying ? "pause.fill" : "play.fill"
        guard let url = player.current else { return }
        if metaURL != url { loadMetadata(url) }

        let name = metaTitle ?? url.deletingPathExtension().lastPathComponent
        titleLabel.stringValue = name
        window?.title = name

        var info: [String] = []
        if let artist = metaArtist { info.append(artist) }
        info.append(url.pathExtension.uppercased())
        if let fmt = player.audio?.format {
            info.append(String(format: "%g kHz", fmt.sampleRate / 1000))
            info.append(fmt.channelCount == 1 ? "mono" : fmt.channelCount == 2 ? "stereo" : "\(fmt.channelCount) ch")
        }
        if player.queue.count > 1 { info.append("\(player.index + 1) / \(player.queue.count)") }
        infoLabel.stringValue = info.joined(separator: " · ")

        totalLabel.stringValue = format(player.duration)
        tick(force: true)
        updateNowPlaying()
    }

    private func tick(force: Bool = false) {
        guard force || player.isPlaying else { return }
        if !progress.isDragging {
            progress.value = player.duration > 0 ? player.time / player.duration : 0
        }
        elapsedLabel.stringValue = format(player.time)
    }

    private func loadMetadata(_ url: URL) {
        metaURL = url
        metaTitle = nil
        metaArtist = nil
        Task { [weak self] in
            let items = (try? await AVURLAsset(url: url).load(.commonMetadata)) ?? []
            var title: String?, artist: String?
            for item in items {
                guard let value = try? await item.load(.stringValue), !value.isEmpty else { continue }
                if item.commonKey == .commonKeyTitle { title = value }
                if item.commonKey == .commonKeyArtist { artist = value }
            }
            await MainActor.run {
                guard let self, self.metaURL == url else { return }
                self.metaTitle = title
                self.metaArtist = artist
                self.refresh()
            }
        }
    }

    // MARK: Actions

    @objc func togglePlay() { player.toggle() }
    @objc func nextTrack() { player.next() }
    @objc func previousTrack() { player.previous() }
    @objc func seekForward() { player.seek(by: 5) }
    @objc func seekBackward() { player.seek(by: -5) }
    @objc func volumeUp() { setVolume(player.volume + 0.1) }
    @objc func volumeDown() { setVolume(player.volume - 0.1) }

    private func setVolume(_ v: Float) {
        player.volume = v
        volumeBar.value = Double(player.volume)
    }

    // MARK: Media keys / Control Center

    private func setupRemoteCommands() {
        let c = MPRemoteCommandCenter.shared()
        c.togglePlayPauseCommand.addTarget { [weak self] _ in self?.player.toggle(); return .success }
        c.playCommand.addTarget { [weak self] _ in self?.player.play(); return .success }
        c.pauseCommand.addTarget { [weak self] _ in self?.player.pause(); return .success }
        c.nextTrackCommand.addTarget { [weak self] _ in self?.player.next(); return .success }
        c.previousTrackCommand.addTarget { [weak self] _ in self?.player.previous(); return .success }
        c.changePlaybackPositionCommand.addTarget { [weak self] e in
            guard let e = e as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self?.player.time = e.positionTime
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let url = player.current else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: metaTitle ?? url.deletingPathExtension().lastPathComponent,
            MPMediaItemPropertyPlaybackDuration: player.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: player.time,
            MPNowPlayingInfoPropertyPlaybackRate: player.isPlaying ? 1.0 : 0.0,
        ]
        if let artist = metaArtist { info[MPMediaItemPropertyArtist] = artist }
        if let logo = Brand.logo {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: logo.size) { _ in logo }
        }
        let center = MPNowPlayingInfoCenter.default()
        center.nowPlayingInfo = info
        center.playbackState = player.isPlaying ? .playing : .paused
    }
}
