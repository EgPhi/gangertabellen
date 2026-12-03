import Foundation
import SwiftUI

/// Renderar exempelbilder till Docs/ med samma kod som appens delning.
/// Kör: `Gangertabell --render-docs Docs`
@MainActor
enum DocsRenderer {
    static func render(to directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let themes = ResourceLoader.decode([ThemeDefinition].self, from: "themes") ?? [.standard]
        func theme(_ id: String) -> ThemeDefinition { themes.first { $0.id == id } ?? .standard }

        let sprint = ShareStats(
            mode: .sprint, correct: 47, answered: 51, fastestMs: 820, bestCombo: 23,
            levelTitle: "Godkänd av Lisa", streak: 12, date: Date(),
            answers: Array(repeating: true, count: 47) + Array(repeating: false, count: 4),
            isPersonalBest: true
        )
        let daily = ShareStats(
            mode: .daily, correct: 18, answered: 20, fastestMs: 1140, bestCombo: 11,
            levelTitle: "Kammarkörist", streak: 5, date: Date(),
            answers: [true, true, true, false, true, true, true, true, true, true,
                      true, true, false, true, true, true, true, true, true, true]
        )

        write(ShareRenderer.card(stats: sprint, line: "Jag fick 47 rätt på 60 sekunder. Lisa kallar det acceptabelt.",
                                 format: .story, theme: theme("stadshuset")),
              to: directory.appendingPathComponent("dela-story-9x16.png"))
        write(ShareRenderer.card(stats: daily, line: "Alve svävade förbi mitt resultat. Han sa ingenting. Det säger allt.",
                                 format: .post, theme: theme("underytan")),
              to: directory.appendingPathComponent("dela-inlagg-4x5.png"))
        write(ShareRenderer.cgImage(ShareAppCardView(palette: .from(theme("giza")),
                                                     qrImage: QRCode.image(for: AppConfig.repositoryURL.absoluteString)),
                                    size: CGSize(width: 1080, height: 1080)),
              to: directory.appendingPathComponent("dela-appen.png"))
        try? ShareTextBuilder.dailyShareText(for: daily)
            .write(to: directory.appendingPathComponent("daglig-utmaning.txt"), atomically: true, encoding: .utf8)
    }

    private static func write(_ image: CGImage?, to url: URL) {
        guard let image, let data = ShareRenderer.pngData(image) else {
            print("Kunde inte rendera \(url.lastPathComponent)")
            return
        }
        try? data.write(to: url)
        print("Skrev \(url.path) (\(image.width)×\(image.height))")
    }
}
