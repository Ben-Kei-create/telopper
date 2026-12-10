import Foundation

public struct TelopScheduler: Sendable {
    public private(set) var events: [TelopEvent] = []
    public let displayDuration: TimeInterval
    public let maxEvents: Int
    private let catalog: GlossaryCatalog
    private var emittedTerms: Set<String> = []
    private let excludedTerms: Set<String>
    private var previouslyRecognized: Set<String> = []
    private var lastTimestamp: TimeInterval = 0
    private var hiddenTerms: Set<String> = []
    private var emittedCount = 0
    private var dismissedIDs: Set<UUID> = []

    public init(catalog: GlossaryCatalog = .init(), excludedTerms: Set<String> = [],
                displayDuration: TimeInterval = 8, maxEvents: Int = 60) {
        self.catalog = catalog
        self.excludedTerms = excludedTerms
        self.displayDuration = max(0.1, displayDuration.isFinite ? displayDuration : 8)
        self.maxEvents = max(0, maxEvents)
    }

    /// Pass the current recognizer hypothesis, rather than concatenating every partial result.
    /// Each canonical term is emitted at most once during this recording.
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
            guard !previouslyRecognized.contains(candidate.term) else { continue }
            guard let event = emit(candidate, at: elapsed) else { continue }
            added.append(event)
            slots -= 1
        }
        return added
    }

    /// A solved challenge already identifies its canonical word. Do not scan its name for other words.
    public mutating func processRecognizedTerm(id: String, at elapsed: TimeInterval) -> [TelopEvent] {
        guard elapsed.isFinite, elapsed >= lastTimestamp, elapsed >= 0,
              let term = catalog.terms.first(where: { $0.id == id }) else { return [] }
        lastTimestamp = elapsed
        defer { previouslyRecognized = [id] }
        guard !previouslyRecognized.contains(id), let event = emit(term, at: elapsed) else { return [] }
        return [event]
    }

    private mutating func emit(_ candidate: GlossaryTerm, at elapsed: TimeInterval) -> TelopEvent? {
        guard activeEvents(at: elapsed).count < 2, emittedCount < maxEvents,
              !hiddenTerms.contains(candidate.id), !emittedTerms.contains(candidate.id),
              !excludedTerms.contains(candidate.id) else { return nil }
        let event = TelopEvent(term: candidate.term, explanation: candidate.explanation, startTime: elapsed)
        events.append(event)
        emittedCount += 1
        emittedTerms.insert(candidate.id)
        return event
    }

    public func activeEvents(at elapsed: TimeInterval) -> [TelopEvent] {
        guard elapsed.isFinite, elapsed >= 0 else { return [] }
        return events.filter { !dismissedIDs.contains($0.id) && $0.startTime <= elapsed && elapsed - $0.startTime < displayDuration }
            .suffix(2).map { $0 }
    }

    /// A challenge keeps its latest explanation visible, preserving earlier cards in history.
    public mutating func clearDisplay() { dismissedIDs.formUnion(events.map(\.id)) }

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
