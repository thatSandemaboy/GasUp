import Combine

/// Holds the library and decides which maxim is on the card.
final class MaximStore: ObservableObject {
    static let placeholder = Maxim("No maxims available yet.")

    @Published private(set) var current: Maxim

    private var maxims: [Maxim]
    private var bag: ShuffleBag
    private var generator = SystemRandomNumberGenerator()

    var count: Int {
        maxims.count
    }

    init(maxims: [Maxim]) {
        self.maxims = maxims
        self.bag = ShuffleBag(count: maxims.count)
        self.current = Self.placeholder
        showNext()
    }

    /// Swaps in a new library. The maxim on screen stays if the new library still has it.
    func replaceMaxims(_ newMaxims: [Maxim]) {
        guard newMaxims != maxims else { return }

        maxims = newMaxims

        if let index = maxims.firstIndex(of: current) {
            bag.reset(count: maxims.count, last: index)
        } else {
            bag.reset(count: maxims.count)
            showNext()
        }
    }

    /// Moves to another maxim. Every maxim is shown once before any comes back.
    func showNext() {
        guard let index = bag.next(using: &generator) else {
            current = Self.placeholder
            return
        }

        current = maxims[index]
    }

    static func seeded() -> MaximStore {
        MaximStore(maxims: DefaultMaxims.all)
    }
}
