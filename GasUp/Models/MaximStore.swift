import Combine

final class MaximStore: ObservableObject {
    private var maxims: [String]
    @Published private(set) var currentIndex: Int

    var currentMaxim: String {
        guard !maxims.isEmpty else {
            return "No maxims available yet."
        }

        return maxims[currentIndex]
    }

    var hasContent: Bool {
        !maxims.isEmpty
    }

    init(maxims: [String], currentIndex: Int = 0) {
        self.maxims = maxims
        self.currentIndex = maxims.isEmpty ? 0 : min(max(currentIndex, 0), maxims.count - 1)
    }

    func replaceMaxims(_ newMaxims: [String]) {
        let cleaned = newMaxims
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        maxims = cleaned
        currentIndex = maxims.isEmpty ? 0 : min(currentIndex, maxims.count - 1)
    }

    func advance() {
        guard !maxims.isEmpty else { return }
        currentIndex = (currentIndex + 1) % maxims.count
    }

    func chooseRandom() {
        guard maxims.count > 1 else { return }

        var nextIndex = Int.random(in: 0..<maxims.count)
        while nextIndex == currentIndex {
            nextIndex = Int.random(in: 0..<maxims.count)
        }

        currentIndex = nextIndex
    }

    static func seeded() -> MaximStore {
        MaximStore(maxims: [
            "Read every day. Great builders compound judgment the same way investors compound capital.",
            "Find one thing worth obsessing over and stay with it long enough for the edge to show.",
            "The quality of your ambition sets the ceiling on the quality of your life.",
            "If you need outside belief to keep going, you do not believe deeply enough yet.",
            "Most people dabble. Outliers pick a direction and keep pushing long after it gets boring.",
            "A simple idea taken seriously beats a clever idea visited occasionally.",
            "Speed matters, but speed without direction is just expensive motion.",
            "You do not build anything durable by protecting yourself from embarrassment.",
            "Taste is developed through study; judgment is developed through repetition.",
            "The work gets easier when the mission matters more than your moods.",
            "Do the highest-leverage thing first, even when it is the hardest thing to start.",
            "Intensity is a competitive advantage when it is aimed at the right problem.",
            "The best founders learn to sell before they learn to scale.",
            "Complacency arrives disguised as success.",
            "History is an operating manual for anyone willing to pay attention.",
            "A clear point of view attracts the right people and repels the wrong ones.",
            "You cannot outsource conviction.",
            "Most breakthroughs look unreasonable to people who have not done the reading.",
            "If the standard is excellence, the details are never minor.",
            "Resourcefulness beats resources when you are early.",
            "Direct communication saves years of drift.",
            "Being underestimated is useful if you are prepared to use the time well.",
            "The people who win usually endure more boredom, more doubt, and more repetition than everyone else.",
            "Focus is saying no before the world has enough evidence to praise the yes.",
            "Build the company in a way that lets you keep building."
        ])
    }
}
