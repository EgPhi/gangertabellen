import Foundation

/// Tabellerna som appen tränar.
enum Tables {
    static let range = 3...15
    static let all = Array(range)
    /// Antal unika fakta när a × b och b × a räknas som samma (13 + 12 + … + 1).
    static let uniqueFactCount = 91
}

/// En multiplikationsfakta, normaliserad så att 7 × 9 och 9 × 7 blir samma nyckel.
struct FactKey: Hashable, Codable, Comparable, Identifiable {
    let low: Int
    let high: Int

    init(_ a: Int, _ b: Int) {
        low = min(a, b)
        high = max(a, b)
    }

    var id: String { "\(low)x\(high)" }
    var product: Int { low * high }

    func involves(_ table: Int) -> Bool { low == table || high == table }

    static func < (lhs: FactKey, rhs: FactKey) -> Bool {
        (lhs.low, lhs.high) < (rhs.low, rhs.high)
    }
}

/// En fråga som visas för användaren. Ordningen (a, b) är den som visas.
struct Question: Identifiable, Equatable {
    let id = UUID()
    let a: Int
    let b: Int

    var answer: Int { a * b }
    var fact: FactKey { FactKey(a, b) }
    var text: String { "\(a) × \(b)" }
}

/// Statistik och Leitner-låda för en fakta.
struct FactStat: Codable, Equatable {
    var key: FactKey
    var attempts = 0
    var correct = 0
    var totalTimeMs = 0
    var box = 1
    var lastPracticed: Date?

    init(key: FactKey) { self.key = key }

    var isSeen: Bool { attempts > 0 }
    var accuracy: Double { attempts == 0 ? 0 : Double(correct) / Double(attempts) }
    var averageTimeMs: Double? { attempts == 0 ? nil : Double(totalTimeMs) / Double(attempts) }

    /// 0…1, eller nil om kombinationen aldrig övats. Väger Leitner-låda (som bakar in fart) och träffsäkerhet.
    var mastery: Double? {
        guard isSeen else { return nil }
        let boxPart = Double(box - 1) / Double(LeitnerScheduler.boxCount - 1)
        return min(1, max(0, boxPart * 0.7 + accuracy * 0.3))
    }
}
