import AppKit
import Foundation

enum AppActivator {
    /// Activates the app if it is already running; otherwise launches it.
    @discardableResult
    static func activateOrLaunch(_ shortcut: AppShortcut) -> Bool {
        if let bundleIdentifier = shortcut.bundleIdentifier,
           let running = NSWorkspace.shared.runningApplications.first(where: {
               $0.bundleIdentifier == bundleIdentifier
           }) {
            return running.activate(options: [.activateIgnoringOtherApps])
        }

        guard let url = resolveApplicationURL(for: shortcut) else {
            return false
        }

        // Prefer matching a running instance by resolved path / bundle id after resolution.
        if let bundleIdentifier = Bundle(url: url)?.bundleIdentifier
            ?? shortcut.bundleIdentifier,
           let running = NSWorkspace.shared.runningApplications.first(where: {
               $0.bundleIdentifier == bundleIdentifier
           }) {
            return running.activate(options: [.activateIgnoringOtherApps])
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
            if let error {
                NSLog("AppSwitcher: failed to open \(url.path): \(error.localizedDescription)")
            }
        }
        return true
    }

    /// Prefer the stored path; fall back to locating the app by bundle identifier.
    static func resolveApplicationURL(for shortcut: AppShortcut) -> URL? {
        if shortcut.existsAtPath {
            return shortcut.appURL
        }

        if let bundleIdentifier = shortcut.bundleIdentifier,
           let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return url
        }

        return nil
    }
}
