import AppKit
import SidebarShell
import SwiftUI
import UniformTypeIdentifiers

@main
struct SidebarOffice: App {
    @NSApplicationDelegateAdaptor(ActivationDelegate.self) private var delegate

    var body: some Scene {
        SidebarShellScene(
            appID: "com.vedaants.sidebar-office",
            newTabMode: .picker,
            choices: OfficeMode.allCases.map { TabChoice($0.rawValue, icon: $0.icon) },
            initialPins: OfficeMode.allCases.map {
                DemoTab(title: $0.rawValue, icon: $0.icon, isPinned: true)
            }
        ) { tab in
            if let tab, let mode = OfficeMode(rawValue: tab.title) {
                OfficePane(mode: mode)
                    .id(tab.id)
            } else {
                ContentUnavailableView("Choose an office editor", systemImage: "sidebar.left")
            }
        }
    }
}

private final class ActivationDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        DispatchQueue.main.async { NSApp.activate() }
    }
}

private struct OfficePane: View {
    let mode: OfficeMode
    @State private var status: String?
    @State private var failure: String?
    @State private var busy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label(mode.rawValue, systemImage: mode.icon)
                .font(.largeTitle.bold())
            Text(mode.detail)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 12) {
                Button(mode.newLabel) { perform { try OfficeEngine.open(mode) } }
                    .buttonStyle(.borderedProminent)
                Button("Open File…", action: openFile)
                if let format = mode.markdownFormat {
                    Button("Import Markdown…") { importMarkdown(format) }
                }
                if mode == .pdf {
                    Button("Export Office File to PDF…", action: exportPDF)
                }
            }
            .disabled(busy)
            .controlSize(.large)

            if busy {
                ProgressView().controlSize(.small)
            }
            if let status {
                Text(status).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(36)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .alert("Office operation failed", isPresented: Binding(
            get: { failure != nil },
            set: { if !$0 { failure = nil } }
        )) {
            Button("OK", role: .cancel) { failure = nil }
        } message: {
            Text(failure ?? "")
        }
    }

    private func openFile() {
        guard let source = chooseFile(extensions: mode.extensions) else { return }
        perform { try OfficeEngine.open(mode, source: source) }
    }

    private func importMarkdown(_ format: String) {
        guard let source = chooseFile(extensions: ["md", "markdown", "mdown"]),
              let destination = chooseDestination(for: source, extension: format) else { return }
        perform {
            try OfficeEngine.importMarkdown(source, destination: destination, format: format)
            try OfficeEngine.open(mode, source: destination)
        }
    }

    private func exportPDF() {
        let extensions = OfficeMode.allCases.flatMap(\.extensions).filter { $0 != "pdf" }
        guard let source = chooseFile(extensions: extensions),
              let destination = chooseDestination(for: source, extension: "pdf") else { return }
        perform {
            try OfficeEngine.exportPDF(source, destination: destination)
            try OfficeEngine.open(.pdf, source: destination)
        }
    }

    private func perform(_ operation: @escaping @Sendable () throws -> Void) {
        busy = true
        status = nil
        Task { @MainActor in
            defer { busy = false }
            do {
                try await Task.detached { try operation() }.value
                status = "Opened in LibreOffice."
            } catch {
                failure = error.localizedDescription
            }
        }
    }

    private func chooseFile(extensions: [String]) -> URL? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = extensions.compactMap { UTType(filenameExtension: $0) }
        return panel.runModal() == .OK ? panel.url : nil
    }

    private func chooseDestination(for source: URL, extension suffix: String) -> URL? {
        let panel = NSSavePanel()
        panel.directoryURL = source.deletingLastPathComponent()
        panel.nameFieldStringValue = source.deletingPathExtension().lastPathComponent + "." + suffix
        panel.allowedContentTypes = [UTType(filenameExtension: suffix) ?? .data]
        return panel.runModal() == .OK ? panel.url : nil
    }
}
