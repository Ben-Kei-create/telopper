import Foundation

public enum ProgramStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case information
    case variety

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .information: return "情報番組"
        case .variety: return "バラエティ"
        }
    }
    public var subtitle: String {
        switch self {
        case .information: return "知らない言葉に、ひとこと解説。"
        case .variety: return "いつもの会話に、にぎやかな一枚。"
        }
    }
}

public enum ExplanationOrigin: String, Codable, Sendable {
    case dictionary
    case onDeviceAI

    public var label: String {
        switch self {
        case .dictionary: return "辞書解説"
        case .onDeviceAI: return "AI解説"
        }
    }
}

public struct TranscriptSegment: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var text: String
    public var startTime: TimeInterval
    public var endTime: TimeInterval

    public init(id: UUID = UUID(), text: String, startTime: TimeInterval, endTime: TimeInterval) {
        self.id = id
        self.text = text
        self.startTime = startTime
        self.endTime = endTime
    }
}

public struct TelopEvent: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var term: String
    public var explanation: String
    public var origin: ExplanationOrigin
    public var startTime: TimeInterval

    public init(id: UUID = UUID(), term: String, explanation: String,
                origin: ExplanationOrigin = .dictionary, startTime: TimeInterval) {
        self.id = id
        self.term = term
        self.explanation = explanation
        self.origin = origin
        self.startTime = startTime
    }
}

/// Audio is deliberately absent: only recognized text and displayed telops are persisted.
public struct RecordingSession: Identifiable, Codable, Equatable, Sendable {
    public static let maximumDuration: TimeInterval = 600
    public var id: UUID
    public var startedAt: Date
    public var endedAt: Date
    public var style: ProgramStyle
    public var segments: [TranscriptSegment]
    public var telops: [TelopEvent]
    public var conversationScene: String?

    public init(id: UUID = UUID(), startedAt: Date, endedAt: Date, style: ProgramStyle,
                segments: [TranscriptSegment], telops: [TelopEvent], conversationScene: String? = nil) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.style = style
        self.segments = segments
        self.telops = telops
        self.conversationScene = conversationScene
    }

    public var duration: TimeInterval { max(0, endedAt.timeIntervalSince(startedAt)) }
    public var title: String {
        let first = segments.first { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return first.map { String($0.text.prefix(24)) } ?? "会話の記録"
    }
}
