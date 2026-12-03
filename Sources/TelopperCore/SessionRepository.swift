import Foundation

public struct SessionLoadResult: Sendable {
    public var sessions: [RecordingSession]
    public var ignoredFileCount: Int
}

public enum SessionRepositoryError: Error, LocalizedError {
    case invalidSession

    public var errorDescription: String? {
        "会話の記録に不正な時刻が含まれているため、保存できませんでした。"
    }
}

/// Each session has a separate atomic JSON file. A damaged file never hides valid history.
public struct SessionRepository: Sendable {
    public let directory: URL

    public init(directory: URL) { self.directory = directory }

    public func save(_ recording: RecordingSession) throws {
        var session = recording
        guard isValid(session) else { throw SessionRepositoryError.invalidSession }
        if session.conversationScene == nil {
            session.conversationScene = ConversationSummary.make(for: session)?.title
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .millisecondsSince1970
        let data = try encoder.encode(session)
        try data.write(to: fileURL(id: session.id), options: .atomic)
        #if os(iOS)
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete],
                                               ofItemAtPath: fileURL(id: session.id).path)
        #endif
    }

    public func list() throws -> SessionLoadResult {
        guard FileManager.default.fileExists(atPath: directory.path) else {
            return .init(sessions: [], ignoredFileCount: 0)
        }
        let files = try FileManager.default.contentsOfDirectory(at: directory,
                       includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        var sessions: [RecordingSession] = []
        var ignored = 0
        for url in files where url.pathExtension.lowercased() == "json" {
            do {
                let session = try decoder.decode(RecordingSession.self, from: Data(contentsOf: url))
                guard isValid(session), url.lastPathComponent == fileURL(id: session.id).lastPathComponent else {
                    ignored += 1
                    continue
                }
                sessions.append(session)
            } catch {
                ignored += 1
            }
        }
        return .init(sessions: sessions.sorted { $0.startedAt > $1.startedAt }, ignoredFileCount: ignored)
    }

    public func delete(id: UUID) throws {
        let url = fileURL(id: id)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    private func fileURL(id: UUID) -> URL {
        directory.appendingPathComponent(id.uuidString).appendingPathExtension("json")
    }

    private func isValid(_ session: RecordingSession) -> Bool {
        let start = session.startedAt.timeIntervalSinceReferenceDate
        let end = session.endedAt.timeIntervalSinceReferenceDate
        guard start.isFinite, end.isFinite, end >= start else { return false }
        let duration = end - start
        return session.segments.allSatisfy {
            $0.startTime.isFinite && $0.endTime.isFinite &&
            $0.startTime >= 0 && $0.endTime >= $0.startTime && $0.endTime <= duration + 1
        } && session.telops.allSatisfy {
            $0.startTime.isFinite && $0.startTime >= 0 && $0.startTime <= duration + 1
        }
    }
}
