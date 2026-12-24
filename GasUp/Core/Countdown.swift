import Foundation

/// The auto-dismiss clock for the card. It stops while the pointer is over the card
/// and picks up where it left off afterwards.
struct Countdown: Equatable, Sendable {
    /// After a hold, the card lingers at least this long so it does not vanish under the pointer.
    static let minimumLinger: TimeInterval = 2

    private(set) var total: TimeInterval
    private var remainingAtResume: TimeInterval
    private var resumedAt: Date?

    init(duration: TimeInterval, now: Date) {
        total = max(0, duration)
        remainingAtResume = total
        resumedAt = now
    }

    var isHeld: Bool {
        resumedAt == nil
    }

    func remaining(at now: Date) -> TimeInterval {
        guard let resumedAt else { return remainingAtResume }
        return max(0, remainingAtResume - now.timeIntervalSince(resumedAt))
    }

    /// Share of the time left, from 1 down to 0.
    func fraction(at now: Date) -> Double {
        guard total > 0 else { return 0 }
        return min(1, remaining(at: now) / total)
    }

    mutating func hold(at now: Date) {
        guard !isHeld else { return }
        remainingAtResume = remaining(at: now)
        resumedAt = nil
    }

    mutating func resume(at now: Date) {
        guard isHeld else { return }
        remainingAtResume = min(total, max(remainingAtResume, Self.minimumLinger))
        resumedAt = now
    }
}
