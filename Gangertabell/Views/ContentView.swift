import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 230, ideal: 250, max: 300)
        } detail: {
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(app.currentTheme.background)
        }
        .themed(app.currentTheme)
        .overlay(alignment: .top) {
            if let toast = app.toast {
                Text(toast)
                    .font(.callout.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if let message = app.alveMessage {
                AlveOverlay(message: message) { app.dismissAlve() }
                    .id(message)
                    .transition(.opacity.combined(with: .offset(y: 30)))
            }
        }
        .animation(app.animationsOn ? .spring(duration: 0.35) : nil, value: app.toast)
        .animation(app.animationsOn ? .easeInOut(duration: 0.8) : nil, value: app.alveMessage)
        .onChange(of: app.selection) { _, _ in app.dismissSummary() }
        .sheet(isPresented: $app.showShareApp) {
            ShareAppView().themed(app.currentTheme)
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let session = app.activeSession {
            SessionView(vm: session).id(session.id)
        } else if let summary = app.lastSummary {
            SessionSummaryView(summary: summary)
        } else {
            switch app.selection ?? .home {
            case .home: HomeView()
            case .stats: StatsView()
            case .heatmap: HeatmapView()
            case .achievements: AchievementsView()
            case .shop: ShopView()
            case .settings: SettingsView().padding(28)
            }
        }
    }
}

struct SidebarView: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme

    var body: some View {
        @Bindable var app = app
        List(selection: $app.selection) {
            Section {
                ProfileHeader()
                    .padding(.vertical, 6)
            }
            Section("Meny") {
                ForEach(SidebarItem.allCases) { item in
                    Label(item.title, systemImage: item.systemImage).tag(item)
                }
            }
        }
        .scrollContentBackground(theme.definition.background == nil ? .automatic : .hidden)
        .background(theme.definition.background == nil ? Color.clear : theme.surface)
        .disabled(app.activeSession != nil)
    }
}

struct ProfileHeader: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Nivå \(app.level.number)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.secondaryText)
            Text(app.level.title)
                .font(.headline)
                .lineLimit(2)
            ProgressView(value: app.levelProgress)
                .tint(theme.accent)
            HStack(spacing: 12) {
                StatPill(systemImage: "flame.fill", value: "\(app.currentStreak)", help: "Dagar i rad")
                StatPill(systemImage: "snowflake", value: "\(app.profile.streak.freezes)", help: "Streak-frys")
                StatPill(systemImage: "star.circle.fill", value: "\(app.profile.coins)", help: "XP-mynt")
            }
            Text("\(app.profile.xp) XP")
                .font(.caption)
                .foregroundStyle(theme.secondaryText)
                .contentTransition(.numericText())
        }
    }
}

struct StatPill: View {
    let systemImage: String
    let value: String
    var help: String = ""
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage).foregroundStyle(theme.accent)
            Text(value).monospacedDigit().contentTransition(.numericText())
        }
        .font(.callout.weight(.semibold))
        .help(help)
    }
}
