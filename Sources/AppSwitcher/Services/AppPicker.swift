import AppKit
import Foundation
import UniformTypeIdentifiers

enum AppPicker {
    /// Presents an open panel starting in `/Applications`, limited to `.app` bundles.
    @MainActor
    static func pickApplication() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.treatsFilePackagesAsDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
        panel.allowedContentTypes = [.application]
        panel.title = "Choose an Application"
        panel.prompt = "Select"
        panel.message = "Select an app to open or switch to with a keyboard shortcut."

        let response = panel.runModal()
        guard response == .OK, let url = panel.url else { return nil }
        return url
    }

    static func makeShortcut(from url: URL) -> AppShortcut {
        let bundle = Bundle(url: url)
        let displayName =
            bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? url.deletingPathExtension().lastPathComponent

        return AppShortcut(
            appPath: url.path,
            bundleIdentifier: bundle?.bundleIdentifier,
            displayName: displayName
        )
    }
}
