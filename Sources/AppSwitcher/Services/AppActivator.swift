import AppKit
import Foundation

enum AppActivator {
    /// Activates the app if it is already running; otherwise launches it.
    @discardableResult
    static func activateOrLaunch(_ shortcut: AppShortcut) -> Bool {
        if let running = findRunningApplication(for: shortcut) {
            let ok = activateRunning(running)
            AppSwitcherMain.log(
                "activate \(shortcut.displayName) pid=\(running.processIdentifier) => \(ok)"
            )
            return ok
        }

        guard let url = resolveApplicationURL(for: shortcut) else {
            AppSwitcherMain.log("activate failed: no URL for \(shortcut.displayName)")
            return false
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { app, error in
            if let error {
                AppSwitcherMain.log("open failed \(url.path): \(error.localizedDescription)")
            } else {
                AppSwitcherMain.log("opened \(shortcut.displayName) pid=\(app?.processIdentifier as Any)")
            }
        }
        return true
    }

    private static func findRunningApplication(for shortcut: AppShortcut) -> NSRunningApplication? {
        if let bundleIdentifier = shortcut.bundleIdentifier,
           let running = NSWorkspace.shared.runningApplications.first(where: {
               $0.bundleIdentifier == bundleIdentifier
           }) {
            return running
        }

        if let url = resolveApplicationURL(for: shortcut),
           let bundleIdentifier = Bundle(url: url)?.bundleIdentifier {
            return NSWorkspace.shared.runningApplications.first(where: {
                $0.bundleIdentifier == bundleIdentifier
            })
        }

        return nil
    }

    private static func activateRunning(_ running: NSRunningApplication) -> Bool {
        // macOS 14+: `.activateIgnoringOtherApps` is a no-op. Use the new API.
        if #available(macOS 14.0, *) {
            let ok = running.activate(from: NSRunningApplication.current, options: [.activateAllWindows])
            if ok { return true }
            // Fallback: re-open the bundle URL, which forces activation.
            if let url = running.bundleURL {
                let configuration = NSWorkspace.OpenConfiguration()
                configuration.activates = true
                NSWorkspace.shared.openApplication(at: url, configuration: configuration)
                return true
            }
            return false
        } else {
            return running.activate(options: [.activateIgnoringOtherApps])
        }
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
