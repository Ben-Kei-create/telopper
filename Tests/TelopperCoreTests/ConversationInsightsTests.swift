import Foundation
import XCTest
@testable import TelopperCore

final class ConversationInsightsTests: XCTestCase {
    private let catalog = GlossaryCatalog(terms: [
        .init(term: "サウナ", explanation: "温浴。"),
        .init(term: "整う", explanation: "心地よい状態。", aliases: ["整った", "ととのった"]),
        .init(term: "沼", explanation: "夢中。", aliases: ["沼った", "沼る"]),
        .init(term: "AI", explanation: "人工知能。", aliases: ["ai", "ＡＩ"])
    ])

    private func session(id: UUID = UUID(), texts: [String], duration: Double = 30) -> RecordingSession {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        return RecordingSession(id: id, startedAt: start, endedAt: start.addingTimeInterval(duration),
            style: .variety, segments: texts.map { .init(text: $0, startTime: 0, endTime: 1) }, telops: [])
    }

    func testCountsRepeatedMentionsAndMergesAliasesInsteadOfCountingConversations() {
        let saved = session(texts: ["整う、整った、ととのった。サウナ。", "またサウナ。"])
        let ranking = WordFrequency.topTen(in: [saved], catalog: catalog)
        XCTAssertEqual(ranking.map(\.id), ["整う", "サウナ"])
        XCTAssertEqual(ranking.map(\.count), [3, 2])
    }

    func testOverlappingAliasesAndDuplicateSpellingsCountOnlyOnce() {
        let ranking = WordFrequency.topTen(in: [session(texts: ["沼った、沼る、沼。ＡＩ、ai。"])], catalog: catalog)
        XCTAssertEqual(ranking.first { $0.id == "沼" }?.count, 3)
        XCTAssertEqual(ranking.first { $0.id == "AI" }?.count, 2)
    }

    func testBoundariesAndHalfWidthFormsMatchTheTelopDictionary() {
        let ranking = WordFrequency.topTen(in: [session(texts: ["沼津、RAILWAY、my_ai_tool、ｻｳﾅ、AI"])], catalog: catalog)
        XCTAssertEqual(Set(ranking.map(\.id)), ["サウナ", "AI"])
        XCTAssertTrue(ranking.allSatisfy { $0.count == 1 })
    }

    func testSegmentsAreNotJoinedAndTelopsAreNotAddedToCaptionCounts() {
        var saved = session(texts: ["サウ", "ナ", "   "])
        saved.telops = [.init(term: "サウナ", explanation: "温浴。", startTime: 0)]
        XCTAssertTrue(WordFrequency.topTen(in: [saved], catalog: catalog).isEmpty)
    }

    func testDuplicateSnapshotsPreferTheLatestAndDeletingHistoryRemovesItsCounts() {
        let id = UUID()
        let old = session(id: id, texts: ["サウナ"], duration: 10)
        let current = session(id: id, texts: ["整った"], duration: 30)
        let other = session(texts: ["サウナ"])
        let ranking = WordFrequency.topTen(in: [old, current, other], catalog: catalog)
        XCTAssertEqual(ranking.first { $0.id == "整う" }?.count, 1)
        XCTAssertEqual(ranking.first { $0.id == "サウナ" }?.count, 1)
        XCTAssertEqual(WordFrequency.topTen(in: [other], catalog: catalog).map(\.id), ["サウナ"])
        XCTAssertTrue(WordFrequency.topTen(in: [], catalog: catalog).isEmpty)
    }

    func testTopTenHasStableTiesAndDoesNotDuplicateCatalogIDs() {
        let terms = (0..<12).map { GlossaryTerm(term: "語\($0)、", explanation: "説明。") }
        let saved = session(texts: [terms.map(\.term).joined()])
        let forward = WordFrequency.topTen(in: [saved], catalog: .init(terms: terms + [terms[0]]))
        let backward = WordFrequency.topTen(in: [saved], catalog: .init(terms: terms.reversed()))
        XCTAssertEqual(forward.count, 10)
        XCTAssertEqual(Set(forward.map(\.id)).count, 10)
        XCTAssertEqual(forward.map(\.id), backward.map(\.id))
        XCTAssertTrue(forward.allSatisfy { $0.count == 1 })
    }

    func testStampThresholdsDoNotPromoteEarlyAndClampToTheAvailableLevels() {
        let examples: [(Int, VocabularyStamp)] = [
            (-1, .starting), (0, .starting), (1, .firstWord), (2, .firstWord), (3, .sprout), (9, .sprout),
            (10, .collector), (24, .collector),
            (25, .explorer), (49, .explorer), (50, .storyteller), (74, .storyteller),
            (75, .author), (99, .author), (100, .ogai), (120, .ogai)
        ]
        for (percentage, expected) in examples {
            XCTAssertEqual(VocabularyStamp(completionPercentage: percentage), expected)
        }
        XCTAssertEqual(VocabularyStamp.starting.next, .firstWord)
        XCTAssertNil(VocabularyStamp.ogai.next)
    }

    func testStampFollowsCurrentEncyclopediaAfterDeletion() {
        let complete = session(texts: ["サウナで整った。沼った。AI。"])
        let before = WordEncyclopedia(sessions: [complete], catalog: catalog)
        let after = WordEncyclopedia(sessions: [], catalog: catalog)
        XCTAssertEqual(VocabularyStamp(completionPercentage: before.completionPercentage), .ogai)
        XCTAssertEqual(VocabularyStamp(completionPercentage: after.completionPercentage), .starting)
    }
}
