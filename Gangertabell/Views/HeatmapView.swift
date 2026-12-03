import SwiftUI

struct HeatmapView: View {
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView([.vertical, .horizontal]) {
            VStack(alignment: .leading, spacing: 20) {
                PageHeader(
                    title: "Heatmap",
                    subtitle: "Behärskning per kombination. \(app.masteredCount) av \(Tables.uniqueFactCount) i högsta lådan. Håll muspekaren över en ruta för detaljer."
                )

                Grid(horizontalSpacing: 3, verticalSpacing: 3) {
                    GridRow {
                        Text("×").font(.headline).frame(width: 34, height: 30)
                        ForEach(Tables.all, id: \.self) { b in
                            Text("\(b)").font(.caption.weight(.bold)).frame(width: 44, height: 30)
                        }
                    }
                    ForEach(Tables.all, id: \.self) { a in
                        GridRow {
                            Text("\(a)").font(.caption.weight(.bold)).frame(width: 34, height: 34)
                            ForEach(Tables.all, id: \.self) { b in
                                cell(FactKey(a, b), a: a, b: b)
                            }
                        }
                    }
                }

                legend
            }
            .padding(28)
        }
    }

    private func cell(_ key: FactKey, a: Int, b: Int) -> some View {
        let stat = app.factStats[key]
        let mastery = stat?.mastery
        return Text("\(a * b)")
            .font(.system(size: 11, weight: .medium).monospacedDigit())
            .foregroundStyle(mastery == nil ? theme.secondaryText : Color.black.opacity(0.75))
            .frame(width: 44, height: 34)
            .background(masteryColor(mastery), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .help(tooltip(a: a, b: b, stat: stat))
    }

    private func tooltip(a: Int, b: Int, stat: FactStat?) -> String {
        guard let s = stat, s.isSeen else { return "\(a) × \(b) = \(a * b)\nInte övad ännu." }
        return """
        \(a) × \(b) = \(a * b)
        Träffsäkerhet: \(formatPercent(s.accuracy)) (\(s.correct)/\(s.attempts))
        Snittid: \(formatSeconds(s.averageTimeMs.map { $0 / 1000 }))
        Leitner-låda: \(s.box) av \(LeitnerScheduler.boxCount)
        """
    }

    private var legend: some View {
        HStack(spacing: 10) {
            Text("Svag").font(.caption)
            LinearGradient(
                colors: stride(from: 0.0, through: 1.0, by: 0.25).map { masteryColor($0) },
                startPoint: .leading, endPoint: .trailing
            )
            .frame(width: 220, height: 12)
            .clipShape(Capsule())
            Text("Behärskad").font(.caption)
            RoundedRectangle(cornerRadius: 3).fill(masteryColor(nil)).frame(width: 14, height: 14)
                .padding(.leading, 16)
            Text("Inte övad").font(.caption)
        }
        .foregroundStyle(theme.secondaryText)
    }
}
