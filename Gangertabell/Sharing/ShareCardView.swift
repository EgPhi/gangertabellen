import SwiftUI

/// Delningsbilden. Ritas i exakt pixelstorlek (1 punkt = 1 pixel) och renderas med ImageRenderer.
///
/// Övre och nedre säkerhetszonen (se `ShareFormat.safeRect`) innehåller bara dekor, inga texter,
/// eftersom TikTok och Snapchat lägger sitt eget gränssnitt där.
struct ShareCardView: View {
    let stats: ShareStats
    let funnyLine: String
    let format: ShareFormat
    let palette: SharePalette
    let fontDesign: Font.Design
    let art: WordArt?
    let qrImage: NSImage?

    private var size: CGSize { format.pixelSize }
    private var safe: CGRect { format.safeRect }
    private var isStory: Bool { format == .story }
    /// Skalfaktor för typografi så att 4:5 får plats.
    private var k: CGFloat { isStory ? 1 : 0.8 }

    private var bg: Color { Color(hex: palette.background) ?? .white }
    private var surface: Color { Color(hex: palette.surface) ?? .gray }
    private var accent: Color { Color(hex: palette.accent) ?? .blue }
    private var text: Color { Color(hex: palette.text) ?? .black }
    private var secondary: Color { Color(hex: palette.secondary) ?? .gray }

    var body: some View {
        ZStack(alignment: .topLeading) {
            bg
            decor
            content
                .frame(width: safe.width, height: safe.height)
                .offset(x: safe.minX, y: safe.minY)
        }
        .frame(width: size.width, height: size.height)
        .environment(\.colorScheme, .light)
    }

    // MARK: - Dekor i säkerhetszonerna (ingen text)

    private var decor: some View {
        let topH = size.height * format.safeVerticalFraction
        return ZStack(alignment: .topLeading) {
            // Överst: notrad
            ZStack {
                StaffLinesShape().stroke(accent.opacity(0.35), lineWidth: 3)
                NotesShape().fill(accent.opacity(0.35))
            }
            .frame(width: size.width * 0.8, height: min(110, topH * 0.45))
            .offset(x: size.width * 0.1, y: topH * 0.35)

            // Nederst: Stadshustornet och pyramider
            CityHallTowerShape()
                .fill(accent.opacity(0.22))
                .frame(width: 150, height: max(160, topH * 1.1))
                .offset(x: 70, y: size.height - max(160, topH * 1.1))
            PyramidsShape()
                .fill(accent.opacity(0.18))
                .frame(width: 520, height: max(120, topH * 0.8))
                .offset(x: size.width - 560, y: size.height - max(120, topH * 0.8))
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    // MARK: - Innehåll i säker zon

    private var content: some View {
        VStack(spacing: 26 * k) {
            Text(AppConfig.appName.uppercased())
                .font(.system(size: 34 * k, weight: .heavy, design: fontDesign))
                .tracking(10)
                .foregroundStyle(accent)

            if let art {
                Text(art.art)
                    .font(.system(size: (isStory ? 17 : 12), weight: .semibold, design: .monospaced))
                    .foregroundStyle(accent)
                    .lineSpacing(0)
                    .fixedSize()
            }

            if let badge {
                Text(badge)
                    .font(.system(size: 34 * k, weight: .bold, design: fontDesign))
                    .foregroundStyle(bg)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 10)
                    .background(accent, in: Capsule())
            }

            VStack(spacing: 6 * k) {
                Text(stats.mode.title)
                    .font(.system(size: 52 * k, weight: .semibold, design: fontDesign))
                    .foregroundStyle(secondary)
                Text(ShareTextBuilder.headline(for: stats))
                    .font(.system(size: 92 * k, weight: .black, design: fontDesign))
                    .foregroundStyle(text)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .lineLimit(2)
            }

            HStack(spacing: 18) {
                statBox("Snabbaste svar", ShareTextBuilder.formatSeconds(stats.fastestMs))
                statBox("Längsta combo", "\(stats.bestCombo)")
                statBox("Streak", "\(stats.streak) d")
            }
            statBox("Nivå", stats.levelTitle)

            Text(funnyLine)
                .font(.system(size: 44 * k, weight: .medium, design: fontDesign).italic())
                .foregroundStyle(text)
                .multilineTextAlignment(.center)
                .lineLimit(4)
                .minimumScaleFactor(0.6)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            HStack(spacing: 28) {
                Text(ShareTextBuilder.challengeLine(for: stats))
                    .font(.system(size: 36 * k, weight: .bold, design: fontDesign))
                    .foregroundStyle(text)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let qrImage {
                    Image(nsImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 190 * k, height: 190 * k)
                        .padding(12)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding(24 * k)
            .background(surface, in: RoundedRectangle(cornerRadius: 28))
        }
    }

    private var badge: String? {
        if stats.isLevelUp { return "Ny nivå" }
        if stats.isPersonalBest { return "Nytt personbästa" }
        if let a = stats.newAchievement { return "Ny prestation: \(a)" }
        return nil
    }

    private func statBox(_ title: String, _ value: String) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 26 * k, weight: .semibold, design: fontDesign))
                .foregroundStyle(secondary)
            Text(value)
                .font(.system(size: 46 * k, weight: .bold, design: fontDesign))
                .foregroundStyle(text)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .padding(.vertical, 18 * k)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .background(surface, in: RoundedRectangle(cornerRadius: 22))
    }
}

/// Liten kort-vy för "Dela appen med en vän" (även för README-bild).
struct ShareAppCardView: View {
    let palette: SharePalette
    let qrImage: NSImage?

    var body: some View {
        let accent = Color(hex: palette.accent) ?? .blue
        let text = Color(hex: palette.text) ?? .black
        VStack(spacing: 28) {
            Text(AppConfig.appName.uppercased())
                .font(.system(size: 44, weight: .heavy, design: .serif))
                .tracking(10)
                .foregroundStyle(accent)
            Text("Huvudräkning i tabellerna 3–15.\nKör, scouter, dykning och pyramider.")
                .font(.system(size: 30, weight: .medium, design: .serif))
                .multilineTextAlignment(.center)
                .foregroundStyle(text)
            if let qrImage {
                Image(nsImage: qrImage).interpolation(.none).resizable()
                    .frame(width: 320, height: 320)
                    .padding(20)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 20))
            }
            Text(AppConfig.repositoryURL.absoluteString)
                .font(.system(size: 24, weight: .regular, design: .monospaced))
                .foregroundStyle(text)
        }
        .padding(60)
        .frame(width: 1080, height: 1080)
        .background(Color(hex: palette.background) ?? .white)
        .environment(\.colorScheme, .light)
    }
}
