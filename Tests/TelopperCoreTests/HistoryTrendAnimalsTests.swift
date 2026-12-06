import Foundation
import XCTest
@testable import TelopperCore

final class HistoryTrendAnimalsTests: XCTestCase {
    let catalog = GlossaryCatalog()

    func testBatchIntegrityAndEditorialHolds() {
        let words = GlossaryCatalog.reviewedHistoryTrendAnimals
        XCTAssertEqual(words.count, 67)
        XCTAssertEqual(Set(catalog.terms.map(\.id)).count, 369)
        for word in words {
            XCTAssertTrue((15...30).contains(word.explanation.count), word.id)
            XCTAssertFalse(word.metadata?.sources.isEmpty ?? true, word.id)
            XCTAssertFalse(word.metadata?.reading.isEmpty ?? true, word.id)
            XCTAssertFalse(word.conversationTags?.isEmpty ?? true, word.id)
        }
        for held in ["青切符", "声の権利", "NISA貧乏"] {
            XCTAssertFalse(catalog.terms.contains { $0.id == held })
        }
        XCTAssertEqual(catalog.terms.filter { $0.id == "ソロキャンプ" }.count, 1)
    }

    func testReviewedContextsIdentifyMeaningsWithoutClassifyingBareWords() throws {
        for (word, positive, negative) in [
            ("地頭", "守護と地頭の違いを調べた", "地頭がいい人だね"),
            ("守護", "鎌倉幕府の守護について話す", "守護神と守護霊に守護される"),
            ("院政", "白河上皇の院政について学んだ", "病院政策について話す"),
            ("スクイーズ", "スクイーズを握って遊んだ", "ショートスクイーズが起きた"),
            ("托卵", "カッコウは托卵をする鳥だ", "人間関係を托卵と呼んでいた"),
            ("ナマケモノ", "動物園でナマケモノを見た", "あいつはナマケモノだ")
        ] {
            let term = try XCTUnwrap(catalog.terms.first { $0.id == word })
            XCTAssertTrue(catalog.candidates(in: positive).contains { $0.id == word }, positive)
            XCTAssertFalse(catalog.candidates(in: negative).contains { $0.id == word }, negative)
            XCTAssertEqual(catalog.occurrenceCount(of: term, in: positive + "。" + negative), 1)
            XCTAssertFalse(catalog.candidates(in: word).contains { $0.id == word }, word)
            XCTAssertEqual(try JSONDecoder().decode(GlossaryTerm.self, from: JSONEncoder().encode(term)), term)
        }
        let old = try JSONDecoder().decode(GlossaryTerm.self, from: Data(#"{"term":"昔の項目","explanation":"古い保存データ","aliases":[]}"#.utf8))
        XCTAssertNil(old.requiresContext)
        XCTAssertTrue(GlossaryCatalog(terms: [old]).candidates(in: old.term).contains(old))
    }

    func testChallengeUsesPronounceableUnambiguousTargets() {
        let words = GlossaryCatalog.reviewedHistoryTrendAnimals
        let challenge = WordChallenge(terms: words.filter { $0.requiresContext == true } + words,
                                      knownTerms: [])
        XCTAssertEqual(challenge.targets.count, 15)
        XCTAssertTrue(challenge.targets.allSatisfy { $0.requiresContext != true })
        var playable = challenge
        for target in challenge.targets {
            playable.continueRound(in: "")
            playable.beginNewHypothesis()
            XCTAssertEqual(playable.recognize(in: target.term)?.id, target.id)
        }
        XCTAssertTrue(playable.isComplete)
    }

    func testCompoundsAndSpellingVariants() {
        for caption in ["擬態語の話", "朱鷺メッセで待ち合わせ", "トキワ荘", "これだけ弁当を作るのは大変"] {
            let ids = Set(catalog.candidates(in: caption).map(\.id))
            XCTAssertTrue(ids.isDisjoint(with: ["擬態", "トキ", "だけ弁当"]), caption)
        }
        XCTAssertTrue(catalog.candidates(in: "３密について話した").contains { $0.id == "3密" })
        XCTAssertTrue(catalog.candidates(in: "警戒レベル５の意味").contains { $0.id == "警戒レベル5" })
        XCTAssertTrue(catalog.candidates(in: "元寇の歴史").contains { $0.id == "蒙古襲来" })
        XCTAssertFalse(catalog.candidates(in: "日明貿易").contains { $0.id == "勘合貿易" })
    }
}
