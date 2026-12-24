import AppKit

/// Loads maxims from the user's text file, falling back to the built-in set.
@MainActor
final class MaximLibrary {
    enum Source {
        case builtIn
        case userFile
    }

    let fileURL: URL
    private(set) var source = Source.builtIn

    private var hasLoaded = false
    private var lastModified: Date?

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        fileURL = support
            .appendingPathComponent("GasUp", isDirectory: true)
            .appendingPathComponent("maxims.txt")
    }

    /// Returns the library when it differs from the last load, and nil when nothing changed.
    func loadIfChanged() -> [Maxim]? {
        let modified = modificationDate()

        if hasLoaded, modified == lastModified {
            return nil
        }

        hasLoaded = true
        lastModified = modified

        if modified != nil, let contents = try? String(contentsOf: fileURL, encoding: .utf8) {
            let maxims = MaximParser.parse(contents)
            if !maxims.isEmpty {
                source = .userFile
                return maxims
            }
        }

        source = .builtIn
        return DefaultMaxims.all
    }

    /// Opens the library file in the default text editor, creating it from the built-in set first if needed.
    func openForEditing() throws {
        let fileManager = FileManager.default

        if !fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try MaximParser.template(for: DefaultMaxims.all)
                .write(to: fileURL, atomically: true, encoding: .utf8)
        }

        NSWorkspace.shared.open(fileURL)
    }

    private func modificationDate() -> Date? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        return attributes?[.modificationDate] as? Date
    }
}
