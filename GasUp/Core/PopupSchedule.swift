import Foundation

/// How often GasUp shows a maxim on its own.
enum PopupInterval: Int, CaseIterable, Sendable {
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60
    case twoHours = 120

    static let standard = PopupInterval.thirtyMinutes

    var seconds: TimeInterval {
        TimeInterval(rawValue * 60)
    }

    var title: String {
        switch self {
        case .fifteenMinutes: "Every 15 Minutes"
        case .thirtyMinutes: "Every 30 Minutes"
        case .oneHour: "Every Hour"
        case .twoHours: "Every 2 Hours"
        }
    }
}

/// The ways to quiet scheduled maxims for a while.
enum PauseOption: Sendable {
    case oneHour
    case untilTomorrow

    /// "Tomorrow" starts at 5 AM, so pausing late at night still covers the rest of the night.
    static let morningHour = 5

    func resumeDate(from now: Date, calendar: Calendar = .current) -> Date {
        switch self {
        case .oneHour:
            return now.addingTimeInterval(60 * 60)
        case .untilTomorrow:
            let morning = DateComponents(hour: Self.morningHour, minute: 0, second: 0)
            return calendar.nextDate(after: now, matching: morning, matchingPolicy: .nextTime)
                ?? now.addingTimeInterval(24 * 60 * 60)
        }
    }
}

enum PauseState {
    static func isPaused(until resumeDate: Date?, now: Date) -> Bool {
        guard let resumeDate else { return false }
        return resumeDate > now
    }
}
