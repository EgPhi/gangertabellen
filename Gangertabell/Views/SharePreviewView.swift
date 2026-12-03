import SwiftUI

/// Förhandsvisning av delningsbilden med alla delningsvägar.
struct SharePreviewView: View {
    let stats: ShareStats
    @Environment(AppState.self) private var app
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var format: ShareFormat = .story
    @State private var line = ""
    @State private var image: CGImage?
    @State private var fileURL: URL?
    @State private var status: String?
    @State private var working = false

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            preview
            controls
        }
        .padding(24)
        .frame(minWidth: 820, minHeight: 640)
        .onAppear {
            line = ShareTextBuilder.funnyLine(for: stats, comments: app.comments)
            render()
        }
    }

    // MARK: - Delar

    private var preview: some View {
        ZStack {
            if let image {
                Image(nsImage: ShareRenderer.nsImage(image))
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(radius: 8)
            } else {
                ProgressView()
            }
        }
        .frame(width: 330, height: 590)
        .accessibilityLabel("Förhandsvisning av delningsbild")
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Dela resultat").font(.title2.weight(.bold))
            Text(line)
                .font(.callout.italic())
                .foregroundStyle(theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Button("Ny rolig rad") {
                    line = ShareTextBuilder.funnyLine(for: stats, comments: app.comments)
                    render()
                }
                .keyboardShortcut("r", modifiers: .command)
                Button("Byt format: \(format.toggled.title)") {
                    format = format.toggled
                    render()
                }
                .keyboardShortcut("f", modifiers: .command)
            }

            Divider()

            SharingPickerButton(title: "Dela…", items: { fileURL.map { [$0] } ?? [] }) { _ in
                shared("Delat.")
            }
            .frame(height: 30)
            .disabled(fileURL == nil)

            Button {
                if let fileURL, ShareRenderer.airDrop(fileURL) { shared("AirDrop öppnat. Välj din mobil.") }
                else { status = "AirDrop är inte tillgängligt på den här datorn." }
            } label: { Label("Skicka till mobilen (AirDrop)", systemImage: "iphone.and.arrow.forward") }

            Button {
                guard let fileURL else { return }
                working = true
                Task {
                    do {
                        try await ShareRenderer.saveToPhotos(fileURL)
                        shared("Sparad i Bilder. Med iCloud-bilder dyker den upp i mobilen.")
                    } catch {
                        status = error.localizedDescription
                    }
                    working = false
                }
            } label: { Label("Spara till Bilder", systemImage: "photo.on.rectangle") }
            .disabled(working)

            Button {
                guard let image else { return }
                ShareRenderer.copyImage(image)
                shared("Bilden är kopierad.")
            } label: { Label("Kopiera bild", systemImage: "doc.on.doc") }
            .keyboardShortcut("c", modifiers: [.command, .shift])

            Button {
                guard let image else { return }
                if ShareRenderer.saveAsFile(image, suggestedName: ShareRenderer.fileName(for: stats, format: format)) {
                    shared("Sparad som PNG.")
                }
            } label: { Label("Spara som fil…", systemImage: "square.and.arrow.down") }

            if stats.mode == .daily {
                Button {
                    ShareRenderer.copyText(ShareTextBuilder.dailyShareText(for: stats))
                    shared("Rutnätet är kopierat som text.")
                } label: { Label("Kopiera dagens rutnät", systemImage: "square.grid.3x3") }
                Text(ShareTextBuilder.grid(stats.answers))
                    .font(.system(size: 14))
                    .accessibilityLabel("\(stats.correct) av \(stats.answered) rätt")
            }

            if let status {
                Text(status)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(theme.accent)
            }

            Spacer(minLength: 0)

            Text("TikTok och Snapchat går inte att dela till direkt från Mac. Skicka bilden till mobilen med AirDrop eller Bilder och ladda upp den därifrån.")
                .font(.caption)
                .foregroundStyle(theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text("Inget lämnar datorn förrän du själv väljer var bilden ska.")
                .font(.caption)
                .foregroundStyle(theme.secondaryText)

            HStack {
                Spacer()
                Button("Stäng") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .frame(width: 420)
    }

    // MARK: - Logik

    private func render() {
        image = ShareRenderer.card(stats: stats, line: line, format: format, theme: app.currentTheme.definition)
        if let image {
            fileURL = try? ShareRenderer.writeTemporaryPNG(image, name: ShareRenderer.fileName(for: stats, format: format))
        }
    }

    private func shared(_ message: String) {
        status = message
        app.registerShare()
    }
}
