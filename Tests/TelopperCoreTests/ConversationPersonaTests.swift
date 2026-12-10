import XCTest
@testable import TelopperCore

final class ConversationPersonaTests: XCTestCase {
    private let curious = ["探究", "観察", "発見", "探索", "疑問", "実験"]
    private func term(_ text: String, axis: ConversationAxis = .curiosity) -> GlossaryTerm {
        .init(term: text, conversationTags: [axis], explanation: "テスト用の説明です。")
    }
    private func session(_ text: String, id: UUID = UUID()) -> RecordingSession {
        .init(id: id, startedAt: .distantPast, endedAt: .distantPast.addingTimeInterval(20), style: .variety,
              segments: [.init(text: text, startTime: 0, endTime: 15)], telops: [])
    }
    private func profile(_ sessions: [RecordingSession], terms: [GlossaryTerm]? = nil) -> ConversationPersona? {
        .make(from: WordEncyclopedia(sessions: sessions, catalog: .init(terms: terms ?? curious.map { term($0) })))
    }

    func testWaitsForSeveralConversationsAndVariedWords() {
        let recordings = [session("探究、観察"), session("発見、探索"), session("疑問、実験")]
        XCTAssertNil(profile(Array(recordings.prefix(2))))
        XCTAssertEqual(profile(recordings)?.title, "好奇心旺盛な人")
        XCTAssertEqual(profile(recordings)?.conversationCount, 3)
        XCTAssertNil(profile((0..<10).map { _ in session("探究、観察") }))
    }

    func testRepeatedWordsAndDuplicateSnapshotsDoNotInflateTheProfile() {
        let recordings = [session("探究、観察"), session("発見、探索"), session("疑問、実験")]
        var repeated = recordings
        repeated[0].segments[0].text = String(repeating: "探究、観察。", count: 200)
        XCTAssertEqual(profile(recordings), profile(repeated))
        XCTAssertEqual(profile(recordings + recordings), profile(recordings))
        XCTAssertNil(profile([recordings[0], recordings[0], recordings[1]]))
    }

    func testLongConversationCannotOutweighSeveralOtherConversationsByWordVolume() {
        let expertTerms = (0..<20).map { term("専門語\($0)", axis: .expertise) }
        let recordings = [session("探究、観察"), session("発見、探索"), session("疑問、実験"), session(expertTerms.map(\.term).joined(separator: "、"))]
        XCTAssertEqual(profile(recordings, terms: curious.map { term($0) } + expertTerms)?.primaryAxis, .curiosity)
    }

    func testDeletingHistoryRemovesItsContributionAndOldTelopsAreNotEvidence() {
        let recordings = [session("探究、観察"), session("発見、探索"), session("疑問、実験")]
        XCTAssertNotNil(profile(recordings))
        XCTAssertNil(profile(Array(recordings.dropLast())))
        var legacy = recordings[2]
        legacy.segments = []
        legacy.telops = [.init(term: "疑問", explanation: "説明", startTime: 0), .init(term: "実験", explanation: "説明", startTime: 1)]
        XCTAssertNil(profile([recordings[0], recordings[1], legacy]))
    }
}
