import AppKit
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate {
    let player = Player()
    lazy var controller = PlayerWindowController(player: player)
    private var pending: [URL] = []
    private var launched = false

    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.mainMenu = buildMenu()
        controller.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        launched = true
        if !pending.isEmpty { player.load(pending); pending = [] }

        // Unmodified keys: space, arrows.
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, e.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return e }
            switch e.keyCode {
            case 49: self.controller.togglePlay()      // space
            case 123: self.controller.seekBackward()   // ←
            case 124: self.controller.seekForward()    // →
            case 126: self.controller.volumeUp()       // ↑
            case 125: self.controller.volumeDown()     // ↓
            default: return e
            }
            return nil
        }
    }

    func application(_ app: NSApplication, open urls: [URL]) {
        if launched { player.load(urls); controller.showWindow(nil) } else { pending += urls }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    // MARK: Menu actions

    @objc func openDocument(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.allowedContentTypes = [.audio]
        if panel.runModal() == .OK { player.load(panel.urls) }
    }

    @objc func makeDefault(_ sender: Any?) {
        let types: [UTType] = [.mp3, .wav, .aiff, .mpeg4Audio, UTType("org.xiph.flac")].compactMap { $0 }
        for t in types {
            NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpen: t) { _ in }
        }
    }

    private func buildMenu() -> NSMenu {
        let main = NSMenu()
        func submenu(_ title: String, _ items: [NSMenuItem]) {
            let m = NSMenu(title: title)
            items.forEach(m.addItem)
            let holder = NSMenuItem()
            holder.submenu = m
            main.addItem(holder)
        }
        func item(_ title: String, _ action: Selector, _ key: String = "",
                  _ mods: NSEvent.ModifierFlags = .command, target: AnyObject? = nil) -> NSMenuItem {
            let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
            i.keyEquivalentModifierMask = mods
            i.target = target
            return i
        }
        let arrow = { (k: Int) in String(Character(UnicodeScalar(k)!)) }
        let c = controller

        submenu("Ondinha Player", [
            item("About Ondinha Player", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            item("Make Ondinha Player the Default", #selector(makeDefault(_:)), target: self),
            .separator(),
            item("Hide Ondinha Player", #selector(NSApplication.hide(_:)), "h"),
            item("Quit Ondinha Player", #selector(NSApplication.terminate(_:)), "q"),
        ])
        submenu("File", [
            item("Open…", #selector(openDocument(_:)), "o", target: self),
            item("Close", #selector(NSWindow.performClose(_:)), "w"),
        ])
        submenu("Playback", [
            item("Play / Pause", #selector(PlayerWindowController.togglePlay), "p", target: c),
            item("Next Track", #selector(PlayerWindowController.nextTrack), arrow(NSRightArrowFunctionKey), target: c),
            item("Previous Track", #selector(PlayerWindowController.previousTrack), arrow(NSLeftArrowFunctionKey), target: c),
            .separator(),
            item("Volume Up", #selector(PlayerWindowController.volumeUp), arrow(NSUpArrowFunctionKey), target: c),
            item("Volume Down", #selector(PlayerWindowController.volumeDown), arrow(NSDownArrowFunctionKey), target: c),
        ])
        submenu("Window", [
            item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
        ])
        return main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
