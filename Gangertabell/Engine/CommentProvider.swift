import Foundation

/// Huvudkategorier i comments.json.
enum CommentCategory: String, CaseIterable, Codable {
    case correct
    case wrong
    case combo
    case personalBest
    case streakKept
    case streakBroken
    case sessionStart
    case sessionEnd
    /// Rolig rad på delningsbilden (kategorin "Delning"). Platshållare: se ShareTextBuilder.
    case share
}

/// När Alve dyker upp. JSON-nyckel: "alve.<rawValue>".
enum AlveMoment: String, CaseIterable {
    case random
    case levelUp
    case streak
}

/// Läser kommentarer från comments.json.
///
/// - En huvudkategori, t.ex. "correct", slumpas tillsammans med Lisas repliker för samma
///   kategori ("lisa.correct"). Lisa-texterna kan alltså redigeras separat.
/// - Alves repliker ligger under "alve.random", "alve.levelUp" och "alve.streak".
/// - "{x}" ersätts med combomultiplikatorn, "{tabell}" med en tabell ur aktuell fråga.
struct CommentProvider {
    private let raw: [String: [String]]

    static func lisaKey(_ category: CommentCategory) -> String { "lisa.\(category.rawValue)" }
    static func alveKey(_ moment: AlveMoment) -> String { "alve.\(moment.rawValue)" }

    init(bundle: Bundle = .main) {
        let raw = ResourceLoader.decode([String: [String]].self, from: "comments", bundle: bundle) ?? [:]
        self.init(raw: raw)
    }

    init(raw: [String: [String]]) {
        self.raw = raw.mapValues { $0.filter { !$0.isEmpty } }
    }

    /// Antal texter i huvudkategorin (utan Lisa).
    func count(_ category: CommentCategory) -> Int { raw[category.rawValue]?.count ?? 0 }
    func lisaCount(_ category: CommentCategory) -> Int { raw[Self.lisaKey(category)]?.count ?? 0 }
    func alveCount(_ moment: AlveMoment) -> Int { raw[Self.alveKey(moment)]?.count ?? 0 }

    func random(_ category: CommentCategory, multiplier: Int? = nil) -> String {
        let pool = (raw[category.rawValue] ?? []) + (raw[Self.lisaKey(category)] ?? [])
        let text = pool.randomElement() ?? Self.fallback[category] ?? ""
        return text.replacingOccurrences(of: "{x}", with: "\(multiplier ?? 1)")
    }

    func alve(_ moment: AlveMoment, table: Int? = nil) -> String {
        let text = raw[Self.alveKey(moment)]?.randomElement() ?? "Alve svävar förbi. Han säger inget."
        return text.replacingOccurrences(of: "{tabell}", with: "\(table ?? 7)")
    }

    private static let fallback: [CommentCategory: String] = [
        .correct: "Rätt.",
        .wrong: "Fel.",
        .combo: "Combo x{x}.",
        .personalBest: "Nytt personbästa.",
        .streakKept: "Streaken lever.",
        .streakBroken: "Ny start.",
        .sessionStart: "Kör.",
        .sessionEnd: "Bra jobbat.",
        .share: "Slå mig i Gångertabellen!",
    ]
}

enum ResourceLoader {
    static func decode<T: Decodable>(_ type: T.Type, from name: String, bundle: Bundle = .main) -> T? {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            print("Hittade inte \(name).json i appens resurser.")
            return nil
        }
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch {
            print("Kunde inte läsa \(name).json: \(error)")
            return nil
        }
    }
}
