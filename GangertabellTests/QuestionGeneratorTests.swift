import Foundation
import Testing
@testable import Gangertabell

@Suite("Frågegenerator")
struct QuestionGeneratorTests {
    private var utc: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        utc.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    @Test("a × b och b × a är samma fakta")
    func factKeyIsNormalized() {
        #expect(FactKey(9, 7) == FactKey(7, 9))
        #expect(FactKey(9, 7).low == 7)
        #expect(FactKey(9, 7).id == "7x9")
        #expect(Question(a: 9, b: 7).fact == Question(a: 7, b: 9).fact)
    }

    @Test("Poolen för alla tabeller har 91 unika fakta")
    func fullPool() {
        #expect(QuestionGenerator.pool(for: Set(Tables.all)).count == Tables.uniqueFactCount)
    }

    @Test("Poolen för en tabell har 13 fakta som alla innehåller tabellen")
    func singleTablePool() {
        let pool = QuestionGenerator.pool(for: [7])
        #expect(pool.count == 13)
        #expect(pool.allSatisfy { $0.involves(7) })
    }

    @Test("Ogiltiga tabeller ignoreras och tomt val ger alla tabeller")
    func invalidTables() {
        #expect(QuestionGenerator(tables: []).tables == Set(Tables.all))
        #expect(QuestionGenerator(tables: [2, 16]).tables == Set(Tables.all))
        #expect(QuestionGenerator(tables: [2, 5]).tables == [5])
    }

    @Test("Genererade frågor håller sig till valda tabeller och 3–15")
    func respectsSelection() {
        let gen = QuestionGenerator(tables: [4, 12])
        var rng = SeededGenerator(seed: 42)
        for _ in 0..<2000 {
            let q = gen.next(stats: [:], using: &rng)
            #expect(q.fact.involves(4) || q.fact.involves(12))
            #expect(Tables.range.contains(q.a) && Tables.range.contains(q.b))
            #expect(q.answer == q.a * q.b)
        }
    }

    @Test("Nyligen visade fakta undviks")
    func avoidsRecent() {
        let gen = QuestionGenerator(tables: [3])
        let recent = [FactKey(3, 3), FactKey(3, 4), FactKey(3, 5)]
        var rng = SeededGenerator(seed: 7)
        for _ in 0..<500 {
            #expect(!recent.contains(gen.next(stats: [:], avoiding: recent, using: &rng).fact))
        }
    }

    @Test("Svaga fakta visas oftare än behärskade")
    func weakFactsAppearMoreOften() {
        let now = Date()
        let gen = QuestionGenerator(tables: [6])
        let weak = FactKey(6, 7)
        var stats: [FactKey: FactStat] = [:]
        for fact in gen.pool {
            var s = FactStat(key: fact)
            s.attempts = 10
            s.correct = fact == weak ? 3 : 10
            s.box = fact == weak ? 1 : 5
            s.lastPracticed = now
            stats[fact] = s
        }
        var rng = SeededGenerator(seed: 1234)
        var counts: [FactKey: Int] = [:]
        for _ in 0..<5000 {
            counts[gen.next(stats: stats, now: now, using: &rng).fact, default: 0] += 1
        }
        let weakCount = counts[weak, default: 0]
        let otherMax = counts.filter { $0.key != weak }.values.max() ?? 0
        // Vikt 16 mot 1: den svaga ska dyka upp klart oftare än någon annan.
        #expect(weakCount > otherMax * 5)
    }

    @Test("Viktad slumpning respekterar nollvikter")
    func weightedPickZero() {
        var rng = SeededGenerator(seed: 9)
        for _ in 0..<200 {
            #expect(QuestionGenerator.weightedPick(["a", "b", "c"], weights: [0, 1, 0], using: &rng) == "b")
        }
    }

    @Test("Daglig utmaning är deterministisk per datum")
    func dailyIsDeterministic() {
        let a = QuestionGenerator.dailyQuestions(for: date(2026, 12, 3), calendar: utc)
        let b = QuestionGenerator.dailyQuestions(for: date(2026, 12, 3), calendar: utc)
        #expect(a.map(\.text) == b.map(\.text))

        let other = QuestionGenerator.dailyQuestions(for: date(2026, 12, 4), calendar: utc)
        #expect(a.map(\.text) != other.map(\.text))
    }

    @Test("Daglig utmaning har 20 unika fakta inom 3–15")
    func dailyShape() {
        let qs = QuestionGenerator.dailyQuestions(for: date(2027, 1, 15), calendar: utc)
        #expect(qs.count == 20)
        #expect(Set(qs.map(\.fact)).count == 20)
        #expect(qs.allSatisfy { Tables.range.contains($0.a) && Tables.range.contains($0.b) })
    }

    @Test("Seed bygger på datum, inte klockslag")
    func seedIgnoresTime() {
        let morning = utc.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 1))!
        let evening = utc.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 23))!
        #expect(QuestionGenerator.dailySeed(for: morning, calendar: utc) == QuestionGenerator.dailySeed(for: evening, calendar: utc))
        #expect(QuestionGenerator.dailySeed(for: morning, calendar: utc) == 20_260_601)
    }

    @Test("SeededGenerator ger samma sekvens för samma seed")
    func seededGenerator() {
        var a = SeededGenerator(seed: 99)
        var b = SeededGenerator(seed: 99)
        for _ in 0..<50 { #expect(a.next() == b.next()) }
        var c = SeededGenerator(seed: 1)
        for _ in 0..<1000 { #expect((0..<13).contains(c.nextInt(below: 13))) }
    }
}
