import AppKit
import SwiftUI

/// Pure AppKit entry — more reliable for menu-bar utilities than SwiftUI `@main` + `Settings`.
@main
enum AppSwitcherMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate

        // Accessory = no Dock icon. Info.plist LSUIElement reinforces this for Launch Services.
        app.setActivationPolicy(.accessory)

        // Install the status item immediately (don’t wait for didFinishLaunching races).
        StatusItemController.shared.install()
        HotkeyManager.shared.resetAndRegisterAll(from: .shared)

        AppSwitcherMain.log("main(): status item installed, starting run loop")
        app.run()
    }

    static func log(_ message: String) {
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(message)\n"
        let url = URL(fileURLWithPath: "/tmp/appswitcher.log")
        if let data = line.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: url.path) {
                if let handle = try? FileHandle(forWritingTo: url) {
                    defer { try? handle.close() }
                    try? handle.seekToEnd()
                    try? handle.write(contentsOf: data)
                }
            } else {
                try? data.write(to: url)
            }
        }
        NSLog("AppSwitcher: \(message)")
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var openAddObserver: NSObjectProtocol?
    private var openImportObserver: NSObjectProtocol?
    private var retainedWindows: [NSWindow] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppSwitcherMain.log("applicationDidFinishLaunching")

        // Re-assert status item in case anything cleared it.
        StatusItemController.shared.install()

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
