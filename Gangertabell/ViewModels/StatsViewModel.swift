import Foundation

struct DailyPoint: Identifiable {
    let date: Date
    let accuracy: Double
    let averageSeconds: Double
    let answered: Int
    var id: Date { date }
}

/// Färdigräknad statistik för StatsView.
struct StatsViewModel {
    let totalAnswered: Int
    let totalCorrect: Int
    let accuracy: Double
    let averageSeconds: Double?
    let daily: [DailyPoint]
    let weakest: [FactStat]
    let personalBests: [(mode: GameMode, value: Int?)]
    let sessionCount: Int
    let longestStreak: Int
    let bestCombo: Int

    init(data: AppData, facts: [FactKey: FactStat], calendar: Calendar = .current, days: Int = 30) {
        totalAnswered = data.profile.totalAnswered
        totalCorrect = data.profile.totalCorrect
        accuracy = totalAnswered == 0 ? 0 : Double(totalCorrect) / Double(totalAnswered)

        let attempts = facts.values.reduce(0) { $0 + $1.attempts }
        let time = facts.values.reduce(0) { $0 + $1.totalTimeMs }
        averageSeconds = attempts == 0 ? nil : Double(time) / Double(attempts) / 1000

        let grouped = Dictionary(grouping: data.sessions) { calendar.startOfDay(for: $0.date) }
        daily = grouped
            .map { day, sessions in
                let q = sessions.reduce(0) { $0 + $1.questions }
                let c = sessions.reduce(0) { $0 + $1.correct }
                let t = sessions.reduce(0) { $0 + $1.totalTimeMs }
                return DailyPoint(
                    date: day,
                    accuracy: q == 0 ? 0 : Double(c) / Double(q) * 100,
                    averageSeconds: q == 0 ? 0 : Double(t) / Double(q) / 1000,
                    answered: q
                )
            }
            .sorted { $0.date < $1.date }
            .suffix(days)

        weakest = facts.values
            .filter(\.isSeen)
            .sorted {
                let m0 = $0.mastery ?? 0, m1 = $1.mastery ?? 0
                if m0 != m1 { return m0 < m1 }
                return ($0.averageTimeMs ?? 0) > ($1.averageTimeMs ?? 0)
            }
            .prefix(8)
            .map { $0 }

        personalBests = GameMode.allCases.map { ($0, data.profile.personalBests[$0.rawValue]) }
        sessionCount = data.sessions.count
        longestStreak = data.profile.streak.longest
        bestCombo = data.profile.bestCombo
    }
}
