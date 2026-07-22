import Foundation
import KeyboardShortcuts

@MainActor
final class HotkeyManager {
    static let shared = HotkeyManager()

    private var registeredIDs: Set<UUID> = []

    private init() {}

    func registerAll(from store: ShortcutStore) {
        for shortcut in store.shortcuts {
            register(shortcut)
        }
    }

    func registerAll() {
        registerAll(from: .shared)
    }

    func register(_ shortcut: AppShortcut) {
        let id = shortcut.id
        let name = shortcut.hotkeyName

        // Avoid stacking duplicate handlers for the same shortcut id.
        // KeyboardShortcuts allows multiple listeners; we still guard locally.
        guard !registeredIDs.contains(id) else { return }
        registeredIDs.insert(id)

        // Ensure Carbon registration sees the stored combo (already in UserDefaults from import).
        if KeyboardShortcuts.getShortcut(for: name) == nil {
            AppSwitcherMain.log("WARN no stored combo for \(shortcut.displayName)")
        }

        KeyboardShortcuts.onKeyDown(for: name) {
            AppSwitcherMain.log("hotkey fired: \(shortcut.displayName)")
            Task { @MainActor in
                guard let current = ShortcutStore.shared.shortcut(id: id) else { return }
                AppActivator.activateOrLaunch(current)
            }
        }

        AppSwitcherMain.log(
            "register \(shortcut.displayName) => \(String(describing: KeyboardShortcuts.getShortcut(for: name))) enabled=\(KeyboardShortcuts.isEnabled(for: name))"
        )
    }

    func unregister(_ shortcut: AppShortcut) {
        registeredIDs.remove(shortcut.id)
        KeyboardShortcuts.setShortcut(nil, for: shortcut.hotkeyName)
        // Handlers are keyed by name; clearing the shortcut stops delivery.
        // Re-register remaining shortcuts after a full reset if needed.
    }

    /// Clears local tracking and re-binds handlers from the store (e.g. after launch).
    func resetAndRegisterAll(from store: ShortcutStore) {
        registeredIDs.removeAll()
        registerAll(from: store)
    }

    func resetAndRegisterAll() {
        resetAndRegisterAll(from: .shared)
    }
}
