import AppKit

/// Shown until the user confirms the menu bar icon is visible.
/// On macOS 26, status items are often created but hidden until allowed in
/// System Settings → Menu Bar.
@MainActor
final class MenuBarSetupController {
    static let shared = MenuBarSetupController()
    static let confirmedKey = "menuBarIconConfirmedVisible"

    private var window: NSWindow?

    var isConfirmed: Bool {
        UserDefaults.standard.bool(forKey: Self.confirmedKey)
    }

    func showIfNeeded() {
        let isTahoeOrNewer = ProcessInfo.processInfo.isOperatingSystemAtLeast(
            OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
        )
        guard isTahoeOrNewer, !isConfirmed else { return }

        // Dock icon while setup is pending so the app isn’t “invisible”.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        if window == nil {
            window = makeWindow()
        }
        window?.center()
        window?.makeKeyAndOrderFront(nil)

        openSystemSettings()
        AppSwitcherMain.log("MenuBarSetupController: showing setup window")
    }

    func markConfirmed() {
        UserDefaults.standard.set(true, forKey: Self.confirmedKey)
        window?.close()
        window = nil
        NSApp.setActivationPolicy(.accessory)
        StatusItemController.shared.install()
        AppSwitcherMain.log("MenuBarSetupController: confirmed — accessory mode")
    }

    func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.ControlCenter-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    private func makeWindow() -> NSWindow {
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: 300))

        let title = NSTextField(labelWithString: "Show AppSwitcher in the menu bar")
        title.font = .systemFont(ofSize: 17, weight: .semibold)
        title.translatesAutoresizingMaskIntoConstraints = false

        let body = NSTextField(wrappingLabelWithString: """
        Your shortcuts already work. macOS 26 is hiding the menu bar icon until you allow it.

        1. System Settings should open to Control Center / Menu Bar.
        2. Under “Allow in the Menu Bar”, turn ON AppSwitcher.
        3. Look near the clock for a small “AS” badge.
        4. Click below once you see it (Dock icon will then hide).
        """)
        body.font = .systemFont(ofSize: 13)
        body.translatesAutoresizingMaskIntoConstraints = false

        let openButton = NSButton(
            title: "Open Menu Bar Settings",
            target: MenuBarSetupActions.shared,
            action: #selector(MenuBarSetupActions.openSettings(_:))
        )
        openButton.bezelStyle = .rounded
        openButton.translatesAutoresizingMaskIntoConstraints = false

        let confirmButton = NSButton(
            title: "I see the AS icon",
            target: MenuBarSetupActions.shared,
            action: #selector(MenuBarSetupActions.confirm(_:))
        )
        confirmButton.bezelStyle = .rounded
        confirmButton.keyEquivalent = "\r"
        confirmButton.translatesAutoresizingMaskIntoConstraints = false

        content.addSubview(title)
        content.addSubview(body)
        content.addSubview(openButton)
        content.addSubview(confirmButton)

        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            title.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            title.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),

            body.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 12),
            body.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            body.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),

            openButton.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            openButton.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),

            confirmButton.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            confirmButton.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20)
        ])

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 300),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "AppSwitcher Setup"
        window.contentView = content
        window.isReleasedWhenClosed = false
        window.level = .floating
        return window
    }
}

final class MenuBarSetupActions: NSObject {
    static let shared = MenuBarSetupActions()

    @objc func openSettings(_ sender: Any?) {
        Task { @MainActor in
            MenuBarSetupController.shared.openSystemSettings()
        }
    }

    @objc func confirm(_ sender: Any?) {
        Task { @MainActor in
            MenuBarSetupController.shared.markConfirmed()
        }
    }
}
