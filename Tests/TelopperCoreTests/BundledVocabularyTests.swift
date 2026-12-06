import XCTest
@testable import TelopperCore

final class BundledVocabularyTests: XCTestCase {
    func testPublishedPacksReachTheActualDictionaryAndEncyclopedia() {
        let words = GlossaryCatalog.bundledVocabulary
        let catalog = GlossaryCatalog()
        XCTAssertEqual(words.count, 131)
        XCTAssertEqual(catalog.terms.count, 500)
        XCTAssertEqual(WordEncyclopedia(sessions: []).totalCount, 500)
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
}
