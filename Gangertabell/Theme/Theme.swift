import SwiftUI

/// Ett tema som det står i themes.json. Färger är "#RRGGBB"; utelämnad färg = systemfärg.
struct ThemeDefinition: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let price: Int
    var colorScheme: String?
    var font: String?
    var background: String?
    var surface: String?
    var accent: String?
    var text: String?
    var secondaryText: String?
    var correct: String?
    var wrong: String?
    /// Id för ordgrafik (WordArt.swift) som hör till temat, t.ex. på delningsbilden.
    var wordArt: String?

    static let standard = ThemeDefinition(
        id: "standard", name: "Standard",
        description: "Följer systemets ljusa eller mörka läge.", price: 0
    )
}

struct Theme {
    let definition: ThemeDefinition

    static let standard = Theme(definition: .standard)

    var background: Color { Color(hex: definition.background) ?? Color(nsColor: .windowBackgroundColor) }
    var surface: Color { Color(hex: definition.surface) ?? Color(nsColor: .controlBackgroundColor) }
    var accent: Color { Color(hex: definition.accent) ?? .accentColor }
    var text: Color { Color(hex: definition.text) ?? .primary }
    var secondaryText: Color { Color(hex: definition.secondaryText) ?? .secondary }
    var correct: Color { Color(hex: definition.correct) ?? .green }
    var wrong: Color { Color(hex: definition.wrong) ?? .red }

    var colorScheme: ColorScheme? {
        switch definition.colorScheme {
        case "dark": .dark
        case "light": .light
        default: nil
        }
    }

    var fontDesign: Font.Design {
        switch definition.font {
        case "monospaced": .monospaced
        case "rounded": .rounded
        case "serif": .serif
        default: .default
        }
    }

    /// Ett par färger för förhandsvisning i butiken.
    var swatches: [Color] { [background, surface, accent, correct, wrong] }
}

extension Color {
    init?(hex: String?) {
        guard var s = hex?.trimmingCharacters(in: .whitespaces), !s.isEmpty else { return nil }
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(
            red: Double((v >> 16) & 0xFF) / 255,
            green: Double((v >> 8) & 0xFF) / 255,
            blue: Double(v & 0xFF) / 255
        )
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = Theme.standard
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

extension View {
    func themed(_ theme: Theme) -> some View {
        environment(\.theme, theme)
            .preferredColorScheme(theme.colorScheme)
            .tint(theme.accent)
            .fontDesign(theme.fontDesign)
            .foregroundStyle(theme.text)
    }
}
