import CoreGraphics
import XCTest
@testable import GasUpCore

final class ReadingTimeTests: XCTestCase {
    func testShortMaximsGetTheMinimum() {
        XCTAssertEqual(ReadingTime.seconds(for: Maxim("Begin.")), ReadingTime.minimum)
    }

    func testLongerMaximsGetLonger() {
        let short = Maxim("You cannot outsource conviction.")
        let long = Maxim(Array(repeating: "word", count: 24).joined(separator: " "))
        XCTAssertGreaterThan(ReadingTime.seconds(for: long), ReadingTime.seconds(for: short))
    }

    func testVeryLongMaximsAreCapped() {
        let huge = Maxim(Array(repeating: "word", count: 500).joined(separator: " "))
        XCTAssertEqual(ReadingTime.seconds(for: huge), ReadingTime.maximum)
    }

    func testBuiltInMaximsStayInRange() {
        for maxim in DefaultMaxims.all {
            let seconds = ReadingTime.seconds(for: maxim)
            XCTAssertGreaterThanOrEqual(seconds, ReadingTime.minimum)
            XCTAssertLessThanOrEqual(seconds, ReadingTime.maximum)
        }
    }
}

final class CountdownTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    func testCountsDown() {
        let countdown = Countdown(duration: 8, now: start)
        XCTAssertEqual(countdown.remaining(at: start), 8)
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(3)), 5)
        XCTAssertEqual(countdown.fraction(at: start.addingTimeInterval(4)), 0.5)
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(60)), 0)
    }

    func testHoldingStopsTheClock() {
        var countdown = Countdown(duration: 8, now: start)
        countdown.hold(at: start.addingTimeInterval(2))

        XCTAssertTrue(countdown.isHeld)
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(500)), 6)
    }

    func testResumingContinuesFromWhereItStopped() {
        var countdown = Countdown(duration: 8, now: start)
        countdown.hold(at: start.addingTimeInterval(2))
        countdown.resume(at: start.addingTimeInterval(100))

        XCTAssertFalse(countdown.isHeld)
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(101)), 5)
    }

    func testResumingNearTheEndLeavesTimeToMoveAway() {
        var countdown = Countdown(duration: 8, now: start)
        countdown.hold(at: start.addingTimeInterval(7.5))
        countdown.resume(at: start.addingTimeInterval(30))

        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(30)), Countdown.minimumLinger)
    }

    func testRepeatedHoldAndResumeAreHarmless() {
        var countdown = Countdown(duration: 8, now: start)
        countdown.resume(at: start.addingTimeInterval(1))
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(2)), 6)

        countdown.hold(at: start.addingTimeInterval(2))
        countdown.hold(at: start.addingTimeInterval(5))
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(9)), 6)
    }
}

final class PopupScheduleTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        return calendar
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour, minute: minute))!
    }

    func testIntervalsConvertToSeconds() {
        XCTAssertEqual(PopupInterval.standard.seconds, 30 * 60)
        XCTAssertEqual(PopupInterval.twoHours.seconds, 2 * 60 * 60)
        XCTAssertNil(PopupInterval(rawValue: 0))
    }

    func testPauseForAnHour() {
        let now = date(10, 14)
        XCTAssertEqual(PauseOption.oneHour.resumeDate(from: now, calendar: calendar), date(10, 15))
    }

    func testPauseUntilTomorrowInTheAfternoonResumesNextMorning() {
        let resume = PauseOption.untilTomorrow.resumeDate(from: date(10, 14), calendar: calendar)
        XCTAssertEqual(resume, date(11, PauseOption.morningHour))
    }

    func testPauseUntilTomorrowAfterMidnightResumesThatMorning() {
        let resume = PauseOption.untilTomorrow.resumeDate(from: date(11, 1, 30), calendar: calendar)
        XCTAssertEqual(resume, date(11, PauseOption.morningHour))
    }

    func testPauseState() {
        let now = date(10, 14)
        XCTAssertFalse(PauseState.isPaused(until: nil, now: now))
        XCTAssertTrue(PauseState.isPaused(until: now.addingTimeInterval(60), now: now))
        XCTAssertFalse(PauseState.isPaused(until: now.addingTimeInterval(-60), now: now))
    }
}

final class NotchGeometryTests: XCTestCase {
    private let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)

    func testFindsTheNotch() {
        let notch = NotchGeometry.notchFrame(screenFrame: screen, topInset: 32, leftAreaWidth: 663, rightAreaWidth: 664)
        XCTAssertEqual(notch, CGRect(x: 663, y: 950, width: 185, height: 32))
    }

    func testPaddingWidensBothSides() {
        let notch = NotchGeometry.notchFrame(
            screenFrame: screen,
            topInset: 32,
            leftAreaWidth: 663,
            rightAreaWidth: 664,
            padding: 6
        )
        XCTAssertEqual(notch, CGRect(x: 657, y: 950, width: 197, height: 32))
    }

    func testRespectsScreenOrigin() {
        let offset = CGRect(x: -1512, y: 200, width: 1512, height: 982)
        let notch = NotchGeometry.notchFrame(screenFrame: offset, topInset: 32, leftAreaWidth: 663, rightAreaWidth: 664)
        XCTAssertEqual(notch, CGRect(x: -849, y: 1150, width: 185, height: 32))
    }

    func testScreensWithoutANotchGiveNothing() {
        XCTAssertNil(NotchGeometry.notchFrame(screenFrame: screen, topInset: 0, leftAreaWidth: nil, rightAreaWidth: nil))
        XCTAssertNil(NotchGeometry.notchFrame(screenFrame: screen, topInset: 32, leftAreaWidth: nil, rightAreaWidth: 664))
        XCTAssertNil(NotchGeometry.notchFrame(screenFrame: screen, topInset: 32, leftAreaWidth: 756, rightAreaWidth: 756))
    }
}
