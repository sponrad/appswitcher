import AppKit
import KeyboardShortcuts
import SwiftUI

struct ImportApptivateView: View {
    @EnvironmentObject private var store: ShortcutStore
    @Environment(\.dismiss) private var dismiss

    @State private var loadResult: ApptivateImporter.Result?
    @State private var rows: [ApptivateImporter.PreviewRow] = []
    @State private var selectedIDs: Set<UUID> = []
    @State private var errorMessage: String?
    @State private var didFinishMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            Divider()

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.secondary)
                    .padding()
                Spacer(minLength: 0)
            } else if let didFinishMessage {
                Text(didFinishMessage)
                    .padding()
                Spacer(minLength: 0)
                HStack {
                    Spacer()
                    Button("Done") { closeWindow() }
                        .keyboardShortcut(.defaultAction)
                }
                .padding()
            } else {
                previewList
                Divider()
                footer
            }
        }
        .frame(width: 480, height: 440)
        .onAppear(perform: loadPreview)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Import from Apptivate")
                .font(.title2.weight(.semibold))
            Text("Choose which shortcuts to bring over. Duplicates already in AppSwitcher are unchecked.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
    }

    private var previewList: some View {
        List {
            if !rows.isEmpty {
                Section {
                    ForEach(rows) { row in
                        Toggle(isOn: binding(for: row.entry.id)) {
                            HStack(spacing: 10) {
                                Image(nsImage: resizedIcon(row.entry.icon))
                                    .resizable()
                                    .frame(width: 28, height: 28)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(row.entry.displayName)
                                        .font(.body.weight(.medium))
                                    Text(row.entry.appURL.path)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    if row.isDuplicate {
                                        Text("Already in AppSwitcher")
                                            .font(.caption2)
                                            .foregroundStyle(.orange)
                                    }
                                }

                                Spacer(minLength: 8)

                                Text(row.entry.shortcutDisplay)
                                    .font(.body.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .disabled(row.isDuplicate)
                    }
                } header: {
                    Text("Will import (\(selectedIDs.count) selected)")
                }
            }

            if let loadResult, !loadResult.skipped.isEmpty || !loadResult.notes.isEmpty {
                Section("Skipped / notes") {
                    ForEach(Array(loadResult.skipped.enumerated()), id: \.offset) { _, skip in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(skip.label)
                            Text(skip.reason)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    ForEach(Array(loadResult.notes.enumerated()), id: \.offset) { _, note in
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if rows.isEmpty, errorMessage == nil, didFinishMessage == nil {
                Text("Nothing to import.")
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.inset(alternatesRowBackgrounds: true))
    }

    private var footer: some View {
        HStack {
            Button("Select All") {
                selectedIDs = Set(rows.filter { !$0.isDuplicate }.map(\.entry.id))
            }
            .disabled(rows.allSatisfy(\.isDuplicate))

            Button("Select None") {
                selectedIDs = []
            }
            .disabled(selectedIDs.isEmpty)

            Spacer()

            Button("Cancel") {
                closeWindow()
            }
            .keyboardShortcut(.cancelAction)

            Button("Import \(selectedIDs.count)…") {
                confirmImport()
            }
            .keyboardShortcut(.defaultAction)
            .disabled(selectedIDs.isEmpty)
        }
        .padding(16)
    }

    private func binding(for id: UUID) -> Binding<Bool> {
        Binding(
            get: { selectedIDs.contains(id) },
            set: { isOn in
                if isOn {
                    selectedIDs.insert(id)
                } else {
                    selectedIDs.remove(id)
                }
            }
        )
    }

    private func loadPreview() {
        let result = ApptivateImporter.loadEntries()
        if let error = result.errorMessage {
            errorMessage = error
            return
        }
        loadResult = result
        rows = ApptivateImporter.previewRows(from: result, store: store)
        selectedIDs = Set(rows.filter { !$0.isDuplicate }.map(\.entry.id))
    }

    private func confirmImport() {
        let entries = rows.map(\.entry).filter { selectedIDs.contains($0.id) }
        let outcome = ApptivateImporter.apply(
            entries: entries,
            to: store,
            notes: loadResult?.notes ?? [],
            skipped: loadResult?.skipped ?? []
        )
        didFinishMessage = outcome.message
    }

    private func closeWindow() {
        dismiss()
        NSApp.keyWindow?.close()
    }

    private func resizedIcon(_ image: NSImage) -> NSImage {
        let size = NSSize(width: 28, height: 28)
        let copy = image.copy() as? NSImage ?? image
        copy.size = size
        return copy
    }
}
