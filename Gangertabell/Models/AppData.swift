import Foundation

/// Ett avslutat pass.
struct SessionRecord: Codable, Identifiable, Equatable {
    var id = UUID()
    var mode: GameMode
    var date: Date
    var questions: Int
    var correct: Int
    var bestCombo: Int
    var xp: Int
    var totalTimeMs: Int
    var score: Int
    var completed: Bool

    var accuracy: Double { questions == 0 ? 0 : Double(correct) / Double(questions) }
    var averageTimeMs: Double { questions == 0 ? 0 : Double(totalTimeMs) / Double(questions) }
}

struct AppSettings: Codable, Equatable {
    var soundOn = true
    var animationsOn = true
    var selectedTables: [Int] = Tables.all
    var selectedThemeID = "standard"
}

struct Profile: Codable, Equatable {
    var xp = 0
    var coins = 0
    var totalCorrect = 0
    var totalAnswered = 0
    var bestCombo = 0
    var fastAnswers = 0
    var streak = StreakState()
    var unlockedAchievements: [String: Date] = [:]
    var ownedThemes: Set<String> = ["standard"]
    /// Nyckel = GameMode.rawValue.
    var personalBests: [String: Int] = [:]
    /// Dagar (yyyy-MM-dd) då den dagliga utmaningen slutförts.
    var dailyCompletedDays: [String] = []
    var dailyPerfectCount = 0
    /// Antal gånger användaren delat ett resultat.
    var sharedResults = 0
}

extension Profile {
    /// Tolerant avkodning: saknade fält (t.ex. från en äldre version av appen) får standardvärden.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Profile()
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? d.xp
        coins = try c.decodeIfPresent(Int.self, forKey: .coins) ?? d.coins
        totalCorrect = try c.decodeIfPresent(Int.self, forKey: .totalCorrect) ?? d.totalCorrect
        totalAnswered = try c.decodeIfPresent(Int.self, forKey: .totalAnswered) ?? d.totalAnswered
        bestCombo = try c.decodeIfPresent(Int.self, forKey: .bestCombo) ?? d.bestCombo
        fastAnswers = try c.decodeIfPresent(Int.self, forKey: .fastAnswers) ?? d.fastAnswers
        streak = try c.decodeIfPresent(StreakState.self, forKey: .streak) ?? d.streak
        unlockedAchievements = try c.decodeIfPresent([String: Date].self, forKey: .unlockedAchievements) ?? d.unlockedAchievements
        ownedThemes = try c.decodeIfPresent(Set<String>.self, forKey: .ownedThemes) ?? d.ownedThemes
        personalBests = try c.decodeIfPresent([String: Int].self, forKey: .personalBests) ?? d.personalBests
        dailyCompletedDays = try c.decodeIfPresent([String].self, forKey: .dailyCompletedDays) ?? d.dailyCompletedDays
        dailyPerfectCount = try c.decodeIfPresent(Int.self, forKey: .dailyPerfectCount) ?? d.dailyPerfectCount
        sharedResults = try c.decodeIfPresent(Int.self, forKey: .sharedResults) ?? d.sharedResults
    }
}

/// Allt som sparas på disk.
struct AppData: Codable, Equatable {
    var version = 1
    var profile = Profile()
    var settings = AppSettings()
    var facts: [FactStat] = []
    var sessions: [SessionRecord] = []
}
