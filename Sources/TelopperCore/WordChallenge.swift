import Foundation

public struct WordChallenge: Sendable {
    public static let maximumWords = 15
    public private(set) var completed: [GlossaryTerm] = []
    public let targets: [GlossaryTerm]
    private var baselineOccurrences = 0

    public var current: GlossaryTerm? { completed.count < targets.count ? targets[completed.count] : nil }
    public var isComplete: Bool { !targets.isEmpty && current == nil }

    /// Callers can shuffle the published catalog before starting; known terms are a start snapshot.
    public init(terms: [GlossaryTerm], knownTerms: Set<String>) {
        var seen: Set<String> = []
        targets = Array(terms.filter { !knownTerms.contains($0.id) && seen.insert($0.id).inserted }.prefix(Self.maximumWords))
    }

    /// Advance once per update. Words already present before the next prompt are not credited.
    @discardableResult
    public mutating func recognize(in text: String) -> GlossaryTerm? {
        guard let target = current else { return nil }
        let catalog = GlossaryCatalog(terms: [target])
        guard catalog.occurrenceCount(of: target, in: text) > baselineOccurrences else { return nil }
        completed.append(target)
        if let next = current {
            baselineOccurrences = catalog.occurrenceCount(of: next, in: text)
        }
        return target
    }

    public mutating func beginNewHypothesis() { baselineOccurrences = 0 }
}
