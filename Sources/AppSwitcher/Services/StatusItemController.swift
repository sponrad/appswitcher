import AppKit

@MainActor
final class StatusItemController {
    static let shared = StatusItemController()

    private(set) var currentItem: NSStatusItem?
    private var storeObservation: NSObjectProtocol?

    private init() {}

    func install() {
        if currentItem != nil {
            rebuildMenu()
            return
        }

        // Fresh autosave name so Control Center doesn’t reuse a blocked mapping.
        let autosave = "AppSwitcherStatusItem-v2"
        UserDefaults.standard.removeObject(forKey: "NSStatusItem Preferred Position \(autosave)")
        UserDefaults.standard.removeObject(forKey: "NSStatusItem Visible \(autosave)")
        UserDefaults.standard.removeObject(forKey: "NSStatusItem VisibleCC \(autosave)")

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if #available(macOS 13.0, *) {
            item.autosaveName = autosave
        }
        item.isVisible = true
        // Prefer near the clock (smaller preferred position ⇒ further right on many systems).
        UserDefaults.standard.set(50, forKey: "NSStatusItem Preferred Position \(autosave)")

        if let button = item.button {
            button.title = "Apps"
            button.image = nil
            button.toolTip = "AppSwitcher"
        }
        currentItem = item
        rebuildMenu()

        AppSwitcherMain.log(
            "status item created frame=\(String(describing: item.button?.window?.frame))"
        )

        if storeObservation == nil {
            storeObservation = NotificationCenter.default.addObserver(
                forName: ShortcutStore.didChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.rebuildMenu() }
            }
        }
    }

    func rebuildMenu() {
        currentItem?.menu = AppMenuBuilder.makeMenu()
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
        StatusItemController.shared.rebuildMenu()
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
