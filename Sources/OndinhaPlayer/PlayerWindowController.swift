import AppKit
import OndinhaCore

/// The one and only window: logo, song info, transport and progress.
@MainActor
final class PlayerWindowController: NSWindowController {
    let player: Player

    private let titleLabel = NSTextField(labelWithString: "Ondinha")
    private let detailsLabel = NSTextField(labelWithString: "Drop music here or press ⌘O")
    private let elapsedLabel = NSTextField(labelWithString: "0:00")
    private let durationLabel = NSTextField(labelWithString: "0:00")
    private let progressBar = WaveBar()
    private let volumeBar = WaveBar()
    private let playButton = PlayButton()

    private lazy var nowPlaying = NowPlaying(player: player)
    private var progressTimer: Timer?
    private var metadata = TrackMetadata()
    private var metadataURL: URL?

    init(player: Player) {
        self.player = player
        super.init(window: PlayerWindow())
        window?.contentView = makeContent()
        (window as? PlayerWindow)?.keyHandler = { [weak self] in self?.handleKey($0) ?? false }

        player.onChange = { [weak self] in self?.refresh() }
        player.onError = { _, _ in NSSound.beep() }
        NotificationCenter.default.addObserver(self, selector: #selector(windowVisibilityChanged),
                                               name: NSWindow.didChangeOcclusionStateNotification, object: window)
        refresh()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    // MARK: Actions

    @objc func togglePlayPause() { player.togglePlayPause() }
    @objc func nextTrack() { player.next() }
    @objc func previousTrack() { player.previous() }
    @objc func volumeUp() { setVolume(player.volume + 0.1) }
    @objc func volumeDown() { setVolume(player.volume - 0.1) }

    func open(_ urls: [URL]) {
        if !player.open(urls) { NSSound.beep() }
        showWindow(nil)
    }

    private func setVolume(_ volume: Float) {
        player.volume = volume
        volumeBar.value = Double(player.volume)
    }

    /// Space, arrows. Returns whether the key was used.
    private func handleKey(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return false }
        switch event.specialKey {
        case .leftArrow?: player.seek(by: -5)
        case .rightArrow?: player.seek(by: 5)
        case .upArrow?: volumeUp()
        case .downArrow?: volumeDown()
        default:
            guard event.charactersIgnoringModifiers == " " else { return false }
            player.togglePlayPause()
        }
        return true
    }

    // MARK: Updating

    private func refresh() {
        playButton.isPlaying = player.isPlaying
        updateProgressTimer()
        guard let url = player.current else { return }
        if url != metadataURL { loadMetadata(for: url) }

        let summary = TrackSummary(url: url, metadata: metadata, format: player.track?.format,
                                   position: player.index + 1, count: player.queue.count)
        titleLabel.setText(summary.title)
        detailsLabel.setText(summary.details)
        window?.title = summary.title
        durationLabel.setText(TimeFormat.string(from: player.duration))
        updateProgress()
        nowPlaying.update(summary, artist: metadata.artist)
    }

    private func updateProgress() {
        if !progressBar.isDragging {
            progressBar.value = player.duration > 0 ? player.time / player.duration : 0
        }
        elapsedLabel.setText(TimeFormat.string(from: player.time))
    }

    /// The progress timer only runs while music plays and the window can be seen,
    /// so a paused, hidden or minimised player does no work at all.
    private func updateProgressTimer() {
        let visible = window?.occlusionState.contains(.visible) ?? false
        let needed = player.isPlaying && visible
        guard needed != (progressTimer != nil) else { return }
        progressTimer?.invalidate()
        progressTimer = nil
        guard needed else { return }
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateProgress() }
        }
        timer.tolerance = 0.1 // let macOS coalesce wake-ups
        RunLoop.main.add(timer, forMode: .common) // keep ticking while a menu is open
        progressTimer = timer
    }

    @objc private func windowVisibilityChanged() {
        updateProgressTimer()
        if progressTimer != nil { updateProgress() }
    }

    private func loadMetadata(for url: URL) {
        metadataURL = url
        metadata = TrackMetadata()
        Task {
            let loaded = await TrackMetadata.load(from: url)
            guard url == metadataURL else { return } // the song changed meanwhile
            metadata = loaded
            refresh()
        }
    }

    // MARK: Layout

    private func makeContent() -> NSView {
        let root = DropView()
        root.onDrop = { [weak self] in self?.open($0) }

        let logo = NSImageView(image: Brand.logo ?? NSImage())
        logo.imageScaling = .scaleProportionallyUpOrDown

        styleLabels()
        progressBar.onChange = { [weak self] fraction in
            guard let self else { return }
            player.time = fraction * player.duration
        }
        volumeBar.barHeight = 3
        volumeBar.value = Double(player.volume)
        volumeBar.onChange = { [weak self] in self?.player.volume = Float($0) }

        playButton.target = self
        playButton.action = #selector(togglePlayPause)

        let transport = NSStackView(views: [
            iconButton("backward.fill", label: "Previous", action: #selector(previousTrack)),
            playButton,
            iconButton("forward.fill", label: "Next", action: #selector(nextTrack)),
        ])
        transport.spacing = 14
        transport.setContentHuggingPriority(.required, for: .horizontal)
        transport.setContentCompressionResistancePriority(.required, for: .horizontal)

        let text = NSStackView(views: [titleLabel, detailsLabel])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 2

        let speaker = NSImageView(image: NSImage(systemSymbolName: "speaker.wave.2.fill",
                                                 accessibilityDescription: "Volume") ?? NSImage())
        speaker.contentTintColor = Brand.muted
        speaker.symbolConfiguration = .init(pointSize: 10, weight: .medium)
        let volume = NSStackView(views: [speaker, volumeBar])
        volume.spacing = 4

        let topRow = NSStackView(views: [text, NSView(), transport])
        let bottomRow = NSStackView(views: [elapsedLabel, progressBar, durationLabel, volume])
        bottomRow.spacing = 8
        bottomRow.setCustomSpacing(16, after: durationLabel)

        let column = NSStackView(views: [topRow, bottomRow])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 12

        for view in [logo, column] {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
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
            bottomRow.widthAnchor.constraint(equalTo: column.widthAnchor),
            volumeBar.widthAnchor.constraint(equalToConstant: 64),
        ])
        return root
    }

    private func styleLabels() {
        titleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = Brand.ink
        detailsLabel.font = .systemFont(ofSize: 11, weight: .medium)
        detailsLabel.textColor = Brand.muted
        for label in [titleLabel, detailsLabel] {
            label.lineBreakMode = .byTruncatingMiddle
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        }
        for label in [elapsedLabel, durationLabel] {
            label.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium)
            label.textColor = Brand.muted
            label.widthAnchor.constraint(equalToConstant: 38).isActive = true
        }
        durationLabel.alignment = .right
    }

    private func iconButton(_ symbol: String, label: String, action: Selector) -> NSButton {
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)?
            .withSymbolConfiguration(config) ?? NSImage()
        let button = NSButton(image: image, target: self, action: action)
        button.isBordered = false
        button.refusesFirstResponder = true
        button.contentTintColor = Brand.ink
        return button
    }
}

/// White, title-less window that passes unhandled keys to the controller.
private final class PlayerWindow: NSWindow {
    var keyHandler: ((NSEvent) -> Bool)?

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 480, height: 132),
                   styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                   backing: .buffered, defer: false)
        appearance = NSAppearance(named: .aqua)
        backgroundColor = Brand.background
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        isMovableByWindowBackground = true
        setFrameAutosaveName("OndinhaPlayer")
        if !setFrameUsingName("OndinhaPlayer") { center() }
    }

    override func keyDown(with event: NSEvent) {
        if keyHandler?(event) != true { super.keyDown(with: event) }
    }
}

private extension NSTextField {
    /// Skips the relayout that assigning an identical string would cause.
    func setText(_ text: String) {
        if stringValue != text { stringValue = text }
    }
}
