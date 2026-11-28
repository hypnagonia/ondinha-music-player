import AppKit

/// A thin bar that fills with the logo's rainbow. Click or drag to change it.
final class WaveBar: NSView {
    /// 0…1
    var value: Double = 0 {
        didSet {
            // Redraw only when the fill moves by at least half a pixel.
            if abs(value - oldValue) * trackRect.width >= 0.5 || value == 0 || value == 1 { needsDisplay = true }
        }
    }
    var onChange: ((Double) -> Void)?
    var barHeight: CGFloat = 5
    private(set) var isDragging = false

    private var isHovered = false {
        didSet { needsDisplay = true }
    }
    private let knobSize: CGFloat = 12
    private let gradient = NSGradient(colors: Brand.wave)!

    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: 16) }
    override var mouseDownCanMoveWindow: Bool { false }

    // MARK: Drawing

    private var trackRect: NSRect {
        NSRect(x: knobSize / 2, y: (bounds.height - barHeight) / 2,
               width: bounds.width - knobSize, height: barHeight)
    }

    override func draw(_ dirtyRect: NSRect) {
        let track = trackRect
        let radius = barHeight / 2
        let fraction = min(max(value, 0), 1)

        Brand.track.setFill()
        NSBezierPath(roundedRect: track, xRadius: radius, yRadius: radius).fill()

        var filled = track
        filled.size.width *= fraction
        if filled.width > 0 {
            // Draw the full-width gradient and reveal it as the bar fills, so colours stay put.
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(roundedRect: filled, xRadius: radius, yRadius: radius).addClip()
            gradient.draw(in: track, angle: 0)
            NSGraphicsContext.restoreGraphicsState()
        }

        if isHovered || isDragging {
            drawKnob(at: NSPoint(x: filled.maxX, y: bounds.midY))
        }
    }

    private func drawKnob(at center: NSPoint) {
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
        shadow.shadowBlurRadius = 3
        shadow.shadowOffset = NSSize(width: 0, height: -1)

        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        NSColor.white.setFill()
        NSBezierPath(ovalIn: NSRect(x: center.x - knobSize / 2, y: center.y - knobSize / 2,
                                    width: knobSize, height: knobSize)).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    // MARK: Mouse

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways],
                                       owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) { isHovered = true }
    override func mouseExited(with event: NSEvent) { isHovered = false }

    override func mouseDown(with event: NSEvent) {
        isDragging = true
        setValue(from: event)
    }

    override func mouseDragged(with event: NSEvent) { setValue(from: event) }

    override func mouseUp(with event: NSEvent) {
        isDragging = false
        needsDisplay = true
    }

    private func setValue(from event: NSEvent) {
        let x = convert(event.locationInWindow, from: nil).x
        let track = trackRect
        value = min(max((x - track.minX) / max(track.width, 1), 0), 1)
        onChange?(value)
    }
}
