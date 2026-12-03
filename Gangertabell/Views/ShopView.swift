import SwiftUI

struct ShopView: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme

    private let columns = [GridItem(.adaptive(minimum: 260), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                PageHeader(
                    title: "Butik",
                    subtitle: "Du har \(app.profile.coins) XP-mynt. Byt dem mot en ny konsertsal."
                )

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(app.themes) { def in
                        ThemeCard(definition: def)
                    }
                }

                Card {
                    HStack(spacing: 14) {
                        Image(systemName: "snowflake")
                            .font(.title)
                            .foregroundStyle(theme.accent)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Streak-frys").font(.headline)
                            Text("Räddar streaken en dag du inte tränar. Du tjänar in en var sjunde dag i rad, eller köper här. Max \(StreakTracker.maxFreezes). Du har \(app.profile.streak.freezes).")
                                .font(.callout)
                                .foregroundStyle(theme.secondaryText)
                        }
                        Spacer()
                        Button("Köp för \(AppState.freezePrice)") {
                            do { try app.buyFreeze(); app.showToast("Streak-frys köpt. Alve vakar över din streak.") }
                            catch { app.showToast(message(for: error)) }
                        }
                        .disabled(app.profile.streak.freezes >= StreakTracker.maxFreezes)
                    }
                }
            }
            .padding(28)
        }
    }

    private func message(for error: Error) -> String {
        switch error as? AppState.PurchaseError {
        case .tooExpensive: "För få XP-mynt. Ett par repetitioner till, så räcker det."
        case .maxReached: "Frysen är full."
        case .alreadyOwned: "Du äger redan den."
        case nil: "Något gick fel."
        }
    }
}

private struct ThemeCard: View {
    let definition: ThemeDefinition
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var current

    var body: some View {
        let preview = Theme(definition: definition)
        let owned = app.profile.ownedThemes.contains(definition.id)
        let active = app.data.settings.selectedThemeID == definition.id

        Card {
            VStack(alignment: .leading, spacing: 10) {
                // Förhandsvisning
                HStack(spacing: 0) {
                    VStack(alignment: .leading) {
                        Text("7 × 8").font(.system(.title2, design: preview.fontDesign).weight(.bold))
                        Text("= 56").font(.system(.body, design: preview.fontDesign))
                            .foregroundStyle(preview.correct)
                    }
                    .foregroundStyle(preview.text)
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(Array(preview.swatches.enumerated()), id: \.offset) { _, c in
                            Circle().fill(c).frame(width: 12, height: 12)
                                .overlay(Circle().stroke(Color.gray.opacity(0.3)))
                        }
                    }
                }
                .padding(12)
                .background(preview.background, in: RoundedRectangle(cornerRadius: 10))
                .environment(\.colorScheme, preview.colorScheme ?? .light)

                Text(definition.name).font(.headline)
                Text(definition.description)
                    .font(.callout)
                    .foregroundStyle(current.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                HStack {
                    if active {
                        Label("Används", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(current.correct)
                    } else if owned {
                        Button("Använd") { app.selectTheme(definition) }
                    } else {
                        Button("Köp för \(definition.price)") {
                            do { try app.buyTheme(definition) }
                            catch { app.showToast("För få XP-mynt. Fler pass, så öppnas salen.") }
                        }
                        .disabled(app.profile.coins < definition.price)
                    }
                    Spacer()
                    if !owned {
                        Label("\(definition.price)", systemImage: "star.circle.fill")
                            .foregroundStyle(current.secondaryText)
                    }
                }
            }
        }
    }
}
