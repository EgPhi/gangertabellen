import Foundation
import Testing
@testable import Gangertabell

@Suite("Poängberäkning och nivåer")
struct ScoreCalculatorTests {
    @Test("Combomultiplikator x1, x2, x3, x5", arguments: [
        (0, 1), (1, 1), (4, 1), (5, 2), (9, 2), (10, 3), (19, 3), (20, 5), (100, 5),
    ])
    func multiplier(combo: Int, expected: Int) {
        #expect(ScoreCalculator.multiplier(forCombo: combo) == expected)
    }

    @Test("Fartbonus", arguments: [
        (500, 10), (1499, 10), (1500, 5), (2999, 5), (3000, 2), (4999, 2), (5000, 0), (20000, 0),
    ])
    func speedBonus(ms: Int, expected: Int) {
        #expect(ScoreCalculator.speedBonus(timeMs: ms) == expected)
    }

    @Test("Fel svar ger noll XP oavsett fart och combo")
    func wrongGivesZero() {
        #expect(ScoreCalculator.xp(correct: false, timeMs: 100, combo: 50) == 0)
    }

    @Test("XP = (bas + fartbonus) × multiplikator")
    func xpFormula() {
        #expect(ScoreCalculator.xp(correct: true, timeMs: 6000, combo: 1) == 10)
        #expect(ScoreCalculator.xp(correct: true, timeMs: 1000, combo: 1) == 20)
        #expect(ScoreCalculator.xp(correct: true, timeMs: 2000, combo: 5) == 30)
        #expect(ScoreCalculator.xp(correct: true, timeMs: 4000, combo: 10) == 36)
        #expect(ScoreCalculator.xp(correct: true, timeMs: 1000, combo: 20) == 100)
    }

    @Test("Combomilstolpar")
    func milestones() {
        let hits = (1...60).filter(ScoreCalculator.isComboMilestone)
        #expect(hits == [5, 10, 20, 30, 40, 50, 60])
    }

    @Test("Mynt")
    func coins() {
        #expect(ScoreCalculator.coins(forXP: 0, completed: false) == 0)
        #expect(ScoreCalculator.coins(forXP: 99, completed: false) == 9)
        #expect(ScoreCalculator.coins(forXP: 250, completed: true) == 30)
    }

    @Test("Nivåer och titlar")
    func levels() {
        #expect(LevelSystem.level(forXP: 0).title == "Ostämd")
        #expect(LevelSystem.level(forXP: 149).number == 1)
        #expect(LevelSystem.level(forXP: 150).title == "Uppsjungen")
        #expect(LevelSystem.level(forXP: 5_200).title == "Solist i Stadshuset")
        #expect(LevelSystem.level(forXP: 10_000_000).number == LevelSystem.levels.count)
        #expect(LevelSystem.progress(forXP: 75) == 0.5)
        #expect(LevelSystem.progress(forXP: 10_000_000) == 1)
    }

    @Test("Nivågränserna är strikt stigande")
    func levelsAscending() {
        let xs = LevelSystem.levels.map(\.minXP)
        #expect(zip(xs, xs.dropFirst()).allSatisfy { $0 < $1 })
        #expect(LevelSystem.levels.map(\.number) == Array(1...LevelSystem.levels.count))
    }
}

@Suite("Streak")
struct StreakTrackerTests {
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return c
    }

    private func day(_ d: Int, hour: Int = 12) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 3, day: d, hour: hour))!
    }

    @Test("Första passet ger streak 1")
    func first() {
        let (s, _) = StreakTracker.registerActivity(StreakState(), on: day(1), calendar: cal)
        #expect(s.current == 1 && s.longest == 1)
    }

    @Test("Flera pass samma dag ändrar inget")
    func sameDay() {
        let (s1, _) = StreakTracker.registerActivity(StreakState(), on: day(1, hour: 8), calendar: cal)
        let (s2, _) = StreakTracker.registerActivity(s1, on: day(1, hour: 23), calendar: cal)
        #expect(s2 == s1)
    }

    @Test("Dag efter dag ökar streaken och dag 7 ger en frys")
    func consecutive() {
        var s = StreakState()
        var earned = false
        for d in 1...7 {
            let (n, e) = StreakTracker.registerActivity(s, on: day(d), calendar: cal)
            s = n
            if e.earnedFreeze { earned = true }
        }
        #expect(s.current == 7)
        #expect(s.freezes == 1)
        #expect(earned)
    }

    @Test("Frys räddar en missad dag")
    func freezeSaves() {
        var s = StreakState(current: 4, longest: 4, lastActiveDay: cal.startOfDay(for: day(4)), freezes: 1)
        let (n, e) = StreakTracker.registerActivity(s, on: day(6), calendar: cal)
        s = n
        #expect(s.current == 5)
        #expect(s.freezes == 0)
        #expect(s.freezesUsed == 1)
        #expect(e.usedFreezes == 1)
    }

    @Test("Utan frys bryts streaken")
    func breaks() {
        let s = StreakState(current: 9, longest: 9, lastActiveDay: cal.startOfDay(for: day(1)), freezes: 1)
        let (n, e) = StreakTracker.registerActivity(s, on: day(5), calendar: cal)
        #expect(n.current == 1)
        #expect(n.longest == 9)
        #expect(n.freezes == 1)
        #expect(e.broke)
    }

    @Test("Visad streak blir 0 när den redan är bruten")
    func displayed() {
        let s = StreakState(current: 3, longest: 3, lastActiveDay: cal.startOfDay(for: day(10)), freezes: 0)
        #expect(StreakTracker.displayedStreak(s, now: day(11), calendar: cal) == 3)
        #expect(StreakTracker.displayedStreak(s, now: day(13), calendar: cal) == 0)
    }
}
