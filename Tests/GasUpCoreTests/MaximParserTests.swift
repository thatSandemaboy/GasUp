import XCTest
@testable import GasUpCore

final class MaximParserTests: XCTestCase {
    func testReadsOneMaximPerLine() {
        let maxims = MaximParser.parse("First.\nSecond.\r\nThird.")
        XCTAssertEqual(maxims, [Maxim("First."), Maxim("Second."), Maxim("Third.")])
    }

    func testSkipsBlankLinesAndComments() {
        let maxims = MaximParser.parse("# heading\n\n   \nKeep going.\n  # indented comment\n")
        XCTAssertEqual(maxims, [Maxim("Keep going.")])
    }

    func testDropsBulletsAndSurroundingSpace() {
        let maxims = MaximParser.parse("- One thing.\n*   Another thing.  \n")
        XCTAssertEqual(maxims, [Maxim("One thing."), Maxim("Another thing.")])
    }

    func testReadsAuthorAfterDash() {
        XCTAssertEqual(
            MaximParser.parseLine("Stay hungry. Stay foolish. — Steve Jobs"),
            Maxim("Stay hungry. Stay foolish.", author: "Steve Jobs")
        )
        XCTAssertEqual(
            MaximParser.parseLine("Simplicity is the ultimate sophistication. -- Leonardo da Vinci"),
            Maxim("Simplicity is the ultimate sophistication.", author: "Leonardo da Vinci")
        )
    }

    func testDashInsideSentenceIsNotAnAuthor() {
        let line = "Speed matters — but speed without direction is just expensive motion."
        XCTAssertEqual(MaximParser.parseLine(line), Maxim(line))
    }

    func testUsesLastDashWhenThereAreSeveral() {
        XCTAssertEqual(
            MaximParser.parseLine("Do the work — all of it — every day. — Marcus Aurelius"),
            Maxim("Do the work — all of it — every day.", author: "Marcus Aurelius")
        )
    }

    func testLongOrQuestioningTailIsNotAnAuthor() {
        let question = "You built it — Now what?"
        XCTAssertEqual(MaximParser.parseLine(question), Maxim(question))

        let longTail = "Begin — Then keep going well past the point where it stops being fun at all"
        XCTAssertEqual(MaximParser.parseLine(longTail), Maxim(longTail))
    }

    func testRemovesDuplicatesAndKeepsOrder() {
        let maxims = MaximParser.parse("B\nA\nB\nC\nA")
        XCTAssertEqual(maxims, [Maxim("B"), Maxim("A"), Maxim("C")])
    }

    func testEmptyFileGivesNothing() {
        XCTAssertTrue(MaximParser.parse("").isEmpty)
        XCTAssertTrue(MaximParser.parse("# only a comment\n\n").isEmpty)
    }

    func testTemplateRoundTrips() {
        let maxims = [Maxim("Plain."), Maxim("Credited.", author: "Someone Wise")]
        XCTAssertEqual(MaximParser.parse(MaximParser.template(for: maxims)), maxims)
    }

    func testBuiltInSetSurvivesTheTemplate() {
        XCTAssertFalse(DefaultMaxims.all.isEmpty)
        XCTAssertEqual(MaximParser.parse(MaximParser.template(for: DefaultMaxims.all)), DefaultMaxims.all)
    }
}
