import Foundation

/// Reads and writes the plain-text library format.
///
/// One maxim per line. Blank lines and lines starting with `#` are ignored,
/// a leading `- ` or `* ` bullet is dropped, and a line may end with
/// ` — Name` (or ` -- Name`) to credit an author.
enum MaximParser {
    private static let attributionSeparators = [" — ", " – ", " -- "]
    private static let maxAuthorLength = 48
    private static let maxAuthorWords = 6

    static func parse(_ contents: String) -> [Maxim] {
        var seen = Set<Maxim>()
        var maxims: [Maxim] = []

        for rawLine in contents.split(whereSeparator: \.isNewline) {
            guard let maxim = parseLine(String(rawLine)), !seen.contains(maxim) else {
                continue
            }

            seen.insert(maxim)
            maxims.append(maxim)
        }

        return maxims
    }

    static func parseLine(_ rawLine: String) -> Maxim? {
        var line = rawLine.trimmingCharacters(in: .whitespaces)

        guard !line.isEmpty, !line.hasPrefix("#") else {
            return nil
        }

        if line.hasPrefix("- ") || line.hasPrefix("* ") {
            line = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        }

        guard !line.isEmpty else {
            return nil
        }

        if let split = splitAttribution(line) {
            return Maxim(split.text, author: split.author)
        }

        return Maxim(line)
    }

    /// A header that explains the format, followed by the given maxims.
    static func template(for maxims: [Maxim]) -> String {
        var lines = [
            "# GasUp maxims",
            "#",
            "# One maxim per line. GasUp picks up your changes the next time it shows one.",
            "# End a line with \" — Name\" to credit who said it.",
            "# Lines that start with # are ignored. Delete this file to go back to the built-in set.",
            ""
        ]
        lines.append(contentsOf: maxims.map(\.attributed))
        return lines.joined(separator: "\n") + "\n"
    }

    private static func splitAttribution(_ line: String) -> (text: String, author: String)? {
        // Use whichever separator appears last, so dashes inside the maxim itself are left alone.
        let candidates = attributionSeparators.compactMap { line.range(of: $0, options: .backwards) }
        guard let separator = candidates.max(by: { $0.lowerBound < $1.lowerBound }) else {
            return nil
        }

        let text = line[..<separator.lowerBound].trimmingCharacters(in: .whitespaces)
        let author = line[separator.upperBound...].trimmingCharacters(in: .whitespaces)

        guard !text.isEmpty, looksLikeAuthor(author) else {
            return nil
        }

        return (text, author)
    }

    /// A dash is also ordinary punctuation, so only treat the tail as a credit when it reads like a name.
    private static func looksLikeAuthor(_ candidate: String) -> Bool {
        guard let first = candidate.first, first.isUppercase || first.isNumber else {
            return false
        }

        guard candidate.count <= maxAuthorLength, !candidate.hasSuffix("?"), !candidate.hasSuffix("!") else {
            return false
        }

        return candidate.split(whereSeparator: \.isWhitespace).count <= maxAuthorWords
    }
}
