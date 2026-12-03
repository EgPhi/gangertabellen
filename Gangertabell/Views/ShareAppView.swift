import SwiftUI

/// "Dela appen med en vän": länk och QR-kod till GitHub-sidan.
struct ShareAppView: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    private var link: String { AppConfig.repositoryURL.absoluteString }

    var body: some View {
        VStack(spacing: 18) {
            Text("Dela appen med en vän").font(.title2.weight(.bold))
            Text("Skanna koden med mobilen eller skicka länken. Där finns appen att ladda ner och källkoden att bygga själv.")
                .multilineTextAlignment(.center)
                .foregroundStyle(theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if let qr = QRCode.image(for: link) {
                Image(nsImage: qr)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 220, height: 220)
                    .padding(14)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .accessibilityLabel("QR-kod till \(link)")
            }

            Text(link)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)

            HStack(spacing: 12) {
                Button {
                    ShareRenderer.copyText(link)
                    copied = true
                } label: { Label(copied ? "Kopierad" : "Kopiera länk", systemImage: "link") }
                .controlSize(.large)

                SharingPickerButton(title: "Dela…", items: { [AppConfig.repositoryURL] })
                    .frame(width: 110, height: 30)
            }

            Button("Stäng") { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(28)
        .frame(width: 440)
    }
}
