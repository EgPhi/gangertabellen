import Foundation

/// Villkorstyper som kan användas i achievements.json.
enum ConditionType: String, Codable {
    case totalCorrect       // totalt antal rätt ≥ value
    case totalSessions      // antal pass ≥ value
    case streakDays         // längsta streak ≥ value
    case bestCombo          // bästa combo ≥ value
    case sessionAfterHour   // pass avslutat kl. value eller senare (eller före 04)
    case sessionBeforeHour  // pass avslutat mellan 04 och value
    case perfectTable       // alla frågor i tabell value rätt utan fel i ett pass
    case sessionsInDay      // antal pass samma dag ≥ value
    case sprintScore        // rätt i en slutförd Sprint ≥ value
    case survivalScore      // rätt i en slutförd Överlevnad ≥ value
    case dailyCompleted     // antal slutförda dagliga utmaningar ≥ value
    case dailyPerfect       // antal felfria dagliga utmaningar ≥ value
    case fastAnswers        // antal svar under 1,5 s ≥ value
    case masteredFacts      // antal fakta i högsta Leitner-lådan ≥ value
    case themesOwned        // antal ägda teman (inkl. standard) ≥ value
    case level              // nivå ≥ value
    case freezeUsed         // antal använda streak-frys ≥ value
    case perfectSession     // slutfört pass med minst value frågor och noll fel
    case sharedResults      // antal delade resultat ≥ value
    case unknown

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = ConditionType(rawValue: raw) ?? .unknown
    }
}

struct AchievementCondition: Codable, Equatable {
    let type: ConditionType
    let value: Int
}

struct AchievementDefinition: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let description: String
    let icon: String
    let condition: AchievementCondition
}

struct AchievementContext {
    var profile: Profile
    var session: SessionRecord?
    var sessionsToday = 0
    var totalSessions = 0
    var perfectTables: Set<Int> = []
    var masteredFacts = 0
    var hour = 12
}

enum AchievementEngine {
    static func isSatisfied(_ c: AchievementCondition, in ctx: AchievementContext) -> Bool {
        let v = c.value
        let p = ctx.profile
        switch c.type {
        case .totalCorrect: return p.totalCorrect >= v
        case .totalSessions: return ctx.totalSessions >= v
        case .streakDays: return p.streak.longest >= v
        case .bestCombo: return p.bestCombo >= v
        case .sessionAfterHour: return ctx.session != nil && (ctx.hour >= v || ctx.hour < 4)
        case .sessionBeforeHour: return ctx.session != nil && ctx.hour >= 4 && ctx.hour < v
        case .perfectTable: return ctx.perfectTables.contains(v)
        case .sessionsInDay: return ctx.sessionsToday >= v
        case .sprintScore:
            guard let s = ctx.session, s.mode == .sprint, s.completed else { return false }
            return s.score >= v
        case .survivalScore:
            guard let s = ctx.session, s.mode == .survival, s.completed else { return false }
            return s.score >= v
        case .dailyCompleted: return p.dailyCompletedDays.count >= v
        case .dailyPerfect: return p.dailyPerfectCount >= v
        case .fastAnswers: return p.fastAnswers >= v
        case .masteredFacts: return ctx.masteredFacts >= v
        case .themesOwned: return p.ownedThemes.count >= v
        case .level: return LevelSystem.level(forXP: p.xp).number >= v
        case .freezeUsed: return p.streak.freezesUsed >= v
        case .perfectSession:
            guard let s = ctx.session, s.completed else { return false }
            return s.questions >= v && s.correct == s.questions
        case .sharedResults: return p.sharedResults >= v
        case .unknown: return false
        }
    }

    static func newlyUnlocked(
        _ definitions: [AchievementDefinition],
        context: AchievementContext,
        alreadyUnlocked: Set<String>
    ) -> [AchievementDefinition] {
        definitions.filter { !alreadyUnlocked.contains($0.id) && isSatisfied($0.condition, in: context) }
    }
}
