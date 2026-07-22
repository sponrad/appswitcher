import AppKit
import KeyboardShortcuts
import SwiftUI

struct AddShortcutView: View {
    @EnvironmentObject private var store: ShortcutStore
    @Environment(\.dismiss) private var dismiss

    @State private var draft: AppShortcut?
    @State private var showDuplicateWarning = false
    @State private var showMissingHotkeyAlert = false
    @State private var showMissingAppAlert = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add Shortcut")
                .font(.title2.weight(.semibold))

            Text("Choose an app, then record a global hotkey (for example Control+1).")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Group {
                if let draft {
                    HStack(spacing: 12) {
                        Image(nsImage: draft.icon)
                            .resizable()
                            .interpolation(.high)
                            .frame(width: 48, height: 48)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(draft.displayName)
                                .font(.headline)
                            Text(draft.appPath)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }

                        Spacer(minLength: 0)
                    }

                    if showDuplicateWarning {
                        Text("You already have a shortcut for this app. You can still add another.")
                            .font(.callout)
                            .foregroundStyle(.orange)
                    }

                    HStack {
                        Text("Keyboard shortcut")
                        Spacer()
                        KeyboardShortcuts.Recorder(for: draft.hotkeyName)
                    }
                } else {
                    HStack {
                        Image(systemName: "app.dashed")
                            .font(.system(size: 36))
                            .foregroundStyle(.secondary)
                            .frame(width: 48, height: 48)

                        Text("No application selected")
                            .foregroundStyle(.secondary)

                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            Button("Choose Application…") {
                chooseApplication()
            }

            Spacer(minLength: 0)

            HStack {
                Button("Cancel") {
                    cancelDraft()
                    closeWindow()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Save") {
                    save()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(draft == nil)
            }
        }
        .padding(20)
        .frame(width: 420, height: 320)
        .alert("Choose an application", isPresented: $showMissingAppAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Select an application before saving.")
        }
        .alert("Record a shortcut", isPresented: $showMissingHotkeyAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Record a keyboard shortcut before saving.")
        }
    }

    private func chooseApplication() {
        // Tear down any previous draft hotkey name so we don't leave orphans.
        if let draft {
            KeyboardShortcuts.setShortcut(nil, for: draft.hotkeyName)
        }

        guard let url = AppPicker.pickApplication() else { return }
        let next = AppPicker.makeShortcut(from: url)
        draft = next
        showDuplicateWarning = store.hasDuplicate(bundleIdentifier: next.bundleIdentifier)
    }

    private func save() {
        guard let draft else {
            showMissingAppAlert = true
            return
        }

        guard KeyboardShortcuts.getShortcut(for: draft.hotkeyName) != nil else {
            showMissingHotkeyAlert = true
            return
        }

        store.add(draft)
        closeWindow()
    }

    private func cancelDraft() {
        if let draft {
            KeyboardShortcuts.setShortcut(nil, for: draft.hotkeyName)
        }
        draft = nil
    }

    private func closeWindow() {
        dismiss()
        NSApp.keyWindow?.close()
    }
}
