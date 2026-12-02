import XCTest
@testable import TelopperCore

final class WordChallengeTests: XCTestCase {
    private var terms: [GlossaryTerm] {
        (0..<20).map { .init(term: "お題\($0)、", explanation: "ことばの解説。") }
    }

    func testKnownWordsAndDuplicateIDsAreExcludedBeforeApplyingFifteenWordLimit() {
        let input = terms
        let challenge = WordChallenge(terms: [input[0]] + input, knownTerms: [input[0].id, input[1].id])
        XCTAssertEqual(challenge.targets.count, 15)
        XCTAssertEqual(Set(challenge.targets.map(\.id)).count, 15)
        XCTAssertEqual(challenge.current?.id, input[2].id)
    }

    func testCompletesAtFifteenAndNeverCreatesASixteenthTarget() {
        var challenge = WordChallenge(terms: terms, knownTerms: [])
        for _ in 0..<15 {
            let word = challenge.current!.term
            XCTAssertNotNil(challenge.recognize(in: word))
            challenge.beginNewHypothesis()
        }
        XCTAssertTrue(challenge.isComplete)
        XCTAssertNil(challenge.current)
        XCTAssertEqual(challenge.completed.count, 15)
        XCTAssertNil(challenge.recognize(in: terms[15].term))
    }

    func testWordsSpokenBeforeTheirPromptDoNotAutoCompleteTheNextTarget() {
        let words = [GlossaryTerm(term: "第一", explanation: "一つ目。"), .init(term: "第二", explanation: "二つ目。")]
        var challenge = WordChallenge(terms: words, knownTerms: [])
        XCTAssertEqual(challenge.recognize(in: "第一、第二。")?.term, "第一")
        XCTAssertNil(challenge.recognize(in: "第一、第二。"))
        XCTAssertEqual(challenge.recognize(in: "第一、第二。もう一度、第二。")?.term, "第二")
    }

    func testNewRecognitionHypothesisCanMatchTheNextWordOnce() {
        let words = [GlossaryTerm(term: "第一", explanation: "一つ目。"), .init(term: "第二", explanation: "二つ目。")]
        var challenge = WordChallenge(terms: words, knownTerms: [])
        _ = challenge.recognize(in: "第一、第二。")
        challenge.beginNewHypothesis()
        XCTAssertNil(challenge.recognize(in: "第一。"))
        XCTAssertNotNil(challenge.recognize(in: "第二。"))
        XCTAssertTrue(challenge.isComplete)
    }

    func testAliasesMatchButDifferentKatakanaWordsDoNot() {
        let word = GlossaryTerm(term: "整う", explanation: "心地よい。", aliases: ["ととのった"])
        var challenge = WordChallenge(terms: [word], knownTerms: [])
        XCTAssertEqual(challenge.recognize(in: "ととのった！")?.id, "整う")
        var other = WordChallenge(terms: [.init(term: "ガチ", explanation: "本気。")], knownTerms: [])
        XCTAssertNil(other.recognize(in: "ガチョウ"))
        XCTAssertNotNil(other.recognize(in: "ガチでやる"))
    }

    func testShortOrEmptyPoolDoesNotInventTargetsOrClaimAClear() {
        let one = terms[0]
        var short = WordChallenge(terms: [one], knownTerms: [])
        _ = short.recognize(in: one.term)
        XCTAssertEqual(short.completed.count, 1)
        XCTAssertTrue(short.isComplete)
        let none = WordChallenge(terms: [one], knownTerms: [one.id])
        XCTAssertTrue(none.targets.isEmpty)
        XCTAssertNil(none.current)
        XCTAssertFalse(none.isComplete)
    }
}
