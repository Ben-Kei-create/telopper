import Foundation

/// A recording's result against the dictionary snapshot taken before recording began.
public struct RecordingResults: Sendable {
    public let telopCount: Int
    public let newWords: [GlossaryTerm]
    public let totalWords: Int
    public let beforeCount: Int
    public let afterCount: Int

    public init(session: RecordingSession, knownTerms: Set<String>, catalog: GlossaryCatalog = .init()) {
        let published = Set(catalog.canonicalTerms.map(\.id))
        let before = knownTerms.intersection(published)
        let used = WordEncyclopedia.usedTerms(in: session, catalog: catalog)
        telopCount = session.telops.count
        newWords = used.filter { !before.contains($0.id) }
        totalWords = published.count
        beforeCount = before.count
        afterCount = before.union(used.map(\.id)).count
    }

    public var beforeFraction: Double { totalWords == 0 ? 0 : Double(beforeCount) / Double(totalWords) }
    public var afterFraction: Double { totalWords == 0 ? 0 : Double(afterCount) / Double(totalWords) }
    public var beforePercentage: Int { totalWords == 0 ? 0 : beforeCount * 100 / totalWords }
    public var afterPercentage: Int { totalWords == 0 ? 0 : afterCount * 100 / totalWords }
    public var beforeStamp: VocabularyStamp { .init(usedCount: beforeCount, totalCount: totalWords) }
    public var afterStamp: VocabularyStamp { .init(usedCount: afterCount, totalCount: totalWords) }
    public var beforeLevel: Int { level(for: beforeStamp) }
    public var afterLevel: Int { level(for: afterStamp) }

    private func level(for stamp: VocabularyStamp) -> Int {
        (VocabularyStamp.allCases.firstIndex(of: stamp) ?? 0) + 1
    }
}
