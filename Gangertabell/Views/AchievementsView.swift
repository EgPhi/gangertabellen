import SwiftUI

struct AchievementsView: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme

    private let columns = [GridItem(.adaptive(minimum: 250), spacing: 14)]

    var body: some View {
        let unlocked = app.profile.unlockedAchievements
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                PageHeader(
                    title: "Prestationer",
                    subtitle: "\(unlocked.count) av \(app.achievements.count) upplåsta. Varje ger \(ScoreCalculator.coinsPerAchievement) XP-mynt."
                )
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(app.achievements) { a in
                        let date = unlocked[a.id]
                        Card {
                            HStack(alignment: .top, spacing: 14) {
                                Image(systemName: date == nil ? "lock.fill" : a.icon)
                                    .font(.title)
                                    .foregroundStyle(date == nil ? theme.secondaryText : theme.accent)
                                    .frame(width: 40)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(a.name).font(.headline)
                                    Text(a.description)
                                        .font(.callout)
                                        .foregroundStyle(theme.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if let date {
                                        Text(date.formatted(date: .abbreviated, time: .omitted))
                                            .font(.caption)
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                }
                            }
                        }
                        .opacity(date == nil ? 0.6 : 1)
                    }
                }
            }
            .padding(28)
        }
    }
}
