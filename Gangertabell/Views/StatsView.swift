import Charts
import SwiftUI

struct StatsView: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme

    var body: some View {
        let stats = StatsViewModel(data: app.data, facts: app.factStats)
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                PageHeader(title: "Statistik", subtitle: "Varje repetition syns här, takt för takt.")

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4), spacing: 14) {
                    MetricCard(title: "Svar totalt", value: "\(stats.totalAnswered)", systemImage: "number")
                    MetricCard(title: "Träffsäkerhet", value: formatPercent(stats.accuracy), systemImage: "scope")
                    MetricCard(title: "Snittid per svar", value: formatSeconds(stats.averageSeconds), systemImage: "timer")
                    MetricCard(title: "Pass", value: "\(stats.sessionCount)", systemImage: "list.bullet")
                    MetricCard(title: "Längsta streak", value: "\(stats.longestStreak) dagar", systemImage: "flame.fill")
                    MetricCard(title: "Bästa combo", value: "\(stats.bestCombo)", systemImage: "bolt.fill")
                    MetricCard(title: "Behärskade", value: "\(app.masteredCount)/\(Tables.uniqueFactCount)", systemImage: "square.grid.3x3.fill")
                    MetricCard(title: "Nivå", value: "\(app.level.number)", systemImage: "graduationcap.fill")
                }

                if stats.daily.isEmpty {
                    Card {
                        ContentUnavailableView(
                            "Inga pass ännu",
                            systemImage: "chart.xyaxis.line",
                            description: Text("Kör ett pass så har grafen något att göra.")
                        )
                    }
                } else {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Träffsäkerhet över tid").font(.headline)
                            Chart(stats.daily) { p in
                                AreaMark(x: .value("Dag", p.date, unit: .day), y: .value("Träffsäkerhet", p.accuracy))
                                    .foregroundStyle(theme.accent.opacity(0.15))
                                LineMark(x: .value("Dag", p.date, unit: .day), y: .value("Träffsäkerhet", p.accuracy))
                                    .foregroundStyle(theme.accent)
                                PointMark(x: .value("Dag", p.date, unit: .day), y: .value("Träffsäkerhet", p.accuracy))
                                    .foregroundStyle(theme.accent)
                            }
                            .chartYScale(domain: 0...100)
                            .chartYAxis { AxisMarks { v in AxisGridLine(); AxisValueLabel { Text("\(v.as(Int.self) ?? 0) %") } } }
                            .frame(height: 200)
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Snittid per svar").font(.headline)
                            Chart(stats.daily) { p in
                                BarMark(x: .value("Dag", p.date, unit: .day), y: .value("Sekunder", p.averageSeconds))
                                    .foregroundStyle(theme.accent.gradient)
                            }
                            .chartYAxisLabel("sekunder")
                            .frame(height: 180)
                        }
                    }
                }

                HStack(alignment: .top, spacing: 14) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Personbästa").font(.headline)
                            ForEach(stats.personalBests, id: \.mode) { item in
                                HStack {
                                    Label(item.mode.title, systemImage: item.mode.systemImage)
                                    Spacer()
                                    Text(item.value.map { "\($0) \(item.mode.scoreLabel)" } ?? "–")
                                        .monospacedDigit()
                                        .foregroundStyle(theme.secondaryText)
                                }
                            }
                        }
                    }
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Svagaste kombinationerna").font(.headline)
                            if stats.weakest.isEmpty {
                                Text("Inga svaga stämmor ännu.").foregroundStyle(theme.secondaryText)
                            }
                            ForEach(stats.weakest, id: \.key) { s in
                                HStack {
                                    Circle().fill(masteryColor(s.mastery)).frame(width: 10, height: 10)
                                    Text("\(s.key.low) × \(s.key.high)").monospacedDigit()
                                    Spacer()
                                    Text("\(formatPercent(s.accuracy)) · \(formatSeconds(s.averageTimeMs.map { $0 / 1000 }))")
                                        .monospacedDigit()
                                        .foregroundStyle(theme.secondaryText)
                                }
                            }
                        }
                    }
                }
            }
            .padding(28)
        }
    }
}
