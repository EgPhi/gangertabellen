import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// QR-koder genereras lokalt med Core Image. Ingen server inblandad.
enum QRCode {
    /// Svart på vitt, `modulePixels` pixlar per modul, utan utjämning.
    static func cgImage(for string: String, modulePixels: CGFloat = 12) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: modulePixels, y: modulePixels))
        return CIContext(options: [.useSoftwareRenderer: false]).createCGImage(scaled, from: scaled.extent)
    }

    static func image(for string: String, modulePixels: CGFloat = 12) -> NSImage? {
        guard let cg = cgImage(for: string, modulePixels: modulePixels) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
    }
}
