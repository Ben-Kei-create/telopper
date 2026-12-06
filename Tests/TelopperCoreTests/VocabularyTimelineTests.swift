import XCTest
@testable import TelopperCore

final class VocabularyTimelineTests: XCTestCase {
    func testPopularityRemainsHistoricalRatherThanRollingForwardEveryYear() throws {
        let catalog = GlossaryCatalog()
        let term = try XCTUnwrap(catalog.terms.first { $0.id == "3密" })
        XCTAssertEqual(VocabularyTimeline.trendYears(in: term), [2020])
        XCTAssertFalse(VocabularyTimeline.trendYears(in: term).contains(2027))
        let unknown = GlossaryTerm(term: "年未確認", explanation: "説明", metadata: .init(tags: [.trending], era: .reiwa))
        XCTAssertTrue(VocabularyTimeline.trendYears(in: unknown).isEmpty)
        XCTAssertNil(VocabularyTimeline.generationDistance(for: unknown, birthDecade: 1990, currentYear: 2026))
        let retro = try XCTUnwrap(catalog.terms.first { $0.id == "ファミコン" })
        XCTAssertTrue(VocabularyTimeline.trendYears(in: retro).isEmpty, "発売年を流行年として扱わない")
        XCTAssertEqual(retro.metadata?.associatedYears, [1983])
    }

    func testBirthDecadeRankingDoesNotHideWordsOutsideTheGeneration() {
        let old = GlossaryTerm(term: "昔の語", explanation: "説明", metadata: .init(associatedYears: [1983]))
        let recent = GlossaryTerm(term: "近年の語", explanation: "説明", metadata: .init(trendYears: [2025]))
        XCTAssertEqual(VocabularyTimeline.generationDistance(for: old, birthDecade: 1960, currentYear: 2026), 3)
        XCTAssertEqual(VocabularyTimeline.generationDistance(for: recent, birthDecade: 1960, currentYear: 2026), 45)
        XCTAssertEqual(VocabularyTimeline.generationDistance(for: recent, birthDecade: 2010, currentYear: 2026), 1)
        XCTAssertNil(VocabularyTimeline.generationDistance(for: old, birthDecade: 0, currentYear: 2026))
        XCTAssertNil(VocabularyTimeline.generationDistance(for: old, birthDecade: 1995, currentYear: 2026))
    }

    func testRandomPagesStayStableUntilExplicitReshuffle() {
        let ids = (0..<500).map { "ことば\($0)" }
        func order(_ seed: UInt64) -> [String] {
            ids.sorted { VocabularyTimeline.randomKey(for: $0, seed: seed) < VocabularyTimeline.randomKey(for: $1, seed: seed) }
        }
        XCTAssertEqual(order(7), order(7))
        XCTAssertNotEqual(order(7), order(22))
        XCTAssertEqual(Set(order(7)), Set(ids))
    }

    func testTimelineFieldsRoundTripAndLegacyMetadataDecodes() throws {
        let term = GlossaryTerm(term: "テスト", explanation: "説明", metadata: .init(trendYears: [2020, 2024], associatedYears: [2010]))
        let decoded = try JSONDecoder().decode(GlossaryTerm.self, from: JSONEncoder().encode(term))
        XCTAssertEqual(decoded, term)
        let old = Data(#"{"category":"everyday","tags":["trending"],"era":"reiwa","reading":"てすと","sources":[]}"#.utf8)
        let metadata = try JSONDecoder().decode(GlossaryMetadata.self, from: old)
        XCTAssertNil(metadata.trendYears)
        XCTAssertNil(metadata.associatedYears)
    }
}
