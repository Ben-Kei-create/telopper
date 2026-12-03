import Foundation
import XCTest
@testable import TelopperCore

final class RecordingResultsTests: XCTestCase {
    private let catalog = GlossaryCatalog(terms: [
        .init(term: "サウナ", explanation: "温浴。"),
        .init(term: "整う", explanation: "心地よい。", aliases: ["整った", "ととのった"]),
        .init(term: "発酵", explanation: "微生物の働き。"),
        .init(term: "推し", explanation: "応援する存在。")
    ])

    private func session(_ text: String, telops: [TelopEvent] = []) -> RecordingSession {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        return .init(startedAt: start, endedAt: start.addingTimeInterval(30), style: .variety,
                     segments: [.init(text: text, startTime: 0, endTime: 30)], telops: telops)
    }

    func testNewWordsUseBeforeRecordingSnapshotAndIgnoreRepeatedAliases() {
        let results = RecordingResults(session: session("サウナで整った。ととのった。発酵の話。"),
                                       knownTerms: ["サウナ", "削除済みの登録外の語"], catalog: catalog)
        XCTAssertEqual(results.beforeCount, 1)
        XCTAssertEqual(results.newWords.map(\.id), ["整う", "発酵"])
        XCTAssertEqual(results.afterCount, 3)
        XCTAssertEqual(results.beforeFraction, 0.25)
        XCTAssertEqual(results.afterFraction, 0.75)
        XCTAssertGreaterThan(results.afterLevel, results.beforeLevel)
    }

    func testTelopCountAndNewDictionaryWordsAreSeparate() {
        let card = TelopEvent(term: "サウナ", explanation: "温浴。", startTime: 1)
        let results = RecordingResults(session: session("サウナで整った。発酵の話。", telops: [card]),
                                       knownTerms: ["サウナ"], catalog: catalog)
        XCTAssertEqual(results.telopCount, 1)
        XCTAssertEqual(results.newWords.count, 2)
    }

    func testRepeatedKnownWordsDoNotInventExperienceOrLevelGains() {
        let results = RecordingResults(session: session("整う。整った。"), knownTerms: ["整う"], catalog: catalog)
        XCTAssertTrue(results.newWords.isEmpty)
        XCTAssertEqual(results.beforeCount, results.afterCount)
        XCTAssertEqual(results.beforeLevel, results.afterLevel)
        XCTAssertEqual(results.beforeFraction, results.afterFraction)
    }

    func testEmptyCatalogAndEmptyConversationRemainAtZero() {
        let results = RecordingResults(session: session(""), knownTerms: ["サウナ"], catalog: .init(terms: []))
        XCTAssertEqual(results.totalWords, 0)
        XCTAssertEqual(results.beforeFraction, 0)
        XCTAssertEqual(results.afterFraction, 0)
        XCTAssertEqual(results.afterLevel, 1)
    }

    func testFirstWordGetsAStampBelowOnePercentButIncompleteCatalogNeverGetsFullStamp() {
        XCTAssertEqual(VocabularyStamp(usedCount: 0, totalCount: 173), .starting)
        XCTAssertEqual(VocabularyStamp(usedCount: 1, totalCount: 173), .firstWord)
        XCTAssertEqual(VocabularyStamp(usedCount: 172, totalCount: 173), .author)
        XCTAssertEqual(VocabularyStamp(usedCount: 173, totalCount: 173), .ogai)
    }
}
