import Foundation

/// How long a maxim stays on screen before it dismisses itself.
enum ReadingTime {
    static let minimum: TimeInterval = 5
    static let maximum: TimeInterval = 14

    private static let settleTime: TimeInterval = 2.5
    private static let wordsPerSecond = 3.5

    static func seconds(for maxim: Maxim) -> TimeInterval {
        let words = maxim.text.split(whereSeparator: \.isWhitespace).count
        let estimate = settleTime + Double(words) / wordsPerSecond
        return min(maximum, max(minimum, estimate))
    }
}
