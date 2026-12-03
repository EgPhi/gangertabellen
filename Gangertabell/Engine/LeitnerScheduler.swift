import Foundation

/// Enkel Leitner-modell med fem lådor.
///
/// - Rätt och snabbt: upp en låda.
/// - Rätt men långsamt: stannar i samma låda.
/// - Rätt men mycket långsamt (mer än dubbla gränsen): ner en låda.
/// - Fel: tillbaka till låda 1.
///
/// Låg låda = hög vikt vid slumpning, så svaga kombinationer dyker upp oftare.
struct LeitnerScheduler {
    static let boxCount = 5

    /// Slumpvikt per låda (index 0 = låda 1).
    static let boxWeights: [Double] = [16, 8, 4, 2, 1]
    /// Vikt för kombinationer som aldrig övats.
    static let unseenWeight: Double = 10
    /// Dagar innan en kombination i respektive låda räknas som "dags att repetera".
    static let intervalDays: [Int] = [0, 1, 2, 4, 7]
    /// Förfallna kombinationer får vikten multiplicerad med detta.
    static let dueMultiplier: Double = 2

    var slowThresholdMs = 4000

    func update(_ stat: FactStat, correct: Bool, timeMs: Int, at date: Date) -> FactStat {
        var s = stat
        s.attempts += 1
        s.totalTimeMs += max(0, timeMs)
        s.lastPracticed = date
        if correct {
            s.correct += 1
            if timeMs <= slowThresholdMs {
                s.box = min(Self.boxCount, s.box + 1)
            } else if timeMs > slowThresholdMs * 2 {
                s.box = max(1, s.box - 1)
            }
        } else {
            s.box = 1
        }
        return s
    }

    func isDue(_ stat: FactStat, now: Date) -> Bool {
        guard let last = stat.lastPracticed else { return true }
        let days = Self.intervalDays[clampedBoxIndex(stat.box)]
        return now.timeIntervalSince(last) >= Double(days) * 86_400
    }

    func weight(for stat: FactStat?, now: Date) -> Double {
        guard let stat, stat.isSeen else { return Self.unseenWeight }
        var w = Self.boxWeights[clampedBoxIndex(stat.box)]
        if stat.box > 1 && isDue(stat, now: now) { w *= Self.dueMultiplier }
        return w
    }

    private func clampedBoxIndex(_ box: Int) -> Int {
        min(Self.boxCount, max(1, box)) - 1
    }
}
