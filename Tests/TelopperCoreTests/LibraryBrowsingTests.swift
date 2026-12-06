import XCTest
@testable import TelopperCore

final class LibraryBrowsingTests: XCTestCase {
    func testEveryPublishedWordCanBeBrowsedByItsReading() {
        for term in GlossaryCatalog.defaultTerms {
            XCTAssertFalse(term.metadata?.reading.isEmpty ?? true, term.id)
            XCTAssertNotEqual(KanaSection.section(for: term), .other, term.id)
        }
    }

    func testKanaIncludesVoicedHalfWidthAndReadingFallback() {
        let cases: [(String, String, KanaSection)] = [
            ("学校", "がっこう", .ka), ("図鑑", "ずかん", .sa),
            ("珈琲", "コーヒー", .ka), ("ﾊﾟﾝ", "", .ha),
            ("旅行", "りょこう", .ra), ("わさび", "", .wa),
            ("AI", "", .alphanumeric), ("未知", "", .other)
        ]
        for (term, reading, expected) in cases {
            XCTAssertEqual(KanaSection.section(for: .init(term: term, explanation: "説明", metadata: .init(reading: reading))), expected, term)
        }
    }

    func testPagesCoverEveryWordOnceAndClampAfterDeletion() {
        var visited: [Int] = []
        for index in 0..<LibraryPage(totalCount: 5_000, index: 0).count {
            visited += LibraryPage(totalCount: 5_000, index: index).range
        }
        XCTAssertEqual(visited, Array(0..<5_000))
        XCTAssertEqual(LibraryPage(totalCount: 23, index: 100).range, 0..<23)
        XCTAssertEqual(LibraryPage(totalCount: 25, index: -1).range, 0..<24)
        XCTAssertEqual(LibraryPage(totalCount: 0, index: 4).range, 0..<0)
        XCTAssertEqual(LibraryPage(totalCount: -1, pageSize: 0, index: -1).count, 1)
    }

    func testUsageContextSortsSegmentsAndUsesReviewedAliasesAndBoundaries() {
        let term = GlossaryTerm(term: "整う", explanation: "説明", aliases: ["整った"])
        let before = TranscriptSegment(text: "今日どこに行った？", startTime: 0, endTime: 5)
        let hit = TranscriptSegment(text: "サウナで整ったよ。", startTime: 5, endTime: 12)
        let after = TranscriptSegment(text: "いいね、また行こう。", startTime: 12, endTime: 18)
        let session = RecordingSession(startedAt: .distantPast, endedAt: .distantPast,
                                       style: .variety, segments: [after, hit, before], telops: [])
        let context = WordUsageContext.occurrences(of: term, in: session)
        XCTAssertEqual(context.count, 1)
        XCTAssertEqual(context.first?.segment.id, hit.id)
        XCTAssertEqual(context.first?.segment.startTime, 5)
        XCTAssertEqual(context.first?.before, before.text)
        XCTAssertEqual(context.first?.after, after.text)
        let boundary = GlossaryTerm(term: "サウナ", explanation: "説明")
        var compound = session
        compound.segments = [.init(text: "サウナハット", startTime: 0, endTime: 5)]
        XCTAssertTrue(WordUsageContext.occurrences(of: boundary, in: compound).isEmpty)
        compound.segments = [hit]
        XCTAssertNil(WordUsageContext.occurrences(of: term, in: compound).first?.before)
        XCTAssertNil(WordUsageContext.occurrences(of: term, in: compound).first?.after)
    }
}
