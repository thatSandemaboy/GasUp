import XCTest
@testable import GasUpCore

final class MaximStoreTests: XCTestCase {
    private let library = (1...6).map { Maxim("Maxim \($0)") }

    func testEmptyLibraryShowsPlaceholder() {
        let store = MaximStore(maxims: [])
        XCTAssertEqual(store.current, MaximStore.placeholder)
        store.showNext()
        XCTAssertEqual(store.current, MaximStore.placeholder)
    }

    func testStartsOnAMaximFromTheLibrary() {
        let store = MaximStore(maxims: library)
        XCTAssertTrue(library.contains(store.current))
    }

    func testShowsEveryMaximBeforeRepeating() {
        let store = MaximStore(maxims: library)
        var seen = [store.current]

        for _ in 1..<library.count {
            store.showNext()
            seen.append(store.current)
        }

        XCTAssertEqual(Set(seen), Set(library))
    }

    func testNeverShowsTheSameMaximTwiceInARow() {
        let store = MaximStore(maxims: library)

        for _ in 0..<200 {
            let previous = store.current
            store.showNext()
            XCTAssertNotEqual(store.current, previous)
        }
    }

    func testReplacingKeepsCurrentMaximWhenStillPresent() {
        let store = MaximStore(maxims: library)
        let current = store.current

        store.replaceMaxims(library.reversed() + [Maxim("A new one")])

        XCTAssertEqual(store.current, current)
        XCTAssertEqual(store.count, library.count + 1)

        store.showNext()
        XCTAssertNotEqual(store.current, current)
    }

    func testReplacingMovesOnWhenCurrentMaximIsGone() {
        let store = MaximStore(maxims: library)
        let replacement = [Maxim("Only this"), Maxim("And this")]

        store.replaceMaxims(replacement)

        XCTAssertTrue(replacement.contains(store.current))
    }

    func testReplacingWithNothingShowsPlaceholder() {
        let store = MaximStore(maxims: library)
        store.replaceMaxims([])
        XCTAssertEqual(store.current, MaximStore.placeholder)
    }
}
