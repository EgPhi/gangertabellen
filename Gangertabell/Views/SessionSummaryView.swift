import SwiftUI

struct SessionSummaryView: View {
    let summary: SessionSummary
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme
    @State private var appeared = false
    @State private var sharing = false
    @State private var gridCopied = false

    /// Något särskilt att fira gör dela-knappen mer framträdande.
    private var isHighlight: Bool {
        summary.isPersonalBest || summary.isLevelUp || !summary.newAchievements.isEmpty
    }

    private var r: SessionRecord { summary.record }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                PageHeader(
                    title: title,
                    subtitle: r.completed ? summary.endComment : "Passet avbröts. Det du hann svara på är sparat."
                )

                if let banner = summary.banner {
                    Card {
                        WordArtBanner(
                            art: banner,
                            caption: WordArtLibrary.framed(
                                summary.isLevelUp ? "Ny nivå: \(summary.newLevel.title)" : "Nytt personbästa"
                            )
                        )
                        .frame(maxWidth: .infinity)
                    }
                }

                if summary.isPersonalBest {
                    Card {
                        HStack(spacing: 14) {
                            Image(systemName: "trophy.fill")
                                .font(.largeTitle)
                                .foregroundStyle(.yellow)
                                .symbolEffect(.bounce, value: appeared)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Nytt personbästa: \(r.score) \(r.mode.scoreLabel)")
                                    .font(.title3.weight(.bold))
                                if let c = summary.personalBestComment { Text(c).foregroundStyle(theme.secondaryText) }
                            }
                        }
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4), spacing: 14) {
                    MetricCard(title: "Rätt", value: "\(r.correct)/\(r.questions)", systemImage: "checkmark")
                    MetricCard(title: "Träffsäkerhet", value: formatPercent(r.accuracy), systemImage: "scope")
                    MetricCard(title: "Snittid", value: formatSeconds(r.averageTimeMs / 1000), systemImage: "timer")
                    MetricCard(title: "Bästa combo", value: "\(r.bestCombo)", systemImage: "flame.fill")
                    MetricCard(title: "XP", value: "+\(r.xp)", systemImage: "sparkles")
                    MetricCard(title: "XP-mynt", value: "+\(summary.coinsEarned)", systemImage: "star.circle.fill")
                    MetricCard(title: "Streak", value: "\(summary.streak) dagar", systemImage: "flame")
                    MetricCard(title: "Nivå", value: "\(summary.newLevel.number)", systemImage: "graduationcap.fill")
                }

                if summary.newLevel.number > summary.previousLevel.number {
                    Card {
                        Label("Ny nivå: \(summary.newLevel.title)", systemImage: "arrow.up.circle.fill")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(theme.accent)
                    }
                }

                if summary.streakComment != nil || summary.streakEvent.usedFreezes > 0 || summary.streakEvent.earnedFreeze {
                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            if let comment = summary.streakComment {
                                Label(comment, systemImage: summary.streakEvent.broke ? "arrow.counterclockwise" : "flame.fill")
                            }
                            if summary.streakEvent.usedFreezes > 0 {
                                Label("\(summary.streakEvent.usedFreezes) streak-frys användes. Någon vakade över din streak.", systemImage: "snowflake")
                            }
                            if summary.streakEvent.earnedFreeze {
                                Label("Du tjänade in en streak-frys. Spara den till konsertveckan.", systemImage: "snowflake.circle.fill")
                            }
                        }
                    }
                }

                if !summary.newAchievements.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Nya prestationer").font(.headline)
                        ForEach(summary.newAchievements) { a in
                            Card {
                                HStack(spacing: 14) {
                                    Image(systemName: a.icon)
                                        .font(.title)
                                        .foregroundStyle(theme.accent)
                                        .frame(width: 40)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(a.name).font(.headline)
                                        Text(a.description).foregroundStyle(theme.secondaryText)
                                    }
                                    Spacer()
                                    Text("+\(ScoreCalculator.coinsPerAchievement)")
                                        .font(.callout.weight(.semibold))
                                        .foregroundStyle(theme.accent)
                                }
                            }
                        }
                    }
                }

                HStack {
                    Button("Klar") { app.dismissSummary() }
                        .keyboardShortcut(.cancelAction)
                    Spacer()
                    if r.mode == .daily && r.completed {
                        Button {
                            ShareRenderer.copyText(ShareTextBuilder.dailyShareText(for: ShareStats(summary: summary)))
                            gridCopied = true
                            app.registerShare()
                        } label: {
                            Label(gridCopied ? "Rutnät kopierat" : "Kopiera rutnät", systemImage: "square.grid.3x3")
                        }
                        .controlSize(.large)
                    }
                    shareButton
                    Button("Kör igen") { app.startSession(r.mode) }
                        .keyboardShortcut(.defaultAction)
                        .controlSize(.large)
                }
                Text("Enter kör igen · ⌘⇧S dela · Esc tillbaka")
                    .font(.caption)
                    .foregroundStyle(theme.secondaryText)
            }
            .padding(28)
        }
        .background {
            if summary.isLevelUp { DecorBackground(intensity: 1.6) }
        }
        .onAppear { appeared = true }
        .sheet(isPresented: $sharing) {
            SharePreviewView(stats: ShareStats(summary: summary))
                .environment(app)
                .themed(app.currentTheme)
        }
    }

    @ViewBuilder
    private var shareButton: some View {
        let button = Button { sharing = true } label: {
            Label(isHighlight ? "Dela det här!" : "Dela resultat", systemImage: "square.and.arrow.up")
        }
        .keyboardShortcut("s", modifiers: [.command, .shift])
        .controlSize(.large)
        if isHighlight {
            button.buttonStyle(.borderedProminent)
        } else {
            button
        }
    }

    private var title: String {
        switch r.mode {
        case .training: "Träningspass klart"
        case .sprint: "Sprint: \(r.correct) rätt"
        case .survival: "Överlevnad: \(r.correct) rätt"
        case .daily: "Daglig utmaning: \(r.correct)/\(r.questions)"
        }
    }
}
