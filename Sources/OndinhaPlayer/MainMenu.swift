import AppKit

/// The menu bar, built in code (there is no nib).
@MainActor
enum MainMenu {
    static func make(app: AppDelegate, player: PlayerWindowController) -> NSMenu {
        let menu = NSMenu()
        menu.addSubmenu("Ondinha Player", [
            item("About Ondinha Player", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
            item("Make Ondinha Player the Default", #selector(AppDelegate.makeDefaultPlayer(_:)), target: app),
            .separator(),
            item("Hide Ondinha Player", #selector(NSApplication.hide(_:)), "h"),
            item("Quit Ondinha Player", #selector(NSApplication.terminate(_:)), "q"),
        ])
        menu.addSubmenu("File", [
            item("Open…", #selector(AppDelegate.openDocument(_:)), "o", target: app),
            item("Close", #selector(NSWindow.performClose(_:)), "w"),
        ])
        menu.addSubmenu("Playback", [
            item("Play / Pause", #selector(PlayerWindowController.togglePlayPause), "p", target: player),
            item("Next", #selector(PlayerWindowController.nextTrack), key(NSRightArrowFunctionKey), target: player),
            item("Previous", #selector(PlayerWindowController.previousTrack), key(NSLeftArrowFunctionKey), target: player),
            .separator(),
            item("Volume Up", #selector(PlayerWindowController.volumeUp), key(NSUpArrowFunctionKey), target: player),
            item("Volume Down", #selector(PlayerWindowController.volumeDown), key(NSDownArrowFunctionKey), target: player),
        ])
        menu.addSubmenu("Window", [
            item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
        ])
        return menu
    }

    private static func item(_ title: String, _ action: Selector, _ key: String = "",
                             target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        return item
    }

    private static func key(_ functionKey: Int) -> String {
        String(Character(UnicodeScalar(UInt16(functionKey))!))
    }
}

private extension NSMenu {
    func addSubmenu(_ title: String, _ items: [NSMenuItem]) {
        let submenu = NSMenu(title: title)
        items.forEach(submenu.addItem)
        let holder = NSMenuItem()
        holder.submenu = submenu
        addItem(holder)
    }
}
