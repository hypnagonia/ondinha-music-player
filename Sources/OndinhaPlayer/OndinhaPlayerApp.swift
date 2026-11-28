import AppKit

@main
@MainActor
enum OndinhaPlayerApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() } // NSApplication holds its delegate weakly
    }
}
