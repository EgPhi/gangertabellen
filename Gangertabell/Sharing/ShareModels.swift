import CoreGraphics
import Foundation

/// Bildformat för delning.
enum ShareFormat: String, CaseIterable, Identifiable {
    /// 9:16 för TikTok, Snapchat, Instagram Stories och WhatsApp-status.
    case story
    /// 4:5 för vanliga inlägg och chattar.
    case post

    var id: String { rawValue }

    var pixelSize: CGSize {
        switch self {
        case .story: CGSize(width: 1080, height: 1920)
        case .post: CGSize(width: 1080, height: 1350)
        }
    }

    var title: String {
        switch self {
        case .story: "9:16 (story)"
        case .post: "4:5 (inlägg)"
        }
    }

    /// Andel av höjden överst och nederst där inga texter läggs (appernas eget UI hamnar där).
    var safeVerticalFraction: CGFloat {
        switch self {
        case .story: 0.15
        case .post: 0.06
        }
    }

    var safeHorizontalInset: CGFloat { 80 }

    /// Ytan där allt viktigt innehåll ska ligga, i pixlar.
    var safeRect: CGRect {
        let s = pixelSize
        let v = (s.height * safeVerticalFraction).rounded()
        return CGRect(x: safeHorizontalInset, y: v, width: s.width - 2 * safeHorizontalInset, height: s.height - 2 * v)
    }

    var toggled: ShareFormat { self == .story ? .post : .story }
}

/// Det som visas och delas. Bygger bara på resultatet; inga personuppgifter.
struct ShareStats: Equatable {
    var mode: GameMode
    var correct: Int
    var answered: Int
    var fastestMs: Int?
    var bestCombo: Int
    var levelTitle: String
    var streak: Int
    var date: Date
    /// Rätt/fel per fråga i ordning (används för den dagliga utmaningens rutnät).
    var answers: [Bool]
    var isPersonalBest = false
    var isLevelUp = false
    var newAchievement: String?

    init(summary: SessionSummary) {
        let r = summary.record
        mode = r.mode
        correct = r.correct
        answered = r.questions
        fastestMs = summary.fastestMs
        bestCombo = r.bestCombo
        levelTitle = summary.newLevel.title
        streak = summary.streak
        date = r.date
        answers = summary.answers
        isPersonalBest = summary.isPersonalBest
        isLevelUp = summary.isLevelUp
        newAchievement = summary.newAchievements.first?.name
    }

    init(mode: GameMode, correct: Int, answered: Int, fastestMs: Int?, bestCombo: Int,
         levelTitle: String, streak: Int, date: Date, answers: [Bool],
         isPersonalBest: Bool = false, isLevelUp: Bool = false, newAchievement: String? = nil) {
        self.mode = mode
        self.correct = correct
        self.answered = answered
        self.fastestMs = fastestMs
        self.bestCombo = bestCombo
        self.levelTitle = levelTitle
        self.streak = streak
        self.date = date
        self.answers = answers
        self.isPersonalBest = isPersonalBest
        self.isLevelUp = isLevelUp
        self.newAchievement = newAchievement
    }
}

enum ShareTextBuilder {
    /// Platshållare som kan användas i kategorin "share" i comments.json.
    static let placeholders = ["{rätt}", "{antal}", "{combo}", "{läge}", "{nivå}", "{streak}", "{snabbast}"]

    static func fill(_ template: String, with s: ShareStats) -> String {
        var text = template
        let values: [String: String] = [
            "{rätt}": "\(s.correct)",
            "{antal}": "\(s.answered)",
            "{combo}": "\(s.bestCombo)",
            "{läge}": s.mode.title,
            "{nivå}": s.levelTitle,
            "{streak}": "\(s.streak)",
            "{snabbast}": formatSeconds(s.fastestMs),
        ]
        for (key, value) in values {
            text = text.replacingOccurrences(of: key, with: value)
        }
        return text
    }

    static func funnyLine(for stats: ShareStats, comments: CommentProvider) -> String {
        fill(comments.random(.share), with: stats)
    }

    static func formatSeconds(_ ms: Int?) -> String {
        guard let ms else { return "–" }
        return String(format: "%.1f s", Double(ms) / 1000).replacingOccurrences(of: ".", with: ",")
    }

    static func headline(for s: ShareStats) -> String {
        switch s.mode {
        case .sprint: "\(s.correct) rätt på 60 sekunder"
        case .survival: "\(s.correct) rätt innan liven tog slut"
        case .daily: "\(s.correct) av \(s.answered) rätt"
        case .training: "\(s.correct) av \(s.answered) rätt"
        }
    }

    static func challengeLine(for s: ShareStats) -> String {
        "Slå mig i \(s.mode.title.lowercased()) i \(AppConfig.appName). Skanna koden."
    }

    // MARK: - Daglig utmaning (rutnät i stil med Wordle)

    static let correctMark = "🟩"
    static let wrongMark = "🟥"

    /// Rätt/fel som rader med `perRow` tecken. Visar inga frågor, så inget avslöjas.
    static func grid(_ answers: [Bool], perRow: Int = 5) -> String {
        guard perRow > 0, !answers.isEmpty else { return "" }
        return stride(from: 0, to: answers.count, by: perRow)
            .map { start in
                answers[start..<min(start + perRow, answers.count)]
                    .map { $0 ? correctMark : wrongMark }
                    .joined()
            }
            .joined(separator: "\n")
    }

    static func dailyShareText(for s: ShareStats, calendar: Calendar = .current) -> String {
        """
        \(AppConfig.appName) · Daglig utmaning \(AppState.dayKey(s.date, calendar: calendar))
        \(s.correct)/\(s.answered) rätt · längsta combo \(s.bestCombo)
        \(grid(s.answers))
        Samma 20 frågor för alla idag. Slå mig: \(AppConfig.downloadURL.absoluteString)
        """
    }
}

/// Färger för delningsbilden. Hex-strängar så att bilden ser likadan ut oavsett systemets läge.
struct SharePalette: Equatable {
    let background: String
    let surface: String
    let accent: String
    let text: String
    let secondary: String

    static let light = SharePalette(background: "#F7F4EE", surface: "#ECE6DB", accent: "#2F5C8A", text: "#1D1B19", secondary: "#6A645C")
    static let dark = SharePalette(background: "#15161A", surface: "#24262D", accent: "#8DBBFF", text: "#F2F2F2", secondary: "#A3A7B0")

    static func from(_ theme: ThemeDefinition) -> SharePalette {
        let base: SharePalette = theme.colorScheme == "dark" ? .dark : .light
        return SharePalette(
            background: theme.background ?? base.background,
            surface: theme.surface ?? base.surface,
            accent: theme.accent ?? base.accent,
            text: theme.text ?? base.text,
            secondary: theme.secondaryText ?? base.secondary
        )
    }
}
