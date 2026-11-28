import AppKit
import OndinhaCore
import UniformTypeIdentifiers

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private lazy var controller = PlayerWindowController(player: Player())
    /// Files Finder asks us to open before launch finishes.
    private var pendingFiles: [URL] = []
    private var didLaunch = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make(app: self, player: controller)
        controller.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        didLaunch = true
        if !pendingFiles.isEmpty {
            controller.open(pendingFiles)
            pendingFiles = []
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        if didLaunch { controller.open(urls) } else { pendingFiles += urls }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // MARK: Menu actions

    @objc func openDocument(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.allowedContentTypes = [.audio]
        if panel.runModal() == .OK { controller.open(panel.urls) }
    }

    /// Asks macOS to open these audio types with Ondinha Player. macOS confirms with the user.
    @objc func makeDefaultPlayer(_ sender: Any?) {
        let types: [UTType] = [.mp3, .wav, .aiff, .mpeg4Audio, UTType("org.xiph.flac")].compactMap { $0 }
        for type in types {
            NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpen: type) { _ in }
        }
    }
}
