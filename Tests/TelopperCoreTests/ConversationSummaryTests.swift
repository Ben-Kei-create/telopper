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

    func testScienceAndLiteratureTitlesUseEvidenceFromSavedCaptions() {
        let science = ConversationSummary.make(for: session("発酵とうま味、カフェインの話。"))
        XCTAssertEqual(science?.title, "生物学者の会話")
        XCTAssertEqual(Set(science?.words ?? []), ["発酵", "うま味", "カフェイン"])
        XCTAssertEqual(ConversationSummary.make(for: session("森鴎外と夏目漱石。"))?.title, "文豪たちの談話室")
        XCTAssertEqual(ConversationSummary.make(for: session("サウナで整った。"))?.title, "サウナ部の作戦会議")
    }

    func testStaleTelopsNeverAddEvidenceAndOutputIsDeterministic() {
        var saved = session("普通の話。")
        saved.telops = ["サウナ", "整う"].map { .init(term: $0, explanation: "説明。", startTime: 0) }
        XCTAssertNil(ConversationSummary.make(for: saved))
        let rich = session("ガチで大喜利のオチを考える。APIと生成AI。")
        XCTAssertEqual(ConversationSummary.make(for: rich), ConversationSummary.make(for: rich))
    }
}
