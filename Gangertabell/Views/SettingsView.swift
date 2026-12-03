import AppKit
import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme
    @State private var confirmReset = false

    var body: some View {
        @Bindable var app = app
        VStack(alignment: .leading, spacing: 20) {
            PageHeader(title: "Inställningar")

            Card {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle("Ljud (systemljud)", isOn: $app.soundOn)
                    Toggle("Animationer", isOn: $app.animationsOn)
                    Text("⌘⇧L slår av och på ljudet var du än är.")
                        .font(.caption)
                        .foregroundStyle(theme.secondaryText)
                }
            }

            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Kortkommandon").font(.headline)
                    shortcut("⌘1", "Träning")
                    shortcut("⌘2", "Sprint")
                    shortcut("⌘3", "Överlevnad")
                    shortcut("⌘4", "Daglig utmaning")
                    shortcut("Enter", "Skicka svar")
                    shortcut("Esc", "Avbryt pass")
                    shortcut("⌘⇧S", "Dela resultat (på resultatskärmen)")
                }
            }

            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Data").font(.headline)
                    Text("Allt sparas lokalt som JSON i \(app.dataFolderURL.path).")
                        .font(.callout)
                        .foregroundStyle(theme.secondaryText)
                        .textSelection(.enabled)
                    HStack {
                        Button("Visa i Finder") {
                            try? FileManager.default.createDirectory(at: app.dataFolderURL, withIntermediateDirectories: true)
                            NSWorkspace.shared.open(app.dataFolderURL)
                        }
                        Spacer()
                        Button("Nollställ all progress…", role: .destructive) { confirmReset = true }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .confirmationDialog("Nollställa allt?", isPresented: $confirmReset) {
            Button("Nollställ", role: .destructive) { app.resetProgress() }
            Button("Avbryt", role: .cancel) {}
        } message: {
            Text("XP, mynt, statistik, streak, teman och prestationer försvinner. Det går inte att ångra.")
        }
    }

    private func shortcut(_ key: String, _ text: String) -> some View {
        HStack {
            Text(key)
                .font(.callout.monospaced().weight(.semibold))
                .frame(width: 60, alignment: .leading)
            Text(text)
        }
    }
}
