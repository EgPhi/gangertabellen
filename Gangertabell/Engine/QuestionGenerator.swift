import Foundation

struct QuestionGenerator {
    let tables: Set<Int>
    var scheduler = LeitnerScheduler()

    init(tables: Set<Int>, scheduler: LeitnerScheduler = LeitnerScheduler()) {
        let valid = tables.filter { Tables.range.contains($0) }
        self.tables = valid.isEmpty ? Set(Tables.all) : valid
        self.scheduler = scheduler
    }

    /// Alla unika fakta där minst en faktor är en vald tabell (den andra faktorn 3–15).
    static func pool(for tables: Set<Int>) -> [FactKey] {
        var set = Set<FactKey>()
        for t in tables where Tables.range.contains(t) {
            for b in Tables.range { set.insert(FactKey(t, b)) }
        }
        return set.sorted()
    }

    var pool: [FactKey] { Self.pool(for: tables) }

    /// Nästa fråga, viktad efter Leitner-låda. Undviker de senast visade kombinationerna om möjligt.
    func next<G: RandomNumberGenerator>(
        stats: [FactKey: FactStat],
        avoiding recent: [FactKey] = [],
        now: Date = Date(),
        using rng: inout G
    ) -> Question {
        let all = pool
        let filtered = all.filter { !recent.contains($0) }
        let candidates = filtered.isEmpty ? all : filtered
        let weights = candidates.map { scheduler.weight(for: stats[$0], now: now) }
        let fact = Self.weightedPick(candidates, weights: weights, using: &rng)

        // Visa den valda tabellen först ibland, annars slumpad ordning.
        if fact.low == fact.high { return Question(a: fact.low, b: fact.high) }
        return Bool.random(using: &rng)
            ? Question(a: fact.low, b: fact.high)
            : Question(a: fact.high, b: fact.low)
    }

    static func weightedPick<T, G: RandomNumberGenerator>(_ items: [T], weights: [Double], using rng: inout G) -> T {
        precondition(!items.isEmpty && items.count == weights.count)
        let total = weights.reduce(0, +)
        guard total > 0 else { return items[Int.random(in: 0..<items.count, using: &rng)] }
        var r = Double.random(in: 0..<total, using: &rng)
        for (item, w) in zip(items, weights) {
            if r < w { return item }
            r -= w
        }
        return items[items.count - 1]
    }

    // MARK: - Daglig utmaning

    static func dailySeed(for date: Date, calendar: Calendar = .current) -> UInt64 {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let value = (c.year ?? 2000) * 10_000 + (c.month ?? 1) * 100 + (c.day ?? 1)
        return UInt64(value)
    }

    /// Samma frågor för alla på samma datum. Använder alla tabeller och ignorerar personlig statistik.
    static func dailyQuestions(for date: Date, calendar: Calendar = .current, count: Int = 20) -> [Question] {
        var rng = SeededGenerator(seed: dailySeed(for: date, calendar: calendar))
        let n = Tables.all.count
        var used = Set<FactKey>()
        var result: [Question] = []
        let target = min(count, Tables.uniqueFactCount)
        while result.count < target {
            let a = Tables.all[rng.nextInt(below: n)]
            let b = Tables.all[rng.nextInt(below: n)]
            let key = FactKey(a, b)
            if used.insert(key).inserted {
                result.append(Question(a: a, b: b))
            }
        }
        return result
    }
}
