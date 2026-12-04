import Foundation

public struct WordChallenge: Sendable {
    public static let maximumWords = 15
    public private(set) var completed: [GlossaryTerm] = []
    public let targets: [GlossaryTerm]
    private let catalog: GlossaryCatalog
    private var baselineOccurrences = 0

    public var current: GlossaryTerm? { completed.count < targets.count ? targets[completed.count] : nil }
    public var isComplete: Bool { !targets.isEmpty && current == nil }

    /// Callers can shuffle the published catalog before starting; known terms are a start snapshot.
    public init(terms: [GlossaryTerm], knownTerms: Set<String>) {
        var seen: Set<String> = []
        targets = Array(terms.filter { $0.requiresContext != true && !knownTerms.contains($0.id) && seen.insert($0.id).inserted }.prefix(Self.maximumWords))
        catalog = GlossaryCatalog(terms: targets)
    }

    /// Advance once per update. Words already present before the next prompt are not credited.
    @discardableResult
    public mutating func recognize(in text: String) -> GlossaryTerm? {
        guard let target = current else { return nil }
        let counts = catalog.occurrenceCounts(in: text)
        guard counts[completed.count, default: 0] > baselineOccurrences else { return nil }
        completed.append(target)
        baselineOccurrences = counts[completed.count, default: 0]
        return target
    }

    public mutating func beginNewHypothesis() { baselineOccurrences = 0 }
}
