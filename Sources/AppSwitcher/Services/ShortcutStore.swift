import Foundation
import KeyboardShortcuts
import SwiftUI

@MainActor
final class ShortcutStore: ObservableObject {
    static let shared = ShortcutStore()

    @Published private(set) var shortcuts: [AppShortcut] = []

    private let defaultsKey = "appShortcuts"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func shortcut(id: UUID) -> AppShortcut? {
        shortcuts.first { $0.id == id }
    }

    func hasDuplicate(bundleIdentifier: String?, excluding id: UUID? = nil) -> Bool {
        guard let bundleIdentifier, !bundleIdentifier.isEmpty else { return false }
        return shortcuts.contains {
            $0.bundleIdentifier == bundleIdentifier && $0.id != id
        }
    }

    @discardableResult
    func add(_ shortcut: AppShortcut) -> Bool {
        guard !shortcuts.contains(where: { $0.id == shortcut.id }) else { return false }
        shortcuts.append(shortcut)
        save()
        HotkeyManager.shared.register(shortcut)
        return true
    }

    func remove(_ shortcut: AppShortcut) {
        shortcuts.removeAll { $0.id == shortcut.id }
        HotkeyManager.shared.unregister(shortcut)
        save()
    }

    func remove(id: UUID) {
        guard let shortcut = shortcut(id: id) else { return }
        remove(shortcut)
    }

    func update(_ shortcut: AppShortcut) {
        guard let index = shortcuts.firstIndex(where: { $0.id == shortcut.id }) else { return }
        shortcuts[index] = shortcut
        save()
        HotkeyManager.shared.register(shortcut)
    }

    private func load() {
        guard let data = defaults.data(forKey: defaultsKey) else {
            shortcuts = []
            return
        }

        do {
            shortcuts = try JSONDecoder().decode([AppShortcut].self, from: data)
        } catch {
            NSLog("AppSwitcher: failed to decode shortcuts: \(error.localizedDescription)")
            shortcuts = []
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(shortcuts)
            defaults.set(data, forKey: defaultsKey)
            NotificationCenter.default.post(name: ShortcutStore.didChangeNotification, object: self)
        } catch {
            NSLog("AppSwitcher: failed to encode shortcuts: \(error.localizedDescription)")
        }
    }
}

extension ShortcutStore {
    static let didChangeNotification = Notification.Name("ShortcutStoreDidChange")
}
