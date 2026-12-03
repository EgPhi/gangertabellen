import Foundation
import SwiftUI
import Testing
@testable import Gangertabell

/// Validerar de redigerbara JSON-filerna direkt från källmappen, så att ett stavfel fångas innan appen körs.
@Suite("Redigerbara JSON-filer")
struct ResourceFileTests {
    private func resource(_ name: String) throws -> Data {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Gangertabell/Resources/\(name).json")
        return try Data(contentsOf: url)
    }

    @Test("Minst 40 kommentarer per kategori, utan dubbletter")
    func comments() throws {
        let raw = try JSONDecoder().decode([String: [String]].self, from: resource("comments"))
        let provider = CommentProvider(raw: raw)
        for category in CommentCategory.allCases {
            #expect(provider.count(category) >= 40, "\(category.rawValue) har för få kommentarer")
        }
        for (key, list) in raw {
            #expect(Set(list).count == list.count, "Dubbletter i \(key)")
        }
        #expect(raw["combo"]?.allSatisfy { $0.contains("{x}") } == true)
        #expect(raw["lisa.combo"]?.allSatisfy { $0.contains("{x}") } == true)
        #expect(provider.random(.combo, multiplier: 3).contains("x3"))
    }

    @Test("Lisa och Alve har egna kategorier")
    func characters() throws {
        let raw = try JSONDecoder().decode([String: [String]].self, from: resource("comments"))
        let provider = CommentProvider(raw: raw)
        for category in CommentCategory.allCases {
            #expect(provider.lisaCount(category) >= 5, "lisa.\(category.rawValue) saknas eller är för kort")
        }
        for moment in AlveMoment.allCases {
            #expect(provider.alveCount(moment) >= 10, "alve.\(moment.rawValue) saknas eller är för kort")
        }
        let known = Set(CommentCategory.allCases.flatMap { [$0.rawValue, CommentProvider.lisaKey($0)] }
            + AlveMoment.allCases.map(CommentProvider.alveKey))
        #expect(Set(raw.keys).isSubset(of: known), "Okänd nyckel: \(Set(raw.keys).subtracting(known))")
        #expect(raw.values.joined().allSatisfy { !$0.contains("{tabell}") || raw["alve.random"]?.contains($0) == true })
        #expect(!provider.alve(.random, table: 14).contains("{tabell}"))
    }

    @Test("Ordgrafik finns för alla tillfällen och har rimlig bredd")
    func wordArt() {
        for occasion in [WordArtOccasion.start, .levelUp, .personalBest] {
            #expect(WordArtLibrary.all.contains { $0.occasions.contains(occasion) })
        }
        #expect(Set(WordArtLibrary.all.map(\.id)).count == WordArtLibrary.all.count)
        for art in WordArtLibrary.all {
            #expect(art.lines.count >= 4, "\(art.id) är för kort")
            #expect(art.width <= 56, "\(art.id) är för bred (\(art.width))")
        }
        let framed = WordArtLibrary.framed("Ny nivå").components(separatedBy: "\n")
        #expect(framed.count == 3 && Set(framed.map(\.count)).count == 1)
    }

    @Test("Minst 20 achievements med unika id och kända villkor")
    func achievements() throws {
        let defs = try JSONDecoder().decode([AchievementDefinition].self, from: resource("achievements"))
        #expect(defs.count >= 20)
        #expect(Set(defs.map(\.id)).count == defs.count)
        #expect(defs.allSatisfy { $0.condition.type != .unknown })
    }

    @Test("Teman: standard finns, unika id, giltiga färger")
    func themes() throws {
        let defs = try JSONDecoder().decode([ThemeDefinition].self, from: resource("themes"))
        #expect(defs.contains { $0.id == "standard" && $0.price == 0 })
        #expect(Set(defs.map(\.id)).count == defs.count)
        for d in defs {
            for hex in [d.background, d.surface, d.accent, d.text, d.secondaryText, d.correct, d.wrong].compactMap({ $0 }) {
                #expect(Color(hex: hex) != nil, "Ogiltig färg \(hex) i \(d.id)")
            }
            #expect([nil, "light", "dark"].contains(d.colorScheme))
        }
    }
}
