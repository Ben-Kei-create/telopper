import Foundation
import XCTest
@testable import TelopperCore

final class WordSuggestionTests: XCTestCase {
    func testOnlyExplicitlyApprovedValidProposalProducesPublicIssueURL() throws {
        var proposal = WordSuggestion(term: "相づち", explanation: "短い返事。")
        XCTAssertNotNil(proposal.validationMessage)
        XCTAssertNil(proposal.submissionURL())
        proposal.permitsPublication = true
        let url = try XCTUnwrap(proposal.submissionURL())
        XCTAssertEqual(url.scheme, "https")
        XCTAssertEqual(url.host, "github.com")
        XCTAssertEqual(url.path, "/Ben-Kei-create/telopper/issues/new")
        XCTAssertNil(url.fragment)
    }

    func testJapaneseAndQueryCharactersCannotChangeDestinationOrInjectParameters() throws {
        let word = " AI & # ? + = 日本 "
        let proposal = WordSuggestion(term: word, explanation: "意味 & # ? + = を確認。", context: "補足。", permitsPublication: true)
        let url = try XCTUnwrap(proposal.submissionURL())
        let items = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(items.count, 3)
        XCTAssertEqual(items.first { $0.name == "title" }?.value, "[単語提案] AI & # ? + = 日本")
        let body = try XCTUnwrap(items.first { $0.name == "body" }?.value)
        XCTAssertTrue(body.contains(proposal.explanation))
        XCTAssertTrue(body.contains("補足。"))
        XCTAssertFalse(items.contains { $0.name == "token" || $0.name == "assignees" })
    }

    func testEmptyOverlongAndMultilineInputsAreRejected() {
        for word in ["", "  ", "一語\n別の語", String(repeating: "語", count: 41)] {
            XCTAssertNil(WordSuggestion(term: word, explanation: "解説。", permitsPublication: true).submissionURL())
        }
        for explanation in ["", "\n ", String(repeating: "あ", count: 201)] {
            XCTAssertNil(WordSuggestion(term: "用語", explanation: explanation, permitsPublication: true).submissionURL())
        }
        XCTAssertNil(WordSuggestion(term: "用語", explanation: "解説。", context: String(repeating: "あ", count: 201), permitsPublication: true).submissionURL())
    }

    func testEncodedURLSizeIsBoundedEvenForMultiScalarEmoji() {
        let proposal = WordSuggestion(term: "用語", explanation: String(repeating: "👨‍👩‍👧‍👦", count: 200), permitsPublication: true)
        XCTAssertNil(proposal.validationMessage)
        XCTAssertNil(proposal.submissionURL())
    }

    func testOldGlossaryJSONStillDecodesWithoutMetadata() throws {
        let json = Data(#"{"term":"サウナ","explanation":"温浴の一種。","aliases":[]}"#.utf8)
        let term = try JSONDecoder().decode(GlossaryTerm.self, from: json)
        XCTAssertEqual(term.category, .everyday)
        XCTAssertEqual(term.tags, [.standard])
        XCTAssertEqual(term.era, .unspecified)
        XCTAssertNil(term.metadata)
    }

    func testPublishedPeopleHaveFactSourcesAndAllPublishedTermsHaveClassification() throws {
        let terms = GlossaryCatalog.defaultTerms
        XCTAssertEqual(terms.count, 861)
        XCTAssertTrue(terms.allSatisfy { $0.metadata != nil && !$0.tags.isEmpty })
        let people = terms.filter { $0.category == .people }
        XCTAssertFalse(people.isEmpty)
        XCTAssertTrue(people.allSatisfy { !($0.metadata?.sources.isEmpty ?? true) })
        let original = try XCTUnwrap(people.first)
        let decoded = try JSONDecoder().decode(GlossaryTerm.self, from: JSONEncoder().encode(original))
        XCTAssertEqual(original, decoded)
    }
}
