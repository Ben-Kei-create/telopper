import Foundation

public struct WordChallenge: Sendable {
    public static let maximumWords = 15
    public static let roundSize = 3
    public private(set) var completed: [GlossaryTerm] = []
    public private(set) var targets: [GlossaryTerm]
    public private(set) var isBetweenRounds = false
    public private(set) var passedCount = 0
    public let goalCount: Int
    private var reserves: [GlossaryTerm]
    private var catalog: GlossaryCatalog
    private var baselineOccurrences = 0

    public var current: GlossaryTerm? {
        !isBetweenRounds && completed.count < targets.count ? targets[completed.count] : nil
    }
    public var isComplete: Bool { goalCount > 0 && completed.count == goalCount }
    public var roundGoal: Int { min(goalCount, (completed.count / Self.roundSize + 1) * Self.roundSize) }

    public init(terms: [GlossaryTerm], knownTerms: Set<String>) {
        var seen: Set<String> = []
        let pool = terms.filter {
            $0.requiresContext != true && $0.excludedFromChallenge != true
                && !knownTerms.contains($0.id) && seen.insert($0.id).inserted
        }
        targets = Array(pool.prefix(Self.maximumWords))
        goalCount = targets.count
        reserves = Array(pool.dropFirst(Self.maximumWords))
        catalog = GlossaryCatalog(terms: targets)
    }

    /// Advance once per hypothesis update; earlier mentions cannot solve the next prompt.
    @discardableResult
    public mutating func recognize(in text: String) -> GlossaryTerm? {
        guard let target = current else { return nil }
        let counts = catalog.occurrenceCounts(in: text)
        guard counts[completed.count, default: 0] > baselineOccurrences else { return nil }
        completed.append(target)
        baselineOccurrences = counts[completed.count, default: 0]
        isBetweenRounds = completed.count < targets.count && !isComplete && completed.count.isMultiple(of: Self.roundSize)
        return target
    }

    /// Passing never awards a word. Each reserve is shown at most once in this session.
    @discardableResult
    public mutating func pass(in text: String) -> Bool {
        guard current != nil else { return false }
        passedCount += 1
        if reserves.isEmpty {
            targets.remove(at: completed.count)
        } else {
            targets[completed.count] = reserves.removeFirst()
        }
        catalog = GlossaryCatalog(terms: targets)
        baselineOccurrences = catalog.occurrenceCounts(in: text)[completed.count, default: 0]
        return true
    }

    public mutating func continueRound(in text: String) {
        guard isBetweenRounds else { return }
        isBetweenRounds = false
        baselineOccurrences = catalog.occurrenceCounts(in: text)[completed.count, default: 0]
    }

    public mutating func beginNewHypothesis() { baselineOccurrences = 0 }
}
