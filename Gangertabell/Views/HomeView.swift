import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme

    private let columns = [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
    @State private var banner = WordArtLibrary.random(for: .start)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                HStack(alignment: .top, spacing: 24) {
                    PageHeader(title: greeting, subtitle: subtitle)
                    Spacer(minLength: 0)
                    WordArtBanner(art: banner)
                        .onTapGesture { banner = WordArtLibrary.random(for: .start) }
                        .help("Klicka för ett nytt motiv")
                }

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(GameMode.allCases) { mode in
                        ModeCard(mode: mode, done: mode == .daily && app.isDailyDoneToday) {
                            app.startSession(mode)
                        }
                    }
                }

                TablePicker()

                Text("⌘1–⌘4 startar ett läge direkt. Enter skickar svaret, Esc avbryter passet. Musen får vila i notmappen.")
                    .font(.callout)
                    .foregroundStyle(theme.secondaryText)
            }
            .padding(28)
        }
        .background(DecorBackground())
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<10: return "God morgon. Uppsjungning först, sedan tabellerna."
        case 10..<17: return "Dags för repetition."
        case 17..<23: return "Kvällsrepetition. Egil är redan på plats."
        default: return "Sent. Stadshustornet lyser fortfarande."
        }
    }

    private var subtitle: String {
        let streak = app.currentStreak
        let streakText = streak == 0 ? "Ingen streak ännu. Första tonen är den viktigaste." : "\(streak) dagar i rad."
        let daily = app.isDailyDoneToday ? "Dagens utmaning är klar." : "Dagens utmaning väntar."
        return "\(streakText) \(daily)"
    }
}

private struct ModeCard: View {
    let mode: GameMode
    let done: Bool
    let action: () -> Void
    @Environment(\.theme) private var theme
    @Environment(AppState.self) private var app
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: mode.systemImage)
                        .font(.title2)
                        .foregroundStyle(theme.accent)
                    Spacer()
                    if done {
                        Label("Klar idag", systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.correct)
                    }
                    Text("⌘\(String(mode.shortcutKey))")
                        .font(.caption.monospaced().weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(theme.accent.opacity(0.15), in: RoundedRectangle(cornerRadius: 5))
                }
                Text(mode.title).font(.title3.weight(.bold))
                Text(mode.subtitle)
                    .font(.callout)
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                if let best = app.profile.personalBests[mode.rawValue] {
                    Text("Personbästa: \(best) \(mode.scoreLabel)")
                        .font(.caption)
                        .foregroundStyle(theme.secondaryText)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(theme.accent.opacity(hovering ? 0.8 : 0), lineWidth: 2)
            )
            .contentShape(Rectangle())
            .scaleEffect(hovering && app.animationsOn ? 1.01 : 1)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(app.animationsOn ? .easeOut(duration: 0.15) : nil, value: hovering)
    }
}

private struct TablePicker: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Tabeller").font(.headline)
                    Spacer()
                    Button("Alla") { app.setAllTables(true) }
                    Button("Rensa") { app.setAllTables(false) }
                }
                HStack(spacing: 6) {
                    ForEach(Tables.all, id: \.self) { t in
                        let on = app.selectedTables.contains(t)
                        Button { app.toggleTable(t) } label: {
                            Text("\(t)")
                                .font(.body.weight(.semibold).monospacedDigit())
                                .frame(maxWidth: .infinity, minHeight: 34)
                                .background(
                                    on ? theme.accent : theme.background,
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )
                                .foregroundStyle(on ? Color.white : theme.text)
                        }
                        .buttonStyle(.plain)
                        .help(on ? "Ta bort \(t)-tabellen" : "Lägg till \(t)-tabellen")
                    }
                }
                Text(app.selectedTables.isEmpty
                     ? "Inga tabeller valda, så alla används. Hela kören på en gång."
                     : "Gäller Träning, Sprint och Överlevnad. Daglig utmaning använder alltid alla tabeller.")
                    .font(.caption)
                    .foregroundStyle(theme.secondaryText)
            }
        }
    }
}
