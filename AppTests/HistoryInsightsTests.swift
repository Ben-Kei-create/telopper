import Foundation
import TelopperCore
import XCTest
@testable import Telopper

@MainActor
final class HistoryInsightsTests: XCTestCase {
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
