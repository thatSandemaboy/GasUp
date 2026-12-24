import Foundation

/// One line of fuel: the text, and optionally who said it.
struct Maxim: Hashable, Sendable {
    let text: String
    let author: String?

    init(_ text: String, author: String? = nil) {
        self.text = text
        self.author = author
    }

    /// The form used when the maxim is copied or written to a library file.
    var attributed: String {
        guard let author else { return text }
        return "\(text) — \(author)"
    }
}
