import XCTest
@testable import TelopperCore

final class GlossaryTests: XCTestCase {
    func testIndexFindsSuffixMatchesInCatalogOrderAndRebuildsAfterInsertion() {
        var catalog = GlossaryCatalog(terms: [
            .init(term: "道草", explanation: ""),
            .init(term: "山道", explanation: ""),
            .init(term: "山道草", explanation: "")
        ])
        XCTAssertEqual(catalog.candidates(in: "山道草").map(\.term), ["道草", "山道", "山道草"])
        catalog.terms.removeLast()
        catalog.terms.append(.init(term: "草原", explanation: ""))
        XCTAssertEqual(catalog.candidates(in: "山道草原").map(\.term), ["道草", "山道", "草原"])
    }

    func testJapaneseAliasesCollapseToOneTerm() {
        let matches = GlossaryCatalog().candidates(in: "整った、ととのう、整う")
        XCTAssertEqual(matches.filter { $0.term == "整う" }.count, 1)
    }

    func testReviewedSlangUsesTheLocalDictionaryWithoutMatchingUnrelatedWords() {
        var scheduler = TelopScheduler()
        XCTAssertEqual(scheduler.process(text: "自分もどぱがきかも", at: 0).map(\.term), ["ドパガキ"])
        let catalog = GlossaryCatalog()
        XCTAssertEqual(catalog.candidates(in: "かわいすぎて滅！").map(\.term), ["すぎて滅"])
        XCTAssertEqual(catalog.candidates(in: "大きすぎて滅茶苦茶になった。ビジュアルを確認。").map(\.term), [])
        XCTAssertEqual(catalog.candidates(in: "風呂キャンセル界隈にいる。").map(\.term), ["風呂キャン"])
    }

    func testKatakanaBoundaryAvoidsDifferentWords() {
        let catalog = GlossaryCatalog()
        XCTAssertFalse(catalog.candidates(in: "ガチョウを見た").contains { $0.term == "ガチ" })
        XCTAssertTrue(catalog.candidates(in: "今日はガチでやる").contains { $0.term == "ガチ" })
        XCTAssertTrue(catalog.candidates(in: "ガチョウではなく、ガチでやる").contains { $0.term == "ガチ" })
        XCTAssertTrue(catalog.candidates(in: "サウナ・水風呂に入った").contains { $0.term == "サウナ" })
    }

    func testCompatibilityNormalizationSupportsHalfWidthRecognition() {
        XCTAssertTrue(GlossaryCatalog().candidates(in: "ｶﾞﾁでやる").contains { $0.term == "ガチ" })
    }

    func testShortKanjiSlangDoesNotAnnotatePlaceNames() {
        let catalog = GlossaryCatalog()
        XCTAssertFalse(catalog.candidates(in: "沼津へ行った").contains { $0.term == "沼" })
        XCTAssertTrue(catalog.candidates(in: "趣味の沼にはまる").contains { $0.term == "沼" })
        XCTAssertTrue(catalog.candidates(in: "沼った").contains { $0.term == "沼" })
    }

    func testLatinTermsRequireWordBoundariesAndIgnoreCase() {
        let catalog = GlossaryCatalog(terms: [.init(term: "AI", explanation: "人工知能。")])
        XCTAssertTrue(catalog.candidates(in: "ａｉを使う").contains { $0.term == "AI" })
        XCTAssertTrue(catalog.candidates(in: "An AI tool").contains { $0.term == "AI" })
        XCTAssertTrue(catalog.candidates(in: "RAILWAY").isEmpty)
        XCTAssertTrue(catalog.candidates(in: "my_ai_tool").isEmpty)
    }

    func testUnknownWordsNeverCreateExplanations() {
        XCTAssertTrue(GlossaryCatalog().candidates(in: "未知の固有名詞について話した").isEmpty)
        XCTAssertTrue(GlossaryCatalog().candidates(in: "").isEmpty)
    }

    func testEverydayVocabularyRecognizesNaturalSentencesAndAlternateSpellings() {
        let catalog = GlossaryCatalog()
        let caption = "待ち合せの前に寄り道して、ひと息つこう。夕飯は下ごしらえだけ済ませた。"
        XCTAssertEqual(Set(catalog.candidates(in: caption).map(\.term)),
                       ["待ち合わせ", "寄り道", "ひと息", "下ごしらえ"])
        let deadline = catalog.candidates(in: "締切りを確認した。").first { $0.id == "締め切り" }
        XCTAssertEqual(deadline.map { catalog.occurrenceCount(of: $0, in: "締切りと締め切りを確認した") }, 2)
        XCTAssertTrue(catalog.candidates(in: "機材の故障で拡張機能が止まった。").isEmpty)
    }

    func testDefaultDictionaryHasUniqueIdentifiersAndShortDescriptions() {
        let terms = GlossaryCatalog.defaultTerms
        XCTAssertEqual(Set(terms.map(\.id)).count, terms.count)
        for term in terms {
            XCTAssertFalse(term.term.isEmpty)
            XCTAssertTrue((15...30).contains(term.explanation.count), "Wrong length: \(term.term)")
        }
    }

    func testRuntimeKeepsFirstEntryAndDoesNotIndexASpellingUnderTwoTerms() {
        let initial = GlossaryTerm(term: "暖簾", explanation: "店先に垂らす布。", aliases: ["のれん"])
        let repeatEntry = GlossaryTerm(term: "暖簾", explanation: "店の信用。")
        let aliasEntry = GlossaryTerm(term: "のれん", explanation: "店の信用。")
        let newEntry = GlossaryTerm(term: "屋号", explanation: "店の呼び名。", aliases: ["のれん", "店名"])

        let terms = GlossaryCatalog.preferredSpellings(in: [initial, repeatEntry, aliasEntry, newEntry])
        XCTAssertEqual(terms.map(\.id), ["暖簾", "屋号"])
        XCTAssertEqual(terms.last?.aliases, ["店名"])
        let catalog = GlossaryCatalog(terms: terms)
        XCTAssertEqual(catalog.candidates(in: "のれんを掛ける"), [initial])
    }
}
