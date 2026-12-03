import Foundation

enum ScoreCalculator {
    static let basePoints = 10

    /// Fartbonus i XP.
    static func speedBonus(timeMs: Int) -> Int {
        switch timeMs {
        case ..<1500: 10
        case ..<3000: 5
        case ..<5000: 2
        default: 0
        }
    }

    /// Combo = antal rätt i rad, inklusive det aktuella svaret.
    static func multiplier(forCombo combo: Int) -> Int {
        switch combo {
        case 20...: 5
        case 10...: 3
        case 5...: 2
        default: 1
        }
    }

    static func xp(correct: Bool, timeMs: Int, combo: Int) -> Int {
        guard correct else { return 0 }
        return (basePoints + speedBonus(timeMs: timeMs)) * multiplier(forCombo: combo)
    }

    /// Visas combokommentar? Vid varje ny multiplikator och sedan var tionde rätt.
    static func isComboMilestone(_ combo: Int) -> Bool {
        combo == 5 || combo == 10 || combo == 20 || (combo > 20 && combo % 10 == 0)
    }

    /// XP-mynt för ett pass.
    static func coins(forXP xp: Int, completed: Bool) -> Int {
        max(0, xp) / 10 + (completed ? 5 : 0)
    }

    static let coinsPerAchievement = 25
}
