import Foundation

/// A dictionary word and the saved conversations whose final captions contain it.
public struct WordEntry: Identifiable, Sendable {
    public let term: GlossaryTerm
    /// Each conversation appears once, newest first.
    public let sessions: [RecordingSession]

    public var id: String { term.id }
    public var isUsed: Bool { !sessions.isEmpty }
    public var useCount: Int { sessions.count }
    /// Dates refer to the beginning of the linked conversations.
    public var firstUsedAt: Date? { sessions.last?.startedAt }
    public var lastUsedAt: Date? { sessions.first?.startedAt }

    public init(term: GlossaryTerm, sessions: [RecordingSession]) {
        self.term = term
        self.sessions = Self.uniqueSessions(sessions)
    }

    fileprivate static func uniqueSessions(_ sessions: [RecordingSession]) -> [RecordingSession] {
        var snapshots: [UUID: RecordingSession] = [:]
        for session in sessions {
            if let previous = snapshots[session.id] {
                // Prefer the latest complete snapshot when callers provide duplicate IDs.
                guard session.endedAt > previous.endedAt ||
                    (session.endedAt == previous.endedAt && session.startedAt > previous.startedAt) else {
                    continue
                }
            }
            snapshots[session.id] = session
        }
        return snapshots.values.sorted {
            if $0.startedAt != $1.startedAt { return $0.startedAt > $1.startedAt }
            return $0.id.uuidString < $1.id.uuidString
        }
    }
}

/// Derived exclusively from saved text: deleting a conversation removes its evidence of usage.
/// Card limits and suppressed cards never change the final-caption word count.
public struct WordEncyclopedia: Sendable {
    /// Includes unused words in catalog order; duplicate catalog IDs use the first entry.
    public let entries: [WordEntry]

    public var totalCount: Int { entries.count }
    public var usedCount: Int { entries.filter(\.isUsed).count }
    public var completionFraction: Double {
        guard totalCount > 0 else { return 0 }
        return Double(usedCount) / Double(totalCount)
    }
    /// Truncate so an incomplete collection never rounds up to 100%.
    public var completionPercentage: Int {
        guard totalCount > 0 else { return 0 }
        return usedCount * 100 / totalCount
    }

    public init(sessions: [RecordingSession], catalog: GlossaryCatalog = .init()) {
        let terms = Self.uniqueTerms(catalog.terms)
        let uniqueCatalog = GlossaryCatalog(terms: terms)
        var conversationsByTerm: [String: [RecordingSession]] = [:]
        for session in WordEntry.uniqueSessions(sessions) {
            for term in Self.usedTerms(in: session, catalog: uniqueCatalog) {
                conversationsByTerm[term.id, default: []].append(session)
            }
        }
        self.entries = terms.map { term in
            WordEntry(term: term, sessions: conversationsByTerm[term.id] ?? [])
        }
    }

    /// Matches each final segment separately so adjacent segments cannot form a new word.
    /// Only legacy records with no nonblank caption content fall back to stored telop terms.
    public static func usedTerms(in session: RecordingSession,
                                 catalog: GlossaryCatalog = .init()) -> [GlossaryTerm] {
        let terms = uniqueTerms(catalog.terms)
        let captions = session.segments.map(\.text).filter {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        let usedIDs: Set<String>
        if captions.isEmpty {
            let eventTerms = Set(session.telops.map { normalized($0.term) })
            usedIDs = Set(terms.filter { term in
                ([term.term] + term.aliases).contains { eventTerms.contains(normalized($0)) }
            }.map(\.id))
        } else {
            let uniqueCatalog = GlossaryCatalog(terms: terms)
            usedIDs = Set(captions.flatMap { uniqueCatalog.candidates(in: $0).map(\.id) })
        }
        return terms.filter { usedIDs.contains($0.id) }
    }

    private static func uniqueTerms(_ terms: [GlossaryTerm]) -> [GlossaryTerm] {
        var seen: Set<String> = []
        return terms.filter { seen.insert($0.id).inserted }
    }

    private static func normalized(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .precomposedStringWithCompatibilityMapping.lowercased()
    }
}
