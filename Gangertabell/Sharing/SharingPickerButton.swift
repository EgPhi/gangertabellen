import AppKit
import SwiftUI

/// Knapp som öppnar macOS delningsmeny (NSSharingServicePicker): AirDrop, Meddelanden, Mail,
/// WhatsApp om den är installerad, med mera.
struct SharingPickerButton: NSViewRepresentable {
    let title: String
    var systemImage = "square.and.arrow.up"
    /// Hämtas först vid klick, så att innehållet alltid är aktuellt.
    let items: () -> [Any]
    /// Anropas när användaren har valt en tjänst.
    var onShare: (NSSharingService) -> Void = { _ in }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(title: title, target: context.coordinator, action: #selector(Coordinator.click(_:)))
        button.image = NSImage(systemSymbolName: systemImage, accessibilityDescription: nil)
        button.imagePosition = .imageLeading
        button.bezelStyle = .rounded
        button.controlSize = .large
        return button
    }

    func updateNSView(_ button: NSButton, context: Context) {
        context.coordinator.parent = self
        button.title = title
    }

    final class Coordinator: NSObject, NSSharingServicePickerDelegate {
        var parent: SharingPickerButton

        init(parent: SharingPickerButton) { self.parent = parent }

        @objc func click(_ sender: NSButton) {
            let picker = NSSharingServicePicker(items: parent.items())
            picker.delegate = self
            picker.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
        }

        func sharingServicePicker(_ sharingServicePicker: NSSharingServicePicker, didChoose service: NSSharingService?) {
            guard let service else { return }
            parent.onShare(service)
        }
    }
}
