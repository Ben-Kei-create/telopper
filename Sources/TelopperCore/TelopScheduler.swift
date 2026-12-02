import Foundation

public struct TelopScheduler: Sendable {
    public private(set) var events: [TelopEvent] = []
    public let displayDuration: TimeInterval
    public let cooldown: TimeInterval
    public let maxEvents: Int
    private let catalog: GlossaryCatalog
    private var lastEmitted: [String: TimeInterval] = [:]
    private var previouslyRecognized: Set<String> = []
    private var lastTimestamp: TimeInterval = 0
    private var hiddenTerms: Set<String> = []
    private var emittedCount = 0

    public init(catalog: GlossaryCatalog = .init(), cooldown: TimeInterval = 45,
                displayDuration: TimeInterval = 8, maxEvents: Int = 60) {
        self.catalog = catalog
        self.cooldown = max(0, cooldown.isFinite ? cooldown : 45)
        self.displayDuration = max(0.1, displayDuration.isFinite ? displayDuration : 8)
        self.maxEvents = max(0, maxEvents)
    }

    /// Pass the current recognizer hypothesis, rather than concatenating every partial result.
    /// Terms remaining in a partial hypothesis do not reappear when their cooldown expires.
    public mutating func process(text: String, at elapsed: TimeInterval) -> [TelopEvent] {
        guard elapsed.isFinite, elapsed >= lastTimestamp, elapsed >= 0 else { return [] }
        lastTimestamp = elapsed
        let candidates = catalog.candidates(in: text)
        let present = Set(candidates.map(\.term))
        defer { previouslyRecognized = present }
        var slots = max(0, 2 - activeEvents(at: elapsed).count)
        var added: [TelopEvent] = []
        for candidate in candidates {
            guard slots > 0, emittedCount < maxEvents else { break }
            guard !hiddenTerms.contains(candidate.term) else { continue }
            guard !previouslyRecognized.contains(candidate.term) else { continue }
            if let previous = lastEmitted[candidate.term], elapsed - previous < cooldown { continue }
            let event = TelopEvent(term: candidate.term, explanation: candidate.explanation,
                                   startTime: elapsed)
            events.append(event)
            emittedCount += 1
            added.append(event)
            lastEmitted[candidate.term] = elapsed
            slots -= 1
        }
        return added
    }

    public func activeEvents(at elapsed: TimeInterval) -> [TelopEvent] {
        guard elapsed.isFinite, elapsed >= 0 else { return [] }
        return events.filter { $0.startTime <= elapsed && elapsed - $0.startTime < displayDuration }
            .suffix(2).map { $0 }
    }

    /// Frees the display slot and omits this term from the session's telop history.
    /// Already emitted cards still count toward the session limit.
    public mutating func hideTerm(eventID: UUID) {
        guard let event = events.first(where: { $0.id == eventID }) else { return }
        hiddenTerms.insert(event.term)
        events.removeAll { $0.term == event.term }
    }

    /// A generated response may update an existing event; it cannot create a third visible card.
    public mutating func replaceExplanation(eventID: UUID, text: String, origin: ExplanationOrigin) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...30).contains(trimmed.count), !trimmed.contains("\n"),
              let index = events.firstIndex(where: { $0.id == eventID }) else { return }
        events[index].explanation = trimmed
        events[index].origin = origin
    }
}
