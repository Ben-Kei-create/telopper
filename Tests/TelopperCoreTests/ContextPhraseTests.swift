import Foundation
import XCTest
@testable import TelopperCore

final class ContextPhraseTests: XCTestCase {
    private let catalog = GlossaryCatalog()

    func testHiraganaCrossingPhraseEmitsBridgeWithoutGuessingBareHashi() {
        for caption in ["はしをわたる", "はしを渡る", "川のはしをわたった。", "はしを渡って帰る。", "はしを渡りたい。"] {
            XCTAssertTrue(catalog.candidates(in: caption).contains { $0.id == "橋" }, caption)
        }
        for caption in ["はし", "はしをわた", "はしで食べる", "はしを渡す", "おはしを渡る", "橋本さんと話した"] {
            XCTAssertFalse(catalog.candidates(in: caption).contains { $0.id == "橋" }, caption)
        }
    }

    func testContextPhraseAndSpellingUseTheSameCanonicalHistoryAndChallenge() throws {
        let word = try XCTUnwrap(catalog.terms.first { $0.id == "橋" })
        XCTAssertTrue(word.aliases.isEmpty)
        XCTAssertFalse(word.contextPhrases?.isEmpty ?? true)
        XCTAssertEqual(catalog.occurrenceCount(of: word, in: "橋を渡る。はしをわたる。"), 2)
        var scheduler = TelopScheduler()
        XCTAssertEqual(scheduler.process(text: "はしをわたる", at: 0).map(\.term), ["橋"])
        XCTAssertTrue(scheduler.process(text: "はしを渡る。橋を渡る", at: 1).isEmpty)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let session = RecordingSession(startedAt: start, endedAt: start.addingTimeInterval(10), style: .variety,
            segments: [.init(text: "はしをわたる。橋を渡る。", startTime: 0, endTime: 10)], telops: [])
        XCTAssertEqual(RecordingResults(session: session, knownTerms: []).newWords.map(\.id), ["橋"])
        XCTAssertTrue(RecordingResults(session: session, knownTerms: ["橋"]).newWords.isEmpty)
        var challenge = WordChallenge(terms: [word], knownTerms: [])
        XCTAssertEqual(challenge.recognize(in: "はしをわたる")?.id, "橋")
        XCTAssertTrue(challenge.isComplete)
        let restored = try JSONDecoder().decode(GlossaryTerm.self, from: JSONEncoder().encode(word))
        XCTAssertEqual(restored, word)
    }
}
