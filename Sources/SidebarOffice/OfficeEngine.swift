import Foundation

enum OfficeMode: String, CaseIterable, Sendable {
    case docs = "Docs"
    case slides = "Slides"
    case sheets = "Sheets"
    case pdf = "PDF"

    var icon: String {
        switch self {
        case .docs: return "doc.text"
        case .slides: return "rectangle.on.rectangle"
        case .sheets: return "tablecells"
        case .pdf: return "doc.richtext"
        }
    }

    var newLabel: String {
        switch self {
        case .docs: return "New Document"
        case .slides: return "New Presentation"
        case .sheets: return "New Spreadsheet"
        case .pdf: return "New PDF Layout"
        }
    }

    var detail: String {
        switch self {
        case .docs: return "Write in Writer and save as DOCX."
        case .slides: return "Build slides in Impress and save as PPTX."
        case .sheets: return "Work with formulas in Calc and save as XLSX."
        case .pdf: return "Edit page layouts in Draw and export as PDF."
        }
    }

    var module: String {
        switch self {
        case .docs: return "--writer"
        case .slides: return "--impress"
        case .sheets: return "--calc"
        case .pdf: return "--draw"
        }
    }

    var extensions: [String] {
        switch self {
        case .docs: return ["docx", "odt", "doc", "rtf"]
        case .slides: return ["pptx", "odp", "ppt"]
        case .sheets: return ["xlsx", "ods", "xls", "csv"]
        case .pdf: return ["pdf", "odg"]
        }
    }

    var markdownFormat: String? {
        switch self {
        case .docs: return "docx"
        case .slides: return "pptx"
        case .sheets, .pdf: return nil
        }
    }
}

enum OfficeEngine {
    static func open(_ mode: OfficeMode, source: URL? = nil) throws {
        var arguments = [mode.module]
        if let source {
            if source.pathExtension.lowercased() == "pdf" {
                arguments.append("--infilter=draw_pdf_import")
            }
            arguments.append(source.path)
        }
        let process = Process()
        process.executableURL = try libreOffice()
        process.arguments = arguments
        try process.run()
    }

    static func importMarkdown(_ source: URL, destination: URL, format: String) throws {
        let pandoc = try executable("pandoc", preferredPaths: ["/opt/homebrew/bin/pandoc", "/usr/local/bin/pandoc"])
        try convert(destination: destination, suffix: format) { directory in
            let output = directory.appendingPathComponent("converted.\(format)")
            try run(pandoc, [
                "--from=gfm", "--resource-path", source.deletingLastPathComponent().path,
                "--output", output.path, source.path
            ])
            return output
        }
    }

    static func exportPDF(_ source: URL, destination: URL) throws {
        try convert(destination: destination, suffix: "pdf") { directory in
            let profile = directory.appendingPathComponent("profile").absoluteString
            try run(libreOffice(), [
                "-env:UserInstallation=\(profile)", "--headless",
                "--convert-to", "pdf", "--outdir", directory.path, source.path
            ])
            return directory.appendingPathComponent(source.deletingPathExtension().lastPathComponent + ".pdf")
        }
    }

    private static func convert(
        destination: URL, suffix: String, operation: (URL) throws -> URL
    ) throws {
        guard destination.pathExtension.lowercased() == suffix else {
            throw OfficeError("Choose a .\(suffix) filename.")
        }
        let files = FileManager.default
        let directory = try files.url(
            for: .itemReplacementDirectory, in: .userDomainMask,
            appropriateFor: destination, create: true
        )
        defer { try? files.removeItem(at: directory) }
        let output = try operation(directory)
        guard files.fileExists(atPath: output.path) else {
            throw OfficeError("The converter did not produce a .\(suffix) file.")
        }
        if files.fileExists(atPath: destination.path) {
            _ = try files.replaceItemAt(destination, withItemAt: output)
        } else {
            try files.moveItem(at: output, to: destination)
        }
    }

    private static func libreOffice() throws -> URL {
        try executable("soffice", preferredPaths: [
            "/Applications/LibreOffice.app/Contents/MacOS/soffice",
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Applications/LibreOffice.app/Contents/MacOS/soffice").path
        ], installName: "LibreOffice")
    }

    private static func executable(
        _ name: String, preferredPaths: [String], installName: String? = nil
    ) throws -> URL {
        let path = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let candidates = preferredPaths + path.split(separator: ":").map { "\($0)/\(name)" }
        guard let candidate = candidates.first(where: FileManager.default.isExecutableFile(atPath:)) else {
            throw OfficeError("Install \(installName ?? name) and try again.")
        }
        return URL(fileURLWithPath: candidate)
    }

    private static func run(_ executable: URL, _ arguments: [String]) throws {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = executable
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        if process.terminationStatus != 0 {
            let message = String(decoding: output, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            throw OfficeError(message.isEmpty ? "\(executable.lastPathComponent) could not convert the file." : message)
        }
    }
}

private struct OfficeError: LocalizedError {
    let message: String

    init(_ message: String) {
        self.message = message
    }

    var errorDescription: String? { message }
}
