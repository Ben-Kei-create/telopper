import Foundation

public struct WordFrequency: Identifiable, Sendable {
    public let term: GlossaryTerm
    public let count: Int
    public var id: String { term.id }

    /// Saved-caption mentions, including hidden cards. Deleting history removes its evidence.
    public static func topTen(in sessions: [RecordingSession], catalog: GlossaryCatalog = .init()) -> [Self] {
        let captions = WordEntry.uniqueSessions(sessions).flatMap { $0.segments.map(\.text) }
        var counts: [Int: Int] = [:]
        for caption in captions {
            for (index, count) in catalog.occurrenceCounts(in: caption) {
                counts[index, default: 0] += count
            }
        }
        return counts.map { index, count in
            Self(term: catalog.terms[index], count: count)
        }.sorted {
            if $0.count != $1.count { return $0.count > $1.count }
            return $0.id < $1.id
        }.prefix(10).map { $0 }
    }
}

/// A playful collection milestone, not an assessment of a person's language ability.
public enum VocabularyStamp: Int, CaseIterable, Sendable {
    case starting = 0, firstWord = 1, sprout = 3, collector = 10, explorer = 25, storyteller = 50, author = 75, ogai = 100

    public init(completionPercentage: Int) {
        self = Self.allCases.last { $0.rawValue <= completionPercentage } ?? .starting
    }

    /// The first discovered word earns the first stamp even below one percent of a large catalog.
    public init(usedCount: Int, totalCount: Int) {
        guard usedCount > 0, totalCount > 0 else { self = .starting; return }
        guard usedCount < totalCount else { self = .ogai; return }
        let percentage = Int(Double(usedCount) / Double(totalCount) * 100)
        self.init(completionPercentage: min(99, max(1, percentage)))
    }

    public var title: String {
        switch self {
        case .starting: return "最初の一語から"
        case .firstWord: return "ことばの芽"
        case .sprout: return "ことばの若葉"
        case .collector: return "ことばの収集家"
        case .explorer: return "ことばの探検家"
        case .storyteller: return "ことばの語り部"
        case .author: return "ことばの文豪"
        case .ogai: return "森鴎外レベル"
        }
    }

    public var next: Self? { Self.allCases.first { $0.rawValue > rawValue } }
}
