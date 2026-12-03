import Foundation

enum GameMode: String, Codable, CaseIterable, Identifiable {
    case training
    case sprint
    case survival
    case daily

    var id: String { rawValue }

    var title: String {
        switch self {
        case .training: "Träning"
        case .sprint: "Sprint"
        case .survival: "Överlevnad"
        case .daily: "Daglig utmaning"
        }
    }

    var subtitle: String {
        switch self {
        case .training: "Ingen klocka. Som en lugn uppsjungning före repetitionen."
        case .sprint: "60 sekunder. Så många rätt du hinner innan sista ackordet."
        case .survival: "Tre liv. Tempot ökar för varje rätt, som ett accelerando."
        case .daily: "Samma 20 frågor för alla idag. Jämför i korridorerna på Kungsholmen."
        }
    }

    var systemImage: String {
        switch self {
        case .training: "dumbbell.fill"
        case .sprint: "bolt.fill"
        case .survival: "heart.fill"
        case .daily: "calendar"
        }
    }

    /// Tangent för Cmd+1–4.
    var shortcutKey: Character {
        switch self {
        case .training: "1"
        case .sprint: "2"
        case .survival: "3"
        case .daily: "4"
        }
    }

    /// Vad personbästat mäter i läget.
    var scoreLabel: String {
        switch self {
        case .training: "bästa combo"
        case .sprint, .survival, .daily: "rätt"
        }
    }
}
