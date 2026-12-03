import AppKit
import Photos
import SwiftUI
import UniformTypeIdentifiers

/// Renderar delningsbilder och utför de lokala delningsvägarna. Inget skickas någonstans
/// utan att användaren själv väljer det.
@MainActor
enum ShareRenderer {
    /// Renderar en vy i exakt pixelstorlek (skala 1).
    static func cgImage<V: View>(_ view: V, size: CGSize) -> CGImage? {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(size)
        return renderer.cgImage
    }

    static func card(stats: ShareStats, line: String, format: ShareFormat, theme: ThemeDefinition) -> CGImage? {
        let view = ShareCardView(
            stats: stats,
            funnyLine: line,
            format: format,
            palette: .from(theme),
            fontDesign: Theme(definition: theme).fontDesign,
            art: WordArtLibrary.art(id: theme.wordArt) ?? WordArtLibrary.art(id: "stadshuset"),
            qrImage: QRCode.image(for: AppConfig.downloadURL.absoluteString)
        )
        return cgImage(view, size: format.pixelSize)
    }

    static func pngData(_ image: CGImage) -> Data? {
        NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    }

    static func nsImage(_ image: CGImage) -> NSImage {
        NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
    }

    /// Skriver PNG till en temporär fil (behövs för delning, AirDrop och Bilder).
    static func writeTemporaryPNG(_ image: CGImage, name: String) throws -> URL {
        guard let data = pngData(image) else { throw ShareError.encoding }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("Gangertabellen-delning", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(name).appendingPathExtension("png")
        try data.write(to: url, options: .atomic)
        return url
    }

    static func fileName(for stats: ShareStats, format: ShareFormat) -> String {
        "Gangertabellen-\(stats.mode.rawValue)-\(stats.correct)ratt-\(format.rawValue)"
    }

    // MARK: - Delningsvägar

    static func copyImage(_ image: CGImage) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.writeObjects([nsImage(image)])
    }

    static func copyText(_ text: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
    }

    /// Visar en sparpanel. Returnerar true om filen sparades.
    static func saveAsFile(_ image: CGImage, suggestedName: String) -> Bool {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = suggestedName + ".png"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url, let data = pngData(image) else { return false }
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    /// AirDrop direkt, t.ex. till den egna mobilen.
    static func airDrop(_ fileURL: URL) -> Bool {
        guard let service = NSSharingService(named: .sendViaAirDrop), service.canPerform(withItems: [fileURL]) else {
            return false
        }
        service.perform(withItems: [fileURL])
        return true
    }

    /// Sparar i Bilder (synkas via iCloud till mobilen om det är påslaget). Kräver användarens godkännande.
    static func saveToPhotos(_ fileURL: URL) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw ShareError.photosDenied }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: fileURL)
        }
    }

    enum ShareError: LocalizedError {
        case encoding
        case photosDenied

        var errorDescription: String? {
            switch self {
            case .encoding: "Bilden kunde inte skapas."
            case .photosDenied: "Gångertabellen har inte tillgång till Bilder. Slå på det i Systeminställningar > Integritet och säkerhet > Bilder."
            }
        }
    }
}
