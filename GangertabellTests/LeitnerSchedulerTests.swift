import Foundation
import Testing
@testable import Gangertabell

@Suite("Spaced repetition (Leitner)")
struct LeitnerSchedulerTests {
    let scheduler = LeitnerScheduler(slowThresholdMs: 4000)
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let key = FactKey(7, 8)

    private func stat(box: Int, last: Date? = nil) -> FactStat {
        var s = FactStat(key: key)
        s.box = box
        s.attempts = 1
        s.correct = 1
        s.lastPracticed = last
        return s
    }

    @Test("Rätt och snabbt flyttar upp en låda")
    func fastCorrectPromotes() {
        let s = scheduler.update(FactStat(key: key), correct: true, timeMs: 1200, at: now)
        #expect(s.box == 2)
        #expect(s.attempts == 1 && s.correct == 1)
        #expect(s.totalTimeMs == 1200)
        #expect(s.lastPracticed == now)
    }

    @Test("Högsta lådan är tak")
    func capsAtTop() {
        let s = scheduler.update(stat(box: 5), correct: true, timeMs: 500, at: now)
        #expect(s.box == LeitnerScheduler.boxCount)
    }

    @Test("Fel skickar tillbaka till låda 1")
    func wrongResets() {
        let s = scheduler.update(stat(box: 4), correct: false, timeMs: 900, at: now)
        #expect(s.box == 1)
        #expect(s.attempts == 2 && s.correct == 1)
    }

    @Test("Rätt men långsamt stannar i samma låda")
    func slowStays() {
        #expect(scheduler.update(stat(box: 3), correct: true, timeMs: 5000, at: now).box == 3)
    }

    @Test("Rätt men mycket långsamt flyttar ner en låda, aldrig under 1")
    func verySlowDemotes() {
        #expect(scheduler.update(stat(box: 3), correct: true, timeMs: 9000, at: now).box == 2)
        #expect(scheduler.update(stat(box: 1), correct: true, timeMs: 9000, at: now).box == 1)
    }

    @Test("Gränsfallet exakt på tröskeln räknas som snabbt")
    func thresholdInclusive() {
        #expect(scheduler.update(stat(box: 2), correct: true, timeMs: 4000, at: now).box == 3)
    }

    @Test("Lägre låda ger högre vikt")
    func weightsDecrease() {
        let weights = (1...5).map { scheduler.weight(for: stat(box: $0, last: now), now: now) }
        #expect(zip(weights, weights.dropFirst()).allSatisfy { $0 > $1 })
    }

    @Test("Aldrig övade fakta har egen vikt")
    func unseenWeight() {
        #expect(scheduler.weight(for: nil, now: now) == LeitnerScheduler.unseenWeight)
        #expect(scheduler.weight(for: FactStat(key: key), now: now) == LeitnerScheduler.unseenWeight)
    }

    @Test("Förfallna fakta får dubbel vikt")
    func dueBoost() {
        let fresh = stat(box: 3, last: now)
        let old = stat(box: 3, last: now.addingTimeInterval(-3 * 86_400))
        #expect(!scheduler.isDue(fresh, now: now))
        #expect(scheduler.isDue(old, now: now))
        #expect(scheduler.weight(for: old, now: now) == scheduler.weight(for: fresh, now: now) * LeitnerScheduler.dueMultiplier)
    }

    @Test("Behärskning: nil om aldrig övad, 1 i högsta lådan med full träffsäkerhet")
    func mastery() {
        #expect(FactStat(key: key).mastery == nil)
        var top = stat(box: 5)
        top.attempts = 4
        top.correct = 4
        #expect(top.mastery == 1)
        var low = stat(box: 1)
        low.attempts = 4
        low.correct = 0
        #expect(low.mastery == 0)
    }

    @Test("Snittid räknas över alla försök")
    func averageTime() {
        var s = FactStat(key: key)
        s = scheduler.update(s, correct: true, timeMs: 1000, at: now)
        s = scheduler.update(s, correct: false, timeMs: 3000, at: now)
        #expect(s.averageTimeMs == 2000)
        #expect(s.accuracy == 0.5)
    }
}

@Suite("Achievements")
struct AchievementEngineTests {
    private func record(_ mode: GameMode, questions: Int, correct: Int, completed: Bool = true) -> SessionRecord {
        SessionRecord(mode: mode, date: Date(), questions: questions, correct: correct, bestCombo: correct,
                      xp: 0, totalTimeMs: 0, score: correct, completed: completed)
    }

    @Test("Totalt antal rätt")
    func totalCorrect() {
        var p = Profile()
        p.totalCorrect = 100
        let ctx = AchievementContext(profile: p)
        #expect(AchievementEngine.isSatisfied(.init(type: .totalCorrect, value: 100), in: ctx))
        #expect(!AchievementEngine.isSatisfied(.init(type: .totalCorrect, value: 101), in: ctx))
    }

    @Test("Nattuggla räknar 23–04")
    func nightOwl() {
        let c = AchievementCondition(type: .sessionAfterHour, value: 23)
        let s = record(.training, questions: 5, correct: 5)
        #expect(AchievementEngine.isSatisfied(c, in: .init(profile: Profile(), session: s, hour: 23)))
        #expect(AchievementEngine.isSatisfied(c, in: .init(profile: Profile(), session: s, hour: 2)))
        #expect(!AchievementEngine.isSatisfied(c, in: .init(profile: Profile(), session: s, hour: 22)))
        #expect(!AchievementEngine.isSatisfied(c, in: .init(profile: Profile(), session: nil, hour: 23)))
    }

    @Test("Sprintpoäng kräver slutförd sprint")
    func sprint() {
        let c = AchievementCondition(type: .sprintScore, value: 20)
        #expect(AchievementEngine.isSatisfied(c, in: .init(profile: Profile(), session: record(.sprint, questions: 25, correct: 20))))
        #expect(!AchievementEngine.isSatisfied(c, in: .init(profile: Profile(), session: record(.sprint, questions: 25, correct: 20, completed: false))))
        #expect(!AchievementEngine.isSatisfied(c, in: .init(profile: Profile(), session: record(.survival, questions: 25, correct: 20))))
    }

    @Test("Redan upplåsta returneras inte igen")
    func newlyUnlocked() {
        let defs = [
            AchievementDefinition(id: "a", name: "A", description: "", icon: "star", condition: .init(type: .totalCorrect, value: 1)),
            AchievementDefinition(id: "b", name: "B", description: "", icon: "star", condition: .init(type: .totalCorrect, value: 1)),
        ]
        var p = Profile()
        p.totalCorrect = 1
        let new = AchievementEngine.newlyUnlocked(defs, context: .init(profile: p), alreadyUnlocked: ["a"])
        #expect(new.map(\.id) == ["b"])
    }

    @Test("Okänd villkorstyp i JSON kraschar inte")
    func unknownType() throws {
        let json = #"[{"id":"x","name":"X","description":"","icon":"star","condition":{"type":"finnsInte","value":1}}]"#
        let defs = try JSONDecoder().decode([AchievementDefinition].self, from: Data(json.utf8))
        #expect(defs.first?.condition.type == .unknown)
        #expect(!AchievementEngine.isSatisfied(defs[0].condition, in: .init(profile: Profile())))
    }
}
