import SwiftUI

// MARK: - Former

/// Stadshustornet med tre kronor i toppen.
struct CityHallTowerShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        let cx = r.midX

        // Tornkropp
        let bodyW = w * 0.34
        p.addRect(CGRect(x: cx - bodyW / 2, y: r.minY + h * 0.30, width: bodyW, height: h * 0.70))
        // Klockvåning, något bredare
        let belfryW = w * 0.42
        p.addRect(CGRect(x: cx - belfryW / 2, y: r.minY + h * 0.24, width: belfryW, height: h * 0.07))
        // Smal överdel
        let topW = w * 0.20
        p.addRect(CGRect(x: cx - topW / 2, y: r.minY + h * 0.14, width: topW, height: h * 0.10))
        // Spira
        p.move(to: CGPoint(x: cx - topW * 0.3, y: r.minY + h * 0.14))
        p.addLine(to: CGPoint(x: cx, y: r.minY + h * 0.08))
        p.addLine(to: CGPoint(x: cx + topW * 0.3, y: r.minY + h * 0.14))
        p.closeSubpath()

        // Tre kronor
        let crownW = w * 0.14, crownH = h * 0.035
        let crownY = r.minY + h * 0.01
        for dx in [-crownW * 1.15, 0, crownW * 1.15] {
            let x0 = cx + dx - crownW / 2
            p.move(to: CGPoint(x: x0, y: crownY + crownH))
            p.addLine(to: CGPoint(x: x0, y: crownY))
            p.addLine(to: CGPoint(x: x0 + crownW * 0.25, y: crownY + crownH * 0.55))
            p.addLine(to: CGPoint(x: x0 + crownW * 0.5, y: crownY - crownH * 0.2))
            p.addLine(to: CGPoint(x: x0 + crownW * 0.75, y: crownY + crownH * 0.55))
            p.addLine(to: CGPoint(x: x0 + crownW, y: crownY))
            p.addLine(to: CGPoint(x: x0 + crownW, y: crownY + crownH))
            p.closeSubpath()
        }
        return p
    }
}

/// Tre pyramider vid Giza.
struct PyramidsShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let specs: [(x: CGFloat, base: CGFloat, height: CGFloat)] = [
            (0.30, 0.55, 0.95), (0.68, 0.42, 0.70), (0.90, 0.22, 0.38),
        ]
        for s in specs {
            let cx = r.minX + r.width * s.x
            let half = r.width * s.base / 2
            p.move(to: CGPoint(x: cx - half, y: r.maxY))
            p.addLine(to: CGPoint(x: cx, y: r.maxY - r.height * s.height))
            p.addLine(to: CGPoint(x: cx + half, y: r.maxY))
            p.closeSubpath()
        }
        return p
    }
}

/// Fem notlinjer.
struct StaffLinesShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        for i in 0..<5 {
            let y = r.minY + r.height * CGFloat(i) / 4
            p.move(to: CGPoint(x: r.minX, y: y))
            p.addLine(to: CGPoint(x: r.maxX, y: y))
        }
        return p
    }
}

/// Nothuvuden och skaft placerade på notlinjerna.
struct NotesShape: Shape {
    /// (x 0…1, notlinjesteg 0…8 där 0 = översta linjen)
    var notes: [(CGFloat, Int)] = [(0.12, 6), (0.24, 4), (0.36, 5), (0.50, 2), (0.62, 3), (0.76, 1), (0.88, 4)]

    func path(in r: CGRect) -> Path {
        var p = Path()
        let step = r.height / 8
        let headW = step * 2.6, headH = step * 1.8
        for (x, pos) in notes {
            let cx = r.minX + r.width * x
            let cy = r.minY + step * CGFloat(pos)
            let head = CGRect(x: cx - headW / 2, y: cy - headH / 2, width: headW, height: headH)
            p.addEllipse(in: head)
            // Skaft uppåt
            p.addRect(CGRect(x: head.maxX - step * 0.25, y: cy - step * 6, width: step * 0.25, height: step * 6))
        }
        return p
    }
}

/// Alve: en mystisk, svävande siluett i huva. Inga ansiktsdetaljer.
struct AlveFigureShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        let cx = r.midX
        // Huva
        p.addEllipse(in: CGRect(x: cx - w * 0.22, y: r.minY, width: w * 0.44, height: h * 0.30))
        // Mantel som vidgar sig och slutar i en mjuk våg
        p.move(to: CGPoint(x: cx - w * 0.20, y: r.minY + h * 0.20))
        p.addQuadCurve(to: CGPoint(x: r.minX + w * 0.04, y: r.minY + h * 0.86),
                       control: CGPoint(x: r.minX + w * 0.08, y: r.minY + h * 0.45))
        p.addQuadCurve(to: CGPoint(x: cx - w * 0.10, y: r.minY + h * 0.90),
                       control: CGPoint(x: cx - w * 0.28, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: cx + w * 0.10, y: r.minY + h * 0.90),
                       control: CGPoint(x: cx, y: r.minY + h * 0.80))
        p.addQuadCurve(to: CGPoint(x: r.maxX - w * 0.04, y: r.minY + h * 0.86),
                       control: CGPoint(x: cx + w * 0.28, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: cx + w * 0.20, y: r.minY + h * 0.20),
                       control: CGPoint(x: r.maxX - w * 0.08, y: r.minY + h * 0.45))
        p.closeSubpath()
        return p
    }
}

// MARK: - Dekor

/// Bakgrundsdekor: Stadshustornet, notrad och pyramider i låg opacitet.
struct DecorBackground: View {
    var intensity: Double = 1
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                // Notrad överst
                ZStack {
                    StaffLinesShape().stroke(theme.accent, lineWidth: 1)
                    NotesShape().fill(theme.accent)
                }
                .frame(width: w * 0.55, height: 44)
                .position(x: w * 0.62, y: 70)
                .opacity(0.10 * intensity)

                // Stadshustornet nere till vänster
                CityHallTowerShape()
                    .fill(theme.accent)
                    .frame(width: 120, height: 300)
                    .position(x: 80, y: h - 150)
                    .opacity(0.09 * intensity)

                // Pyramider nere till höger
                PyramidsShape()
                    .fill(theme.accent)
                    .frame(width: 320, height: 150)
                    .position(x: w - 180, y: h - 75)
                    .opacity(0.08 * intensity)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Visar en ordgrafik-banner i monospace.
struct WordArtBanner: View {
    let art: WordArt
    var caption: String?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(art.art)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.accent)
                .lineSpacing(0)
                .fixedSize()
            if let caption {
                Text(caption)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.text)
                    .fixedSize()
            }
        }
        .accessibilityLabel(art.title)
    }
}

/// Alve svävar i ett hörn med en pratbubbla.
struct AlveOverlay: View {
    let message: String
    let onDismiss: () -> Void
    @Environment(\.theme) private var theme
    @Environment(AppState.self) private var app
    @State private var floating = false

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Alve")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(theme.accent)
                Text(message)
                    .font(.callout.italic())
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: 280, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            AlveFigureShape()
                .fill(
                    LinearGradient(colors: [theme.accent.opacity(0.85), theme.accent.opacity(0.25)],
                                   startPoint: .top, endPoint: .bottom)
                )
                .frame(width: 46, height: 72)
                .shadow(color: theme.accent.opacity(0.7), radius: 14)
                .shadow(color: theme.accent.opacity(0.35), radius: 28)
                .offset(y: floating ? -7 : 7)
        }
        .padding(20)
        .onTapGesture(perform: onDismiss)
        .help("Klicka för att låta Alve sväva vidare")
        .onAppear {
            guard app.animationsOn else { return }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { floating = true }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Alve säger: \(message)")
    }
}
