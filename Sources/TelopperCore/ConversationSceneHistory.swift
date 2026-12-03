import Foundation

public struct ConversationSceneHistory: Identifiable, Sendable {
    public var id: String { title }
    public let title: String
    public let sessions: [RecordingSession]

    /// Only results found in saved conversations appear in the collection.
    public static func discovered(in sessions: [RecordingSession]) -> [Self] {
        var grouped: [String: [RecordingSession]] = [:]
        for session in WordEntry.uniqueSessions(sessions) {
            guard let title = session.conversationScene ?? ConversationSummary.make(for: session)?.title else { continue }
            grouped[title, default: []].append(session)
        }
        return grouped.map { Self(title: $0.key, sessions: $0.value) }.sorted {
            if $0.sessions[0].startedAt != $1.sessions[0].startedAt {
                return $0.sessions[0].startedAt > $1.sessions[0].startedAt
            }
            return $0.title < $1.title
        }
    }
}
