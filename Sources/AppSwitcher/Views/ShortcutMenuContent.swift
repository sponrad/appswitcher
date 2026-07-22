import AppKit
import SwiftUI

struct ShortcutMenuContent: View {
    @EnvironmentObject private var store: ShortcutStore
    @Environment(\.openWindow) private var openWindow
    @State private var launchAtLoginEnabled = LaunchAtLogin.isEnabled

    var body: some View {
        if store.shortcuts.isEmpty {
            Text("No shortcuts yet")
                .foregroundStyle(.secondary)
        } else {
            ForEach(store.shortcuts) { shortcut in
                Button {
                    AppActivator.activateOrLaunch(shortcut)
                } label: {
                    menuLabel(for: shortcut)
                }
            }
        }

        Divider()

        Button("Add Shortcut…") {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: "add-shortcut")
        }

        Button("Import from Apptivate…") {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: "import-apptivate")
        }
        .disabled(!ApptivateImporter.importAvailable())

        if !store.shortcuts.isEmpty {
            Menu("Remove Shortcut") {
                ForEach(store.shortcuts) { shortcut in
                    Button(shortcut.displayName, role: .destructive) {
                        store.remove(shortcut)
                    }
                }
            }
        }

        Toggle("Launch at Login", isOn: Binding(
            get: { launchAtLoginEnabled },
            set: { newValue in
                LaunchAtLogin.setEnabled(newValue)
                launchAtLoginEnabled = LaunchAtLogin.isEnabled
            }
        ))

        Divider()

        Button("Quit AppSwitcher") {
            NSApplication.shared.terminate(nil)
        }
    }

    @ViewBuilder
    private func menuLabel(for shortcut: AppShortcut) -> some View {
        let broken = !shortcut.existsAtPath && AppActivator.resolveApplicationURL(for: shortcut) == nil
        let title = broken
            ? "\(shortcut.displayName) (missing)"
            : shortcut.displayName
        let shortcutText = shortcut.shortcutDisplay

        Label {
            Text("\(title)  \(shortcutText)")
        } icon: {
            Image(nsImage: resizedIcon(shortcut.icon))
        }
    }

    private func resizedIcon(_ image: NSImage) -> NSImage {
        let size = NSSize(width: 16, height: 16)
        let copy = image.copy() as? NSImage ?? image
        copy.size = size
        return copy
    }
}
