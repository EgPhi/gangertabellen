import Foundation

struct StreakState: Codable, Equatable {
    var current = 0
    var longest = 0
    var lastActiveDay: Date?
    var freezes = 0
    var freezesUsed = 0
}

struct StreakEvent: Equatable {
    var usedFreezes = 0
    var earnedFreeze = false
    var broke = false
    static let none = StreakEvent()
}

enum StreakTracker {
    static let maxFreezes = 3
    /// En frys tjänas in var sjunde dag i rad.
    static let freezeEveryDays = 7

    static func registerActivity(
        _ state: StreakState,
        on date: Date,
        calendar: Calendar = .current
    ) -> (StreakState, StreakEvent) {
        var s = state
        var event = StreakEvent()
        let today = calendar.startOfDay(for: date)

        guard let last = s.lastActiveDay else {
            s.current = 1
            s.longest = max(s.longest, 1)
            s.lastActiveDay = today
            return (s, event)
        }

        let diff = calendar.dateComponents([.day], from: calendar.startOfDay(for: last), to: today).day ?? 0
        if diff <= 0 { return (s, .none) }

        if diff == 1 {
            s.current += 1
        } else {
            let missed = diff - 1
            if s.freezes >= missed {
                s.freezes -= missed
                s.freezesUsed += missed
                event.usedFreezes = missed
                s.current += 1
            } else {
                s.current = 1
                event.broke = true
            }
        }

        s.lastActiveDay = today
        s.longest = max(s.longest, s.current)

        if s.current % freezeEveryDays == 0 && s.freezes < maxFreezes {
            s.freezes += 1
            event.earnedFreeze = true
        }
        return (s, event)
    }

    /// Streaken som den ser ut just nu, utan att registrera aktivitet (0 om den redan är bruten).
    static func displayedStreak(_ state: StreakState, now: Date = Date(), calendar: Calendar = .current) -> Int {
        guard let last = state.lastActiveDay else { return 0 }
        let diff = calendar.dateComponents([.day], from: calendar.startOfDay(for: last), to: calendar.startOfDay(for: now)).day ?? 0
        if diff <= 1 { return state.current }
        return state.freezes >= diff - 1 ? state.current : 0
    }
}
