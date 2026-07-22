import AppKit

/// Menu attached to the menu-bar status item.
enum AppMenuBuilder {
    @MainActor
    static func makeMenu() -> NSMenu {
        let store = ShortcutStore.shared
        let menu = NSMenu()
        menu.autoenablesItems = true

        if store.shortcuts.isEmpty {
            let empty = NSMenuItem(title: "No shortcuts yet", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        } else {
            for shortcut in store.shortcuts {
                let item = NSMenuItem(
                    title: menuTitle(for: shortcut),
                    action: #selector(StatusItemActions.activateShortcut(_:)),
                    keyEquivalent: ""
                )
                item.target = StatusItemActions.shared
                item.representedObject = shortcut.id.uuidString
                item.image = resizedIcon(shortcut.icon)
                menu.addItem(item)
            }
        }

        menu.addItem(.separator())

        let add = NSMenuItem(
            title: "Add Shortcut…",
            action: #selector(StatusItemActions.openAddShortcut(_:)),
            keyEquivalent: ""
        )
        add.target = StatusItemActions.shared
        menu.addItem(add)

        let importItem = NSMenuItem(
            title: "Import from Apptivate…",
            action: #selector(StatusItemActions.openImportApptivate(_:)),
            keyEquivalent: ""
        )
        importItem.target = StatusItemActions.shared
        importItem.isEnabled = ApptivateImporter.importAvailable()
        menu.addItem(importItem)

        if !store.shortcuts.isEmpty {
            let removeMenu = NSMenu()
            for shortcut in store.shortcuts {
                let item = NSMenuItem(
                    title: shortcut.displayName,
                    action: #selector(StatusItemActions.removeShortcut(_:)),
                    keyEquivalent: ""
                )
                item.target = StatusItemActions.shared
                item.representedObject = shortcut.id.uuidString
                removeMenu.addItem(item)
            }
            let remove = NSMenuItem(title: "Remove Shortcut", action: nil, keyEquivalent: "")
            remove.submenu = removeMenu
            menu.addItem(remove)
        }

        let launchAtLogin = NSMenuItem(
            title: "Launch at Login",
            action: #selector(StatusItemActions.toggleLaunchAtLogin(_:)),
            keyEquivalent: ""
        )
        launchAtLogin.target = StatusItemActions.shared
        launchAtLogin.state = LaunchAtLogin.isEnabled ? .on : .off
        menu.addItem(launchAtLogin)

        menu.addItem(.separator())

        let quit = NSMenuItem(
            title: "Quit AppSwitcher",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quit)

        return menu
    }

    @MainActor
    private static func menuTitle(for shortcut: AppShortcut) -> String {
        let broken = !shortcut.existsAtPath && AppActivator.resolveApplicationURL(for: shortcut) == nil
        let name = broken ? "\(shortcut.displayName) (missing)" : shortcut.displayName
        return "\(name)  \(shortcut.shortcutDisplay)"
    }

    private static func resizedIcon(_ image: NSImage) -> NSImage {
        let size = NSSize(width: 16, height: 16)
        let copy = image.copy() as? NSImage ?? image
        copy.size = size
        return copy
    }
}
