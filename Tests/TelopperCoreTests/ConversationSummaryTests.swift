import Foundation
import XCTest
@testable import TelopperCore

final class ConversationSummaryTests: XCTestCase {
    private func session(_ text: String) -> RecordingSession {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        return .init(startedAt: date, endedAt: date.addingTimeInterval(30), style: .variety,
                     segments: [.init(text: text, startTime: 0, endTime: 30)], telops: [])
    }

    func testRepeatedSingleWordOrUnknownWordsDoNotForceASummary() {
        XCTAssertNil(ConversationSummary.make(for: session("サウナ、サウナ、サウナ。")))
        XCTAssertNil(ConversationSummary.make(for: session("こんにちは。いい天気。")))
    }

    func testDifferentWordsAndGenresWithSameTagsProduceSameShapeAndTitle() {
        let science = ConversationSummary.make(for: session("発酵とうま味、カフェインの話。"))
        XCTAssertEqual(science?.title, "研究室の雑談みたいな会話")
        XCTAssertEqual(Set(science?.words ?? []), ["発酵", "うま味", "カフェイン"])
        XCTAssertEqual(science?.fraction(for: .expertise), 1)
        XCTAssertEqual(science?.fraction(for: .relaxation), 1.0 / 3)
        XCTAssertEqual(science?.fraction(for: .humor), 0)

        let catalog = GlossaryCatalog(terms: [
            .init(term: "科学", conversationTags: [.expertise, .analysis], explanation: "", metadata: .init(category: .nature)),
            .init(term: "会議", conversationTags: [.expertise, .analysis], explanation: "", metadata: .init(category: .everyday))
        ])
        XCTAssertEqual(ConversationSummary.make(for: session("科学と会議。"), catalog: catalog)?.title, science?.title)
    }

    func testTagsAndRepeatedAliasesDoNotInflateAxisShares() {
        let summary = ConversationSummary.make(for: session("整った。サウナ。ととのった。サウナ。"))
        XCTAssertEqual(summary?.words.count, 2)
        XCTAssertEqual(summary?.tagCounts[.relaxation], 2)
        XCTAssertEqual(summary?.fraction(for: .curiosity), 0.5)
        XCTAssertEqual(summary?.title, "ソファでくつろぐお茶会みたいな会話")
    }

    func testEachBuiltInWordHasMultipleDistinctConversationTags() {
        XCTAssertEqual(ConversationAxis.allCases.count, 8)
        for word in GlossaryCatalog.defaultTerms {
            let tags = word.conversationTags ?? []
            XCTAssertGreaterThanOrEqual(tags.count, 2, word.term)
            XCTAssertEqual(Set(tags).count, tags.count, word.term)
        }
    }

    func testStaleTelopsNeverAddEvidenceAndOutputIsDeterministic() {
        var saved = session("普通の話。")
        saved.telops = ["サウナ", "整う"].map { .init(term: $0, explanation: "説明。", startTime: 0) }
        XCTAssertNil(ConversationSummary.make(for: saved))
        let rich = session("ガチで大喜利のオチを考える。APIと生成AI。")
        XCTAssertEqual(ConversationSummary.make(for: rich), ConversationSummary.make(for: rich))
    }
}
