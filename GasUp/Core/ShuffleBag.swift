/// Deals indices in random order, going through all of them before any comes back,
/// and never deals the same index twice in a row.
struct ShuffleBag: Sendable {
    private(set) var count: Int
    private var remaining: [Int] = []
    private var last: Int?

    init(count: Int) {
        self.count = max(0, count)
    }

    /// Starts a fresh round for a library of a different size.
    /// `last` is the index now on screen, if any, so the next deal avoids it.
    mutating func reset(count: Int, last: Int? = nil) {
        self.count = max(0, count)
        self.remaining = []
        self.last = last
    }

    mutating func next<Generator: RandomNumberGenerator>(using generator: inout Generator) -> Int? {
        guard count > 0 else { return nil }

        guard count > 1 else {
            last = 0
            return 0
        }

        if remaining.isEmpty {
            remaining = Array(0..<count).shuffled(using: &generator)

            // The next deal comes off the end. Keep it from repeating the previous one.
            if remaining.last == last {
                remaining.swapAt(0, remaining.count - 1)
            }
        }

        let index = remaining.removeLast()
        last = index
        return index
    }
}
