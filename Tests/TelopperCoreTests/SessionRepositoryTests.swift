import Foundation
import XCTest
@testable import TelopperCore

final class SessionRepositoryTests: XCTestCase {
    private var directory: URL!
    private var repository: SessionRepository!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        repository = SessionRepository(directory: directory)
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.removeItem(at: directory)
        }
    }

    private func session(start: TimeInterval = 1_700_000_000.25) -> RecordingSession {
        RecordingSession(startedAt: Date(timeIntervalSince1970: start),
            endedAt: Date(timeIntervalSince1970: start + 12.5), style: .variety,
            segments: [.init(text: "今日はサウナで整った", startTime: 0.5, endTime: 8.25)],
            telops: [.init(term: "整う", explanation: "心地よい状態。", startTime: 4.5)])
    }

    func testMissingDirectoryReturnsEmptyHistory() throws {
        let result = try repository.list()
        XCTAssertTrue(result.sessions.isEmpty)
        XCTAssertEqual(result.ignoredFileCount, 0)
    }

    func testSaveAndLoadPreserveTextIdentityAndFractionalDates() throws {
        let original = session()
        try repository.save(original)
        let loaded = try repository.list()
        var expected = original
        expected.conversationScene = try XCTUnwrap(ConversationSummary.make(for: original)?.title)
        XCTAssertEqual(loaded.sessions, [expected])
        XCTAssertEqual(loaded.sessions.first?.duration, 12.5)
        XCTAssertEqual(loaded.ignoredFileCount, 0)
    }

    func testNewerSessionsComeFirstAndSameIDUpdatesInsteadOfDuplicating() throws {
        let older = session(start: 1_700_000_000)
        var newer = session(start: 1_700_000_100)
        try repository.save(newer)
        try repository.save(older)
        newer.segments[0].text = "更新した字幕"
        try repository.save(newer)
        let result = try repository.list()
        XCTAssertEqual(result.sessions.map(\.id), [newer.id, older.id])
        XCTAssertEqual(result.sessions.first?.segments.first?.text, "更新した字幕")
    }

    func testCorruptAndMismatchedFilesDoNotHideValidHistory() throws {
        let valid = session(start: 1_700_000_000)
        try repository.save(valid)
        try Data("{broken".utf8).write(to: directory.appendingPathComponent("broken.json"))
        let validFile = directory.appendingPathComponent(valid.id.uuidString).appendingPathExtension("json")
        try FileManager.default.copyItem(at: validFile, to: directory.appendingPathComponent("wrong-id.json"))
        let result = try repository.list()
        XCTAssertEqual(result.sessions.map(\.id), [valid.id])
        XCTAssertEqual(result.ignoredFileCount, 2)
    }

    func testDeleteRemovesOnlyRequestedSessionAndIsIdempotent() throws {
        let first = session(start: 1_700_000_000)
        let second = session(start: 1_700_000_100)
        try repository.save(first)
        try repository.save(second)
        try repository.delete(id: first.id)
        try repository.delete(id: first.id)
        XCTAssertEqual(try repository.list().sessions.map(\.id), [second.id])
    }

    func testSceneCollectionUsesSavedTitlesGroupsLegacyRecordsAndFollowsDeletion() throws {
        let legacy = session()
        let title = try XCTUnwrap(ConversationSummary.make(for: legacy)?.title)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let legacyURL = directory.appendingPathComponent(legacy.id.uuidString).appendingPathExtension("json")
        try encoder.encode(legacy).write(to: legacyURL)

        var latest = session(start: 1_700_000_100)
        latest.conversationScene = title
        latest.segments[0].text = "辞書の語が出ていない"
        try repository.save(latest)

        var withoutScene = session(start: 1_700_000_200)
        withoutScene.segments[0].text = "こんにちは"
        try repository.save(withoutScene)

        var discovered = ConversationSceneHistory.discovered(in: try repository.list().sessions)
        XCTAssertEqual(discovered.map(\.title), [title])
        XCTAssertEqual(discovered.first?.sessions.map(\.id), [latest.id, legacy.id])

        try repository.delete(id: latest.id)
        discovered = ConversationSceneHistory.discovered(in: try repository.list().sessions)
        XCTAssertEqual(discovered.first?.sessions.map(\.id), [legacy.id])

        try repository.delete(id: legacy.id)
        XCTAssertTrue(ConversationSceneHistory.discovered(in: try repository.list().sessions).isEmpty)
    }

    func testInvalidTimesAreRejectedBeforeWriting() throws {
        var invalid = session()
        invalid.endedAt = invalid.startedAt.addingTimeInterval(-1)
        XCTAssertThrowsError(try repository.save(invalid))
        invalid = session()
        invalid.segments[0].startTime = -1
        XCTAssertThrowsError(try repository.save(invalid))
        invalid = session()
        invalid.telops[0].startTime = .nan
        XCTAssertThrowsError(try repository.save(invalid))
        invalid = session()
        invalid.segments[0].endTime = 999
        XCTAssertThrowsError(try repository.save(invalid))
        XCTAssertTrue(try repository.list().sessions.isEmpty)
    }

    func testPersistenceContainsOnlySessionTextAndMetadataWithoutAudioPayload() throws {
        let value = session()
        try repository.save(value)
        let file = directory.appendingPathComponent(value.id.uuidString).appendingPathExtension("json")
        let data = try Data(contentsOf: file)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(object.keys), Set(["id", "startedAt", "endedAt", "style", "segments", "telops", "conversationScene"]))
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), [file.lastPathComponent])
    }
}
