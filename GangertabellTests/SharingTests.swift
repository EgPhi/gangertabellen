import CoreGraphics
import Foundation
import Testing
@testable import Gangertabell

/// Läser JSON direkt ur källmappen (som ResourceFileTests), oberoende av testbuntens resurser.
private func sourceResource<T: Decodable>(_ type: T.Type, _ name: String) throws -> T {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Gangertabell/Resources/\(name).json")
    return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
}

@Suite("Delning: text och rutnät")
struct ShareTextTests {
    private let stockholm: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return c
    }()

    private func stats(_ mode: GameMode = .sprint, answers: [Bool] = [true, false, true],
                       fastestMs: Int? = 820) -> ShareStats {
        let date = stockholm.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 12))!
        return ShareStats(mode: mode, correct: answers.filter { $0 }.count, answered: answers.count,
                          fastestMs: fastestMs, bestCombo: 7, levelTitle: "Kammarkörist",
                          streak: 4, date: date, answers: answers)
    }

    @Test("Alla platshållare fylls i")
    func fillReplacesEverything() {
        let template = ShareTextBuilder.placeholders.joined(separator: " ")
        let text = ShareTextBuilder.fill(template, with: stats())
        #expect(!text.contains("{"))
        #expect(!text.contains("}"))
        #expect(text == "2 3 7 Sprint Kammarkörist 4 0,8 s")
    }

    @Test("Text utan platshållare lämnas orörd")
    func fillKeepsPlainText() {
        #expect(ShareTextBuilder.fill("Kören sjunger.", with: stats()) == "Kören sjunger.")
    }

    @Test("Sekunder skrivs med decimalkomma och streck när värde saknas")
    func formatSeconds() {
        #expect(ShareTextBuilder.formatSeconds(820) == "0,8 s")
        #expect(ShareTextBuilder.formatSeconds(1140) == "1,1 s")
        #expect(ShareTextBuilder.formatSeconds(12_000) == "12,0 s")
        #expect(ShareTextBuilder.formatSeconds(nil) == "–")
    }

    @Test("Rubrik per läge")
    func headlines() {
        #expect(ShareTextBuilder.headline(for: stats(.sprint)) == "2 rätt på 60 sekunder")
        #expect(ShareTextBuilder.headline(for: stats(.daily)) == "2 av 3 rätt")
        #expect(ShareTextBuilder.challengeLine(for: stats(.sprint)).contains("Slå mig i sprint"))
    }

    @Test("Rutnätet har fem rutor per rad och rätt färger")
    func gridRows() {
        let answers = (0..<20).map { $0 % 4 != 3 }
        let rows = ShareTextBuilder.grid(answers).split(separator: "\n").map(String.init)
        #expect(rows.count == 4)
        #expect(rows.allSatisfy { $0.count == 5 })
        #expect(rows[0] == "🟩🟩🟩🟥🟩")
        let all = rows.joined()
        #expect(all.filter { String($0) == ShareTextBuilder.correctMark }.count == 15)
        #expect(all.filter { String($0) == ShareTextBuilder.wrongMark }.count == 5)
    }

    @Test("Ojämn sista rad och tomt rutnät")
    func gridEdgeCases() {
        let rows = ShareTextBuilder.grid(Array(repeating: true, count: 7)).split(separator: "\n")
        #expect(rows.map(\.count) == [5, 2])
        #expect(ShareTextBuilder.grid([]) == "")
        #expect(ShareTextBuilder.grid([true], perRow: 0) == "")
    }

    @Test("Dagens delningstext innehåller datum, resultat, rutnät och länk")
    func dailyText() {
        let answers = (0..<20).map { $0 != 3 && $0 != 12 }
        let text = ShareTextBuilder.dailyShareText(for: stats(.daily, answers: answers), calendar: stockholm)
        let lines = text.split(separator: "\n").map(String.init)
        #expect(lines.count == 7)
        #expect(lines[0] == "Gångertabellen · Daglig utmaning 2026-12-03")
        #expect(lines[1] == "18/20 rätt · längsta combo 7")
        #expect(lines[2] == "🟩🟩🟩🟥🟩")
        #expect(lines[4] == "🟩🟩🟥🟩🟩")
        #expect(text.contains(AppConfig.downloadURL.absoluteString))
        // Rutnätet ska inte avslöja några frågor.
        #expect(!text.contains("×"))
    }

    @Test("Roliga raden hämtas ur kategorin share och fylls i")
    func funnyLine() {
        let provider = CommentProvider(raw: ["share": ["{rätt} rätt som {nivå}."]])
        #expect(ShareTextBuilder.funnyLine(for: stats(), comments: provider) == "2 rätt som Kammarkörist.")
    }

    @Test("Alla delningsrader i comments.json använder kända platshållare")
    func shareLinesUseKnownPlaceholders() throws {
        let raw = try sourceResource([String: [String]].self, "comments")
        let lines = (raw["share"] ?? []) + (raw["lisa.share"] ?? [])
        #expect(lines.count >= 40)
        for line in lines {
            let filled = ShareTextBuilder.fill(line, with: stats())
            #expect(!filled.contains("{"), "Okänd platshållare i: \(line)")
        }
    }
}

@Suite("Delning: bildformat och rendering")
struct ShareImageTests {
    @Test("Formatens pixelstorlek")
    func pixelSizes() {
        #expect(ShareFormat.story.pixelSize == CGSize(width: 1080, height: 1920))
        #expect(ShareFormat.post.pixelSize == CGSize(width: 1080, height: 1350))
        #expect(ShareFormat.story.toggled == .post)
        #expect(ShareFormat.post.toggled == .story)
    }

    @Test("Säker zon i 9:16 lämnar 15 % fritt upptill och nedtill")
    func storySafeZone() {
        let r = ShareFormat.story.safeRect
        #expect(r.minY == 288)
        #expect(r.maxY == CGFloat(1920 - 288))
        #expect(r.minX == 80 && r.maxX == 1000)
        for format in ShareFormat.allCases {
            let full = CGRect(origin: .zero, size: format.pixelSize)
            #expect(full.contains(format.safeRect))
        }
    }

    @Test("Renderad bild har exakt rätt storlek", arguments: ShareFormat.allCases)
    @MainActor
    func renderedSize(format: ShareFormat) throws {
        let stats = ShareStats(mode: .survival, correct: 12, answered: 13, fastestMs: nil, bestCombo: 9,
                               levelTitle: "Notläsare", streak: 0, date: Date(), answers: [])
        let image = try #require(ShareRenderer.card(stats: stats, line: "Test.", format: format, theme: .standard))
        #expect(image.width == Int(format.pixelSize.width))
        #expect(image.height == Int(format.pixelSize.height))
        let png = try #require(ShareRenderer.pngData(image))
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]))
    }

    @Test("Filnamn innehåller läge och format men inga snedstreck")
    @MainActor
    func fileName() {
        let stats = ShareStats(mode: .daily, correct: 1, answered: 1, fastestMs: 1, bestCombo: 1,
                               levelTitle: "", streak: 0, date: Date(), answers: [true])
        let name = ShareRenderer.fileName(for: stats, format: .story)
        #expect(name.contains("daily"))
        #expect(name.contains("story"))
        #expect(!name.contains("/"))
    }

    @Test("QR-koden går att skapa för repo-länken")
    func qrCode() throws {
        let image = try #require(QRCode.cgImage(for: AppConfig.downloadURL.absoluteString))
        #expect(image.width > 100)
        #expect(image.width == image.height)
    }

    @Test("Palett tar temats färger och faller tillbaka på ljus/mörk")
    func palette() throws {
        let themes = try sourceResource([ThemeDefinition].self, "themes")
        for theme in themes {
            let p = SharePalette.from(theme)
            #expect(p.background.hasPrefix("#"))
            if let bg = theme.background { #expect(p.background == bg) }
        }
    }
}

@Suite("Delning: prestation och data")
struct ShareAchievementTests {
    @Test("Ut på turné låses upp av första delningen")
    func tourAchievement() throws {
        let defs = try sourceResource([AchievementDefinition].self, "achievements")
        let tour = try #require(defs.first { $0.id == "ut-pa-turne" })
        var p = Profile()
        #expect(!AchievementEngine.isSatisfied(tour.condition, in: AchievementContext(profile: p)))
        p.sharedResults = 1
        #expect(AchievementEngine.isSatisfied(tour.condition, in: AchievementContext(profile: p)))
    }

    @Test("Gammal data utan sharedResults går att läsa")
    func decodesOldProfile() throws {
        let data = try JSONEncoder().encode(Profile())
        var dict = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        dict.removeValue(forKey: "sharedResults")
        let old = try JSONSerialization.data(withJSONObject: dict)
        let decoded = try JSONDecoder().decode(Profile.self, from: old)
        #expect(decoded.sharedResults == 0)
    }
}
