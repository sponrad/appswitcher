import AppKit
import SwiftUI

@main
struct AppSwitcherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var store = ShortcutStore.shared

    var body: some Scene {
        MenuBarExtra("AppSwitcher", systemImage: "app.badge.checkmark") {
            ShortcutMenuContent()
                .environmentObject(store)
        }

        Window("Add Shortcut", id: "add-shortcut") {
            AddShortcutView()
                .environmentObject(store)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        Window("Import from Apptivate", id: "import-apptivate") {
            ImportApptivateView()
                .environmentObject(store)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        HotkeyManager.shared.resetAndRegisterAll(from: .shared)

        // Opt into launch at login once when first run as a real .app bundle.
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
}
