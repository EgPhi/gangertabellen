import SwiftUI

/// Rundad yta i temats färg.
struct Card<Content: View>: View {
    @Environment(\.theme) private var theme
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    var systemImage: String?
    @Environment(\.theme) private var theme

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    if let systemImage { Image(systemName: systemImage).foregroundStyle(theme.accent) }
                    Text(title).font(.caption.weight(.semibold)).foregroundStyle(theme.secondaryText)
                }
                Text(value)
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
    }
}

struct PageHeader: View {
    let title: String
    var subtitle: String?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.largeTitle.weight(.bold))
            if let subtitle {
                Text(subtitle).font(.callout).foregroundStyle(theme.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Färg för behärskningsgrad 0…1 (rött → gult → grönt). nil = aldrig övad.
func masteryColor(_ mastery: Double?) -> Color {
    guard let mastery else { return Color.gray.opacity(0.18) }
    return Color(hue: 0.33 * mastery, saturation: 0.72, brightness: 0.86)
}

func formatSeconds(_ seconds: Double?) -> String {
    guard let seconds else { return "–" }
    return String(format: "%.1f s", seconds).replacingOccurrences(of: ".", with: ",")
}

func formatPercent(_ fraction: Double) -> String {
    "\(Int((fraction * 100).rounded())) %"
}
