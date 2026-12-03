import Foundation

/// Sparar all data som JSON i ~/Library/Application Support/Gangertabell/data.json.
final class PersistenceStore {
    let directory: URL
    var fileURL: URL { directory.appendingPathComponent("data.json") }

    init(directory: URL? = nil) {
        if let directory {
            self.directory = directory
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            self.directory = base.appendingPathComponent("Gangertabell", isDirectory: true)
        }
    }

    private var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }

    private var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    func load() -> AppData {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else { return AppData() }
        do {
            return try decoder.decode(AppData.self, from: Data(contentsOf: fileURL))
        } catch {
            // Spara undan en trasig fil i stället för att skriva över den.
            let stamp = Int(Date().timeIntervalSince1970)
            let backup = directory.appendingPathComponent("data-trasig-\(stamp).json")
            try? fm.moveItem(at: fileURL, to: backup)
            print("Kunde inte läsa sparad data (\(error)). Flyttad till \(backup.lastPathComponent).")
            return AppData()
        }
    }

    func save(_ data: AppData) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try encoder.encode(data).write(to: fileURL, options: .atomic)
        } catch {
            print("Kunde inte spara: \(error)")
        }
    }
}
