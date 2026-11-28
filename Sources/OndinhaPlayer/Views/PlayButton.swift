import AppKit

/// The round dark play / pause button.
final class PlayButton: NSButton {
    var isPlaying = false {
        didSet {
            needsDisplay = true
            setAccessibilityLabel(isPlaying ? "Pause" : "Play")
        }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        isBordered = false
        title = ""
        refusesFirstResponder = true
        setAccessibilityLabel("Play")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override var intrinsicContentSize: NSSize { NSSize(width: 38, height: 38) }

    override func draw(_ dirtyRect: NSRect) {
        let fill = isHighlighted ? Brand.ink.blended(withFraction: 0.25, of: .white) ?? Brand.ink : Brand.ink
        fill.setFill()
        NSBezierPath(ovalIn: bounds.insetBy(dx: 1, dy: 1)).fill()

        let name = isPlaying ? "pause.fill" : "play.fill"
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .bold)
            .applying(.init(paletteColors: [.white]))
        guard let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(config) else { return }

        // A play triangle looks off-centre when centred mathematically; nudge it right.
        let opticalOffset: CGFloat = isPlaying ? 0 : 1.5
        symbol.draw(in: NSRect(x: bounds.midX - symbol.size.width / 2 + opticalOffset,
                               y: bounds.midY - symbol.size.height / 2,
                               width: symbol.size.width, height: symbol.size.height))
    }
}
