import Foundation

struct Level: Equatable {
    let number: Int
    let title: String
    let minXP: Int
}

enum LevelSystem {
    /// Lägg till nya nivåer i slutet. minXP måste vara stigande.
    static let levels: [Level] = [
        Level(number: 1, title: "Ostämd", minXP: 0),
        Level(number: 2, title: "Uppsjungen", minXP: 150),
        Level(number: 3, title: "Hittar tonen", minXP: 400),
        Level(number: 4, title: "Notläsare", minXP: 800),
        Level(number: 5, title: "Stämledare", minXP: 1_400),
        Level(number: 6, title: "Kammarkörist", minXP: 2_300),
        Level(number: 7, title: "Godkänd av Lisa", minXP: 3_500),
        Level(number: 8, title: "Solist i Stadshuset", minXP: 5_200),
        Level(number: 9, title: "Körmästare", minXP: 7_500),
        Level(number: 10, title: "Alves lärjunge", minXP: 10_500),
        Level(number: 11, title: "Klangarkitekt på Gizaplatån", minXP: 15_000),
        Level(number: 12, title: "Faraos överdirigent", minXP: 21_000),
    ]

    static func level(forXP xp: Int) -> Level {
        levels.last { $0.minXP <= xp } ?? levels[0]
    }

    static func nextLevel(after level: Level) -> Level? {
        levels.first { $0.number == level.number + 1 }
    }

    /// Andel (0…1) av vägen till nästa nivå. 1 på maxnivå.
    static func progress(forXP xp: Int) -> Double {
        let current = level(forXP: xp)
        guard let next = nextLevel(after: current) else { return 1 }
        let span = Double(next.minXP - current.minXP)
        return min(1, max(0, Double(xp - current.minXP) / span))
    }
}
