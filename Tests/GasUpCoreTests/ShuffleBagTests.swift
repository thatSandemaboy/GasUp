import XCTest
@testable import GasUpCore

/// A small repeatable generator, so shuffles are the same on every run.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

final class ShuffleBagTests: XCTestCase {
    func testEmptyBagDealsNothing() {
        var generator = SeededGenerator(seed: 1)
        var bag = ShuffleBag(count: 0)
        XCTAssertNil(bag.next(using: &generator))
    }

    func testSingleItemIsAlwaysDealt() {
        var generator = SeededGenerator(seed: 1)
        var bag = ShuffleBag(count: 1)
        XCTAssertEqual(bag.next(using: &generator), 0)
        XCTAssertEqual(bag.next(using: &generator), 0)
    }

    func testEveryItemAppearsOncePerRound() {
        for seed in UInt64(1)...50 {
            var generator = SeededGenerator(seed: seed)
            var bag = ShuffleBag(count: 7)

            for _ in 0..<4 {
                let round = (0..<7).compactMap { _ in bag.next(using: &generator) }
                XCTAssertEqual(round.sorted(), Array(0..<7), "seed \(seed)")
            }
        }
    }

    func testNeverDealsTheSameItemTwiceInARow() {
        for seed in UInt64(1)...200 {
            var generator = SeededGenerator(seed: seed)
            var bag = ShuffleBag(count: 2)
            var previous: Int?

            for _ in 0..<40 {
                let index = bag.next(using: &generator)
                XCTAssertNotEqual(index, previous, "seed \(seed)")
                previous = index
            }
        }
    }

    func testResetAvoidsTheItemOnScreen() {
        for seed in UInt64(1)...200 {
            var generator = SeededGenerator(seed: seed)
            var bag = ShuffleBag(count: 5)
            bag.reset(count: 3, last: 2)
            XCTAssertNotEqual(bag.next(using: &generator), 2, "seed \(seed)")
        }
    }
}
