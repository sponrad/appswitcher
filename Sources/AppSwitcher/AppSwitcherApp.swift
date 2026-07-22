import AppKit
import SwiftUI
import KeyboardShortcuts
import CoreGraphics

@main
enum AppSwitcherMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate

        // Start Regular so Control Center grants a real menu-bar slot (macOS 26).
        // We flip to Accessory after the status item exists (hides Dock).
        app.setActivationPolicy(.regular)

        log("main(): starting as regular, will become accessory after status item")
        app.run()
    }

    static func log(_ message: String) {
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(message)\n"
        let url = URL(fileURLWithPath: "/tmp/appswitcher.log")
        if let data = line.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: url.path) {
                if let handle = try? FileHandle(forWritingTo: url) {
                    defer { try? handle.close() }
                    _ = try? handle.seekToEnd()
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

        KeyboardShortcuts.isEnabled = true
        HotkeyManager.shared.resetAndRegisterAll(from: .shared)
        AppSwitcherMain.log("registered \(ShortcutStore.shared.shortcuts.count) shortcuts")

        // Create the status item WHILE still regular — required on Tahoe.
        StatusItemController.shared.install()

        // Hide Dock; keep menu bar item. Never set LSUIElement in Info.plist.
        NSApp.setActivationPolicy(.accessory)
        AppSwitcherMain.log("switched to accessory; policy=\(NSApp.activationPolicy().rawValue)")

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            Task { @MainActor in
                Self.logControlCenterStrip()
            }
        }

        openAddObserver = NotificationCenter.default.addObserver(
            forName: .appSwitcherOpenAddShortcut,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.showAddShortcutWindow() }
        }
        openImportObserver = NotificationCenter.default.addObserver(
            forName: .appSwitcherOpenImportApptivate,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.showImportWindow() }
        }

        let defaults = UserDefaults.standard
        if Bundle.main.bundleURL.pathExtension == "app",
           !defaults.bool(forKey: "didConfigureLaunchAtLogin") {
            LaunchAtLogin.enable()
            defaults.set(true, forKey: "didConfigureLaunchAtLogin")
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    @MainActor
    private static func logControlCenterStrip() {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return }
        var parts: [String] = []
        for w in list {
            let owner = w[kCGWindowOwnerName as String] as? String ?? ""
            guard let b = w[kCGWindowBounds as String] as? [String: Double],
                  (b["Y"] ?? 99) < 40, (b["Height"] ?? 0) > 10, (b["Height"] ?? 0) < 40
            else { continue }
            if owner.contains("Control") || owner.contains("AppSwitcher") {
                parts.append("\(owner)@\(Int(b["X"] ?? 0))")
            }
        }
        AppSwitcherMain.log("menubar strip: \(parts.joined(separator: ", "))")
        if let item = StatusItemController.shared.currentItem {
            AppSwitcherMain.log(
                "our item frame=\(String(describing: item.button?.window?.frame)) visible=\(item.isVisible)"
            )
        }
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
            existing.makeKeyAndOrderFront(nil)
            return
        }
        retainedWindows.removeAll { !$0.isVisible && !$0.isMiniaturized }
        let window = NSWindow(contentViewController: NSHostingController(rootView: root))
        window.title = title
        window.styleMask = [.titled, .closable]
        window.setContentSize(size)
        window.center()
        window.isReleasedWhenClosed = false
        retainedWindows.append(window)
        window.makeKeyAndOrderFront(nil)
    }
}
