import Foundation
import XCTest
@testable import TelopperCore

final class WordEncyclopediaTests: XCTestCase {
    private let catalog = GlossaryCatalog(terms: [
        .init(term: "サウナ", explanation: "体を温める温浴。"),
        .init(term: "整う", explanation: "心地よい状態。", aliases: ["整った", "ととのった"]),
        .init(term: "タイパ", explanation: "時間に対する価値。")
    ])

    private func session(id: UUID = UUID(), start: TimeInterval = 1_700_000_000,
                         texts: [String], telopTerms: [String] = []) -> RecordingSession {
        RecordingSession(id: id, startedAt: Date(timeIntervalSince1970: start),
            endedAt: Date(timeIntervalSince1970: start + 30), style: .variety,
            segments: texts.enumerated().map { index, text in
                TranscriptSegment(text: text, startTime: Double(index), endTime: Double(index + 1))
            },
            telops: telopTerms.map { TelopEvent(term: $0, explanation: "解説", startTime: 0) })
    }

    func testIncludesUnusedWordsInCatalogOrderAndComputesCompletion() {
        let saved = session(texts: ["サウナで整った"])
        let encyclopedia = WordEncyclopedia(sessions: [saved], catalog: catalog)
        XCTAssertEqual(encyclopedia.entries.map(\.id), ["サウナ", "整う", "タイパ"])
        XCTAssertEqual(encyclopedia.entries.map(\.isUsed), [true, true, false])
        XCTAssertEqual(encyclopedia.totalCount, 3)
        XCTAssertEqual(encyclopedia.usedCount, 2)
        XCTAssertEqual(encyclopedia.completionFraction, 2.0 / 3.0, accuracy: 0.00001)
        XCTAssertEqual(encyclopedia.completionPercentage, 66)
        XCTAssertNil(encyclopedia.entries[2].firstUsedAt)
        XCTAssertNil(encyclopedia.entries[2].lastUsedAt)
    }

    func testAllFinalCaptionWordsCountWithoutAnyDisplayedCards() {
        let saved = session(texts: ["サウナで整った。タイパも良かった。"])
        let words = WordEncyclopedia.usedTerms(in: saved, catalog: catalog)
        XCTAssertEqual(words.map(\.term), ["サウナ", "整う", "タイパ"])
        let encyclopedia = WordEncyclopedia(sessions: [saved], catalog: catalog)
        XCTAssertEqual(encyclopedia.completionPercentage, 100)
    }

    func testRepeatedWordsAndAliasesCountOncePerConversation() {
        let saved = session(texts: ["整う、整った、ととのった", "また整った"])
        let encyclopedia = WordEncyclopedia(sessions: [saved], catalog: catalog)
        XCTAssertEqual(encyclopedia.usedCount, 1)
        XCTAssertEqual(encyclopedia.entries[1].useCount, 1)
        XCTAssertEqual(encyclopedia.entries[1].sessions.map(\.id), [saved.id])
    }

    func testLinkedConversationsAreNewestFirstWithFirstAndLastDates() {
        let oldest = session(start: 1_700_000_000, texts: ["サウナ"])
        let latest = session(start: 1_700_000_200, texts: ["サウナとタイパ"])
        let middle = session(start: 1_700_000_100, texts: ["サウナに行った"])
        let encyclopedia = WordEncyclopedia(sessions: [middle, oldest, latest], catalog: catalog)
        let sauna = encyclopedia.entries[0]
        XCTAssertEqual(sauna.sessions.map(\.id), [latest.id, middle.id, oldest.id])
        XCTAssertEqual(sauna.useCount, 3)
        XCTAssertEqual(sauna.firstUsedAt, oldest.startedAt)
        XCTAssertEqual(sauna.lastUsedAt, latest.startedAt)
        XCTAssertEqual(encyclopedia.usedCount, 2)
    }

    func testLegacyHistoryFallsBackOnlyWhenAllCaptionContentIsBlank() {
        let noSegments = session(texts: [], telopTerms: ["整った", "タイパ", "不明な言葉"])
        let blankSegments = session(texts: [" \n", "\t"], telopTerms: ["サウナ"])
        XCTAssertEqual(WordEncyclopedia.usedTerms(in: noSegments, catalog: catalog).map(\.id),
                       ["整う", "タイパ"])
        XCTAssertEqual(WordEncyclopedia.usedTerms(in: blankSegments, catalog: catalog).map(\.id),
                       ["サウナ"])
    }

    func testNonblankFinalTranscriptOverridesStaleOrSuppressedCardEvidence() {
        let saved = session(texts: ["天気の話をした"], telopTerms: ["サウナ", "整う"])
        XCTAssertTrue(WordEncyclopedia.usedTerms(in: saved, catalog: catalog).isEmpty)
        let corrected = session(texts: ["タイパが良い"], telopTerms: ["サウナ"])
        XCTAssertEqual(WordEncyclopedia.usedTerms(in: corrected, catalog: catalog).map(\.id), ["タイパ"])
    }

    func testDeletingConversationsRemovesUsageOnlyWhenLastContextIsGone() {
        let first = session(texts: ["サウナ"])
        let second = session(texts: ["サウナで整った"])
        XCTAssertEqual(WordEncyclopedia(sessions: [first, second], catalog: catalog).usedCount, 2)
        let afterDeletingSecond = WordEncyclopedia(sessions: [first], catalog: catalog)
        XCTAssertEqual(afterDeletingSecond.usedCount, 1)
        XCTAssertEqual(afterDeletingSecond.entries[0].useCount, 1)
        let empty = WordEncyclopedia(sessions: [], catalog: catalog)
        XCTAssertEqual(empty.usedCount, 0)
        XCTAssertEqual(empty.completionPercentage, 0)
        XCTAssertTrue(empty.entries.allSatisfy { !$0.isUsed && $0.sessions.isEmpty })
    }

    func testDuplicateSessionIDsDoNotInflateCountsAndNewestSnapshotWins() {
        let original = session(texts: ["サウナ"])
        var updated = session(id: original.id, texts: ["整った"])
        updated.endedAt = original.endedAt.addingTimeInterval(1)
        let encyclopedia = WordEncyclopedia(sessions: [original, original, updated], catalog: catalog)
        XCTAssertEqual(encyclopedia.usedCount, 1)
        XCTAssertFalse(encyclopedia.entries[0].isUsed)
        XCTAssertEqual(encyclopedia.entries[1].useCount, 1)
        XCTAssertEqual(encyclopedia.entries[1].sessions.map(\.id), [original.id])
    }

    func testUnknownWordsNeverUnlockAndWordsAreNotJoinedAcrossSegments() {
        let saved = session(texts: ["サウ", "ナ", "未知の言葉"], telopTerms: ["サウナ"])
        XCTAssertTrue(WordEncyclopedia.usedTerms(in: saved, catalog: catalog).isEmpty)
        let unknownEvent = session(texts: [], telopTerms: ["サウナについて話す", "知らない言葉"])
        XCTAssertTrue(WordEncyclopedia.usedTerms(in: unknownEvent, catalog: catalog).isEmpty)
    }

    func testFallbackUsesNormalizedExactCanonicalAndAliasNames() {
        let saved = session(texts: [], telopTerms: [" ｻｳﾅ ", "ととのった", "整う"])
        XCTAssertEqual(WordEncyclopedia.usedTerms(in: saved, catalog: catalog).map(\.id), ["サウナ", "整う"])
    }

    func testEmptyCatalogCompletionIsZeroAndDuplicateCatalogIDsAreCollapsed() {
        let empty = WordEncyclopedia(sessions: [session(texts: ["サウナ"])],
                                     catalog: GlossaryCatalog(terms: []))
        XCTAssertEqual(empty.totalCount, 0)
        XCTAssertEqual(empty.completionFraction, 0)
        XCTAssertEqual(empty.completionPercentage, 0)
        let duplicateCatalog = GlossaryCatalog(terms: catalog.terms + [catalog.terms[0]])
        let encyclopedia = WordEncyclopedia(sessions: [session(texts: ["サウナ"])], catalog: duplicateCatalog)
        XCTAssertEqual(encyclopedia.entries.map(\.id), catalog.terms.map(\.id))
        XCTAssertEqual(encyclopedia.totalCount, 3)
        XCTAssertEqual(encyclopedia.usedCount, 1)
    }

    func testWordEntryAlsoDeduplicatesAndOrdersDirectlyProvidedContexts() {
        let first = session(start: 1_700_000_000, texts: ["サウナ"])
        let second = session(start: 1_700_000_100, texts: ["サウナ"])
        let entry = WordEntry(term: catalog.terms[0], sessions: [first, second, first])
        XCTAssertEqual(entry.id, "サウナ")
        XCTAssertEqual(entry.sessions.map(\.id), [second.id, first.id])
        XCTAssertEqual(entry.useCount, 2)
    }

    func testPercentageUsesIntegerProgressWithoutPrematureCompletionOrFloatRounding() {
        let largeCatalog = GlossaryCatalog(terms: (0..<200).map {
            GlossaryTerm(term: "term\($0)", explanation: "用語の説明。")
        })
        let almostComplete = session(texts: [(0..<199).map { "term\($0)" }.joined(separator: " ")])
        XCTAssertEqual(WordEncyclopedia(sessions: [almostComplete], catalog: largeCatalog)
            .completionPercentage, 99)
        let smallCatalog = GlossaryCatalog(terms: Array(largeCatalog.terms.prefix(50)))
        let partial = session(texts: [(0..<29).map { "term\($0)" }.joined(separator: " ")])
        XCTAssertEqual(WordEncyclopedia(sessions: [partial], catalog: smallCatalog)
            .completionPercentage, 58)
    }
}
