import AppKit
import SwiftUI

@main
struct AppSwitcherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // No MenuBarExtra — AppKit status item is installed in AppDelegate.
        // A Settings scene keeps the SwiftUI app lifecycle alive without a Dock UI.
        Settings {
            EmptyView()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var openAddObserver: NSObjectProtocol?
    private var openImportObserver: NSObjectProtocol?
    private var retainedWindows: [NSWindow] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        // LSUIElement in Info.plist already configures accessory mode.
        // Avoid setActivationPolicy(.accessory) — it can suppress status items.

        StatusItemController.shared.install()
        HotkeyManager.shared.resetAndRegisterAll(from: .shared)

        openAddObserver = NotificationCenter.default.addObserver(
            forName: .appSwitcherOpenAddShortcut,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.showAddShortcutWindow()
            }
        }

        openImportObserver = NotificationCenter.default.addObserver(
            forName: .appSwitcherOpenImportApptivate,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.showImportWindow()
            }
        }

        let defaults = UserDefaults.standard
        let didAskKey = "didConfigureLaunchAtLogin"
        if Bundle.main.bundleURL.pathExtension == "app", !defaults.bool(forKey: didAskKey) {
            LaunchAtLogin.enable()
            defaults.set(true, forKey: didAskKey)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    @MainActor
    private func showAddShortcutWindow() {
        showSwiftUIWindow(
            title: "Add Shortcut",
            size: NSSize(width: 420, height: 320),
            root: AddShortcutView().environmentObject(ShortcutStore.shared)
        )
    }

    @MainActor
    private func showImportWindow() {
        showSwiftUIWindow(
            title: "Import from Apptivate",
            size: NSSize(width: 480, height: 440),
            root: ImportApptivateView().environmentObject(ShortcutStore.shared)
        )
    }

    @MainActor
    private func showSwiftUIWindow<Content: View>(title: String, size: NSSize, root: Content) {
        // Reuse an existing window with the same title if still open.
        if let existing = retainedWindows.first(where: { $0.title == title && $0.isVisible }) {
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            return
        }

        retainedWindows.removeAll { !$0.isVisible && !$0.isMiniaturized }

        let hosting = NSHostingController(rootView: root)
        let window = NSWindow(contentViewController: hosting)
        window.title = title
        window.styleMask = [.titled, .closable]
        window.setContentSize(size)
        window.center()
        window.isReleasedWhenClosed = false
        retainedWindows.append(window)

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}
