import AppKit

/// Ondinha's colours and logo.
@MainActor
enum Brand {
    /// The logo's rainbow, outer band to inner.
    static let wave = [rgb(0x65BCFB), rgb(0xC663E7), rgb(0xE94766), rgb(0xFCA236), rgb(0xFCDE73)]
    static let ink = rgb(0x2B2A27)
    static let muted = rgb(0x8A8678)
    static let track = rgb(0xEEE8DA)
    static let background = NSColor.white

    /// Decoded once and shared.
    static let logo: NSImage? = Bundle.main.image(forResource: "logo")

    private static func rgb(_ hex: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255,
                green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1)
    }
}
