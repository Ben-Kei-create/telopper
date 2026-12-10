import Foundation
import TelopperCore
import XCTest
@testable import Telopper

@MainActor
final class HistoryInsightsTests: XCTestCase {
    func testConversationSceneCollectionUpdatesWhenItsLastConversationIsDeleted() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        func recording(_ offset: Double, scene: String) -> RecordingSession {
            .init(startedAt: start.addingTimeInterval(offset),
                  endedAt: start.addingTimeInterval(offset + 10), style: .variety,
                  segments: [.init(text: "発酵とうま味", startTime: 0, endTime: 5)],
                  telops: [], conversationScene: scene)
        }
        let first = recording(0, scene: "昭和の茶の間")
        let second = recording(20, scene: "昭和の茶の間")
        let third = recording(40, scene: "学校での学級会")
        let store = HistoryStore(previewSessions: [first, second, third])
        XCTAssertEqual(store.conversationScenes.map(\.title), ["学校での学級会", "昭和の茶の間"])
        XCTAssertEqual(store.conversationScenes.last?.sessions.map(\.id), [second.id, first.id])
        store.delete(second)
        XCTAssertEqual(store.conversationScenes.last?.sessions.map(\.id), [first.id])
        store.delete(first)
        XCTAssertEqual(store.conversationScenes.map(\.title), ["学校での学級会"])
        store.delete(third)
        XCTAssertTrue(store.conversationScenes.isEmpty)
    }

    func testSavingReplacingAndDeletingAConversationRefreshesHomeInsights() {
        let store = HistoryStore(previewSessions: [])
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        var session = RecordingSession(startedAt: start, endedAt: start.addingTimeInterval(10),
            style: .variety, segments: [.init(text: "サウナ、サウナ。", startTime: 0, endTime: 5)], telops: [])
        XCTAssertTrue(store.wordRanking.isEmpty)
        XCTAssertTrue(store.save(session))
        XCTAssertEqual(store.wordRanking.first?.count, 2)
        XCTAssertEqual(store.encyclopedia.usedCount, 1)
        session.segments = [.init(text: "整った。", startTime: 0, endTime: 5)]
        XCTAssertTrue(store.save(session))
        XCTAssertEqual(store.sessions.count, 1)
        XCTAssertEqual(store.wordRanking.map(\.id), ["整う"])
        store.delete(session)
        XCTAssertTrue(store.sessions.isEmpty)
        XCTAssertTrue(store.wordRanking.isEmpty)
        XCTAssertEqual(store.encyclopedia.usedCount, 0)
    }
}

extension HistoryInsightsTests {
    func testBatchDeletionPreservesUnselectedSessionsAndRebuildsInsights() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = HistoryStore(storageDirectory: directory)
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        func recording(_ text: String) -> RecordingSession {
            .init(startedAt: start, endedAt: start.addingTimeInterval(10), style: .variety,
                  segments: [.init(text: text, startTime: 0, endTime: 8)], telops: [])
        }
        let first = recording("サウナに行こう")
        let second = recording("発酵について話す")
        let survivor = recording("サウナにまた行った")
        XCTAssertTrue(store.save(first)); XCTAssertTrue(store.save(second)); XCTAssertTrue(store.save(survivor))
        XCTAssertEqual(store.delete(ids: [first.id, second.id, UUID()]), [first.id, second.id])
        XCTAssertEqual(store.sessions.map(\.id), [survivor.id])
        XCTAssertEqual(store.wordRanking.map(\.id), ["サウナ"])
        XCTAssertEqual(store.encyclopedia.usedCount, 1)
        let reloaded = HistoryStore(storageDirectory: directory)
        XCTAssertEqual(reloaded.sessions.map(\.id), [survivor.id])
        XCTAssertEqual(store.delete(ids: []), [])
    }
}

extension HistoryInsightsTests {
    func testPublishedResourcesAndLicenseAreInTheIPhoneApp() throws {
        XCTAssertTrue(GlossaryCatalog().terms.contains { $0.id == "硯箱" })
        let url = try XCTUnwrap(Bundle.main.url(forResource: "JapaneseWordNet-LICENSE", withExtension: "txt"))
        let license = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(license.contains("Francis Bond"))
        XCTAssertTrue(license.contains("Permission to use, copy, modify and distribute"))
    }
}

extension HistoryInsightsTests {
    func testConversationPersonaAppearsAndIsRemovedWhenItsEvidenceIsDeleted() {
        let store = HistoryStore(previewSessions: [])
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let texts = ["サウナで整う。", "発酵とうま味。", "オチと伏線の話。"]
        let recordings = texts.enumerated().map { index, text in
            RecordingSession(startedAt: start.addingTimeInterval(Double(index) * 30),
                             endedAt: start.addingTimeInterval(Double(index) * 30 + 20), style: .variety,
                             segments: [.init(text: text, startTime: 0, endTime: 15)], telops: [])
        }
        XCTAssertTrue(store.save(recordings[0]))
        XCTAssertTrue(store.save(recordings[1]))
        XCTAssertNil(store.persona)
        XCTAssertTrue(store.save(recordings[2]))
        XCTAssertNotNil(store.persona)
        store.delete(recordings[2])
        XCTAssertNil(store.persona)
    }
}
