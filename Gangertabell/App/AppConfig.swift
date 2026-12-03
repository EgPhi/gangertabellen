import Foundation

/// Inställningar som är lätta att ändra innan publicering.
enum AppConfig {
    /// Byt till ditt eget GitHub-repo innan du publicerar.
    static let repositoryURL = URL(string: "https://github.com/EgPhi/gangertabellen")!

    /// Dit QR-koden på delningsbilden leder: senaste release med .zip och .dmg.
    static var downloadURL: URL { repositoryURL.appendingPathComponent("releases/latest") }

    static let appName = "Gångertabellen"
}
