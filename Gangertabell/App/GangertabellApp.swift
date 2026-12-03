import SwiftUI

@main
struct GangertabellApp: App {
    @State private var app = AppState()

    init() {
        // `--render-docs <mapp>` renderar exempelbilder till README och avslutar.
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--render-docs"), i + 1 < args.count {
            DocsRenderer.render(to: URL(fileURLWithPath: args[i + 1]))
            exit(0)
        }
    }

    var body: some Scene {
        Window("Gångertabellen", id: "main") {
            ContentView()
                .environment(app)
                .frame(minWidth: 960, minHeight: 660)
        }
        .windowResizability(.contentMinSize)
        .commands { AppCommands(app: app) }

        Settings {
            SettingsView()
                .environment(app)
                .themed(app.currentTheme)
                .frame(width: 480)
                .padding()
        }
    }
}

struct AppCommands: Commands {
    let app: AppState

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button("Dela appen med en vän…") { app.showShareApp = true }
        }
        CommandMenu("Träna") {
            ForEach(GameMode.allCases) { mode in
                Button(mode.title) { app.startSession(mode) }
                    .keyboardShortcut(KeyEquivalent(mode.shortcutKey), modifiers: .command)
            }
            Divider()
            Button("Avbryt pass") { app.abortActiveSession() }
            Divider()
            Button("Ljud på/av") { app.soundOn.toggle() }
                .keyboardShortcut("l", modifiers: [.command, .shift])
        }
    }
}
