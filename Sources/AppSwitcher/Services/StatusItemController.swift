import AppKit
import SwiftUI

@MainActor
final class StatusItemController {
    static let shared = StatusItemController()

    private var statusItem: NSStatusItem?
    private var storeObservation: NSObjectProtocol?

    private init() {}

    func install() {
        if statusItem == nil {
            // Fixed width so Tahoe can’t collapse a “blank” template glyph to nothing.
            let item = NSStatusBar.system.statusItem(withLength: 28)
            item.isVisible = true
            if let button = item.button {
                button.image = Self.makeMenuBarIcon()
                button.image?.isTemplate = false // template glyphs can vanish on macOS 26 menu bars
                button.imagePosition = .imageOnly
                button.title = ""
                button.toolTip = "AppSwitcher"
                button.appearsDisabled = false
            }
            statusItem = item
            AppSwitcherMain.log(
                "StatusItemController: created status item (isVisible=\(item.isVisible), screen=\(String(describing: item.button?.window?.screen)), size=\(String(describing: item.button?.image?.size)))"
            )
        } else {
            statusItem?.isVisible = true
            statusItem?.button?.image = Self.makeMenuBarIcon()
        }

        if storeObservation == nil {
            storeObservation = NotificationCenter.default.addObserver(
                forName: ShortcutStore.didChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.rebuildMenu()
                }
            }
        }

        rebuildMenu()

        // macOS 26+ can create the item but keep it hidden until allowed in
        // System Settings → Menu Bar. Check after the window hosts.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.checkMenuBarPermissionAndPromptIfNeeded()
        }
    }

    /// High-contrast bitmap icon (not an SF Symbol template) so it stays visible in Tahoe’s menu bar.
    private static func makeMenuBarIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let inset = rect.insetBy(dx: 1, dy: 1)
            let path = NSBezierPath(roundedRect: inset, xRadius: 4, yRadius: 4)
            NSColor.labelColor.setFill()
            path.fill()

            let text = "AS" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 8, weight: .bold),
                .foregroundColor: NSColor.windowBackgroundColor
            ]
            let textSize = text.size(withAttributes: attrs)
            let textOrigin = NSPoint(
                x: rect.midX - textSize.width / 2,
                y: rect.midY - textSize.height / 2 - 0.5
            )
            text.draw(at: textOrigin, withAttributes: attrs)
            return true
        }
        image.isTemplate = false
        return image
    }

    /// Tahoe (macOS 26) hides status items until the app is allowed in Menu Bar settings.
    private func checkMenuBarPermissionAndPromptIfNeeded() {
        guard let item = statusItem, let button = item.button else { return }
        item.isVisible = true

        let screenMissing = button.window?.screen == nil
        let defaults = UserDefaults.standard
        let promptKey = "didPromptMenuBarPermission"
        let alreadyPrompted = defaults.bool(forKey: promptKey)

        AppSwitcherMain.log(
            "menuBar check: screenMissing=\(screenMissing) alreadyPrompted=\(alreadyPrompted) frame=\(String(describing: button.window?.frame))"
        )

        // Always prompt once on macOS 26+, or whenever the item looks blocked.
        let isTahoeOrNewer = ProcessInfo.processInfo.isOperatingSystemAtLeast(
            OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
        )
        guard isTahoeOrNewer, screenMissing || !alreadyPrompted else { return }

        defaults.set(true, forKey: promptKey)

        let alert = NSAlert()
        alert.messageText = "Allow AppSwitcher in the Menu Bar"
        alert.informativeText = """
        macOS 26 hides new menu bar apps until you allow them.

        Open System Settings → Menu Bar (under Control Center), find AppSwitcher, and turn it on.

        Until then the app can run (hotkeys still work) but you won’t see the “AS” icon.
        """
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Open Menu Bar Settings")
        alert.addButton(withTitle: "OK")
        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            if let url = URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension") {
                NSWorkspace.shared.open(url)
            }
        }
    }

    func rebuildMenu() {
        guard let statusItem else { return }
        let store = ShortcutStore.shared
        let menu = NSMenu()
        menu.autoenablesItems = true

        if store.shortcuts.isEmpty {
            let empty = NSMenuItem(title: "No shortcuts yet", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        } else {
            for shortcut in store.shortcuts {
                let title = menuTitle(for: shortcut)
                let item = NSMenuItem(
                    title: title,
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

        statusItem.menu = menu
    }

    private func menuTitle(for shortcut: AppShortcut) -> String {
        let broken = !shortcut.existsAtPath && AppActivator.resolveApplicationURL(for: shortcut) == nil
        let name = broken ? "\(shortcut.displayName) (missing)" : shortcut.displayName
        return "\(name)  \(shortcut.shortcutDisplay)"
    }

    private func resizedIcon(_ image: NSImage) -> NSImage {
        let size = NSSize(width: 16, height: 16)
        let copy = image.copy() as? NSImage ?? image
        copy.size = size
        return copy
    }
}

@MainActor
final class StatusItemActions: NSObject {
    static let shared = StatusItemActions()

    @objc func activateShortcut(_ sender: NSMenuItem) {
        guard let id = uuid(from: sender),
              let shortcut = ShortcutStore.shared.shortcut(id: id)
        else { return }
        AppActivator.activateOrLaunch(shortcut)
    }

    @objc func removeShortcut(_ sender: NSMenuItem) {
        guard let id = uuid(from: sender) else { return }
        ShortcutStore.shared.remove(id: id)
    }

    @objc func openAddShortcut(_ sender: NSMenuItem) {
        NotificationCenter.default.post(name: .appSwitcherOpenAddShortcut, object: nil)
    }

    @objc func openImportApptivate(_ sender: NSMenuItem) {
        NotificationCenter.default.post(name: .appSwitcherOpenImportApptivate, object: nil)
    }

    @objc func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        LaunchAtLogin.setEnabled(!LaunchAtLogin.isEnabled)
        StatusItemController.shared.rebuildMenu()
    }

    private func uuid(from sender: NSMenuItem) -> UUID? {
        guard let string = sender.representedObject as? String else { return nil }
        return UUID(uuidString: string)
    }
}

extension Notification.Name {
    static let appSwitcherOpenAddShortcut = Notification.Name("appSwitcherOpenAddShortcut")
    static let appSwitcherOpenImportApptivate = Notification.Name("appSwitcherOpenImportApptivate")
}
