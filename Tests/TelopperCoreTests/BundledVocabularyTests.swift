import XCTest
@testable import TelopperCore

final class BundledVocabularyTests: XCTestCase {
    func testPublishedPacksReachTheActualDictionaryAndEncyclopedia() {
        let words = GlossaryCatalog.bundledVocabulary
        let catalog = GlossaryCatalog()
        XCTAssertEqual(words.count, 332)
        XCTAssertEqual(catalog.terms.count, 701)
        XCTAssertEqual(WordEncyclopedia(sessions: []).totalCount, 701)
        for term in words {
            XCTAssertFalse(term.metadata?.reading.isEmpty ?? true, term.id)
            XCTAssertFalse(term.metadata?.sources.isEmpty ?? true, term.id)
            XCTAssertTrue((15...30).contains(term.explanation.count), term.id)
            let example = term.requiresContext == true ? term.contextPhrases!.first! : "「\(term.term)」の話をした。"
            XCTAssertTrue(catalog.candidates(in: example).contains { $0.id == term.id }, term.id)
        }
    }
    func testNewKanjiWordsDoNotMatchInsideUnrelatedCompounds() {
        let catalog = GlossaryCatalog()
        for (negative, id) in [("食器棚を買った", "食器"), ("流体重量を測定した", "体重")] {
            XCTAssertFalse(catalog.candidates(in: negative).contains { $0.id == id })
        }
        XCTAssertTrue(catalog.candidates(in: "電車に乗った。人気があるね。").contains { $0.id == "電車" })
        XCTAssertFalse(catalog.candidates(in: "スーパーヒーロー").contains { $0.id == "スーパー" })
        XCTAssertTrue(catalog.candidates(in: "スーパーに寄ろう").contains { $0.id == "スーパー" })
    }

    func testRareSpellingsAndSlangStayDistinctFromHomonymsAndLongerTerms() {
        let catalog = GlossaryCatalog()
        for (caption, expected, excluded) in [
            ("鯖の塩焼きを食べる。", "鯖", nil),
            ("この鯖は重い。さばを読む。", nil, "鯖"),
            ("海月を見た。", "海月", nil),
            ("くらげに似てる。", nil, "海月"),
            ("冷笑学校の動画を見た。", "冷笑学校", "冷笑"),
            ("ゲーム&ウオッチで遊んだ。", "ゲーム＆ウオッチ", nil),
            ("スーパーマリオブラザーズ３で遊ぶ。", nil, "スーパーマリオブラザーズ")
        ] as [(String, String?, String?)] {
            let matches = Set(catalog.candidates(in: caption).map(\.id))
            if let expected { XCTAssertTrue(matches.contains(expected), caption) }
            if let excluded { XCTAssertFalse(matches.contains(excluded), caption) }
        }
    }

    func testNewSettingAndEraCluesReachConversationSummary() throws {
        let catalog = GlossaryCatalog()
        let start = Date(timeIntervalSince1970: 0)
        let session = RecordingSession(
            startedAt: start, endedAt: start.addingTimeInterval(15), style: .variety,
            segments: [.init(text: "出席簿と通知表を見た。", startTime: 0, endTime: 15)],
            telops: []
        )
        let summary = try XCTUnwrap(ConversationSummary.make(for: session, catalog: catalog))
        XCTAssertTrue(summary.title.hasPrefix("学校での"), summary.title)

        let retro = try XCTUnwrap(catalog.terms.first { $0.id == "ゲーム＆ウオッチ" })
        XCTAssertEqual(retro.periodTag, .eighties)
        XCTAssertEqual(retro.metadata?.associatedYears, [1980])
        XCTAssertTrue(VocabularyTimeline.trendYears(in: retro).isEmpty)
        let slang = try XCTUnwrap(catalog.terms.first { $0.id == "冷笑" })
        XCTAssertEqual(VocabularyTimeline.trendYears(in: slang), [2026])
    }
}
