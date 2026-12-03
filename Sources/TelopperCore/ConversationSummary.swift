import Foundation

/// Editorial tags on dictionary words. These describe expressions used in a conversation.
public enum ConversationAxis: String, CaseIterable, Codable, Identifiable, Sendable {
    case expertise, analysis, ideas, planning, empathy, humor, curiosity, relaxation

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .expertise: return "専門性"
        case .analysis: return "分析"
        case .ideas: return "発想"
        case .planning: return "段取り"
        case .empathy: return "共感"
        case .humor: return "遊び心"
        case .curiosity: return "好奇心"
        case .relaxation: return "くつろぎ"
        }
    }

    fileprivate var scene: String {
        switch self {
        case .expertise: return "専門家の座談会"
        case .analysis: return "謎解き会議"
        case .ideas: return "アイデア工房"
        case .planning: return "作戦会議"
        case .empathy: return "友達とのお茶会"
        case .humor: return "バラエティ番組"
        case .curiosity: return "探検前の打ち合わせ"
        case .relaxation: return "休日の喫茶店"
        }
    }
}

public struct ConversationSummary: Equatable, Sendable {
    public let title: String
    public let words: [String]
    public let tagCounts: [ConversationAxis: Int]

    /// Each axis measures the share of distinct tagged words that carry that tag.
    public func fraction(for axis: ConversationAxis) -> Double {
        Double(tagCounts[axis, default: 0]) / Double(words.count)
    }

    public static func make(for session: RecordingSession, catalog: GlossaryCatalog = .init()) -> Self? {
        // Only captions count. A stale telop or a suppressed definition cannot change the result.
        guard session.segments.contains(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            return nil
        }
        let terms = WordEncyclopedia.usedTerms(in: session, catalog: catalog).filter {
            $0.conversationTags?.isEmpty == false
        }
        guard terms.count >= 2 else { return nil }

        var tagCounts: [ConversationAxis: Int] = [:]
        for term in terms {
            for tag in Set(term.conversationTags ?? []) {
                tagCounts[tag, default: 0] += 1
            }
        }
        let strongest = ConversationAxis.allCases.enumerated()
            .filter { tagCounts[$0.element, default: 0] > 0 }
            .sorted {
                let left = tagCounts[$0.element, default: 0]
                let right = tagCounts[$1.element, default: 0]
                return left == right ? $0.offset < $1.offset : left > right
            }
            .prefix(2)
            .map(\.element)
        guard let first = strongest.first else { return nil }

        let scenes: [Set<ConversationAxis>: String] = [
            [.expertise, .analysis]: "研究室の雑談",
            [.expertise, .curiosity]: "ふしぎ発見の勉強会",
            [.expertise, .ideas]: "発明家の打ち合わせ",
            [.analysis, .planning]: "探偵の作戦会議",
            [.analysis, .curiosity]: "謎を追う考察部",
            [.ideas, .planning]: "新番組の企画会議",
            [.ideas, .humor]: "大喜利の楽屋",
            [.ideas, .curiosity]: "放課後の探検クラブ",
            [.empathy, .humor]: "気の合う友達の楽屋トーク",
            [.empathy, .relaxation]: "ソファでくつろぐお茶会",
            [.humor, .relaxation]: "深夜ラジオのフリートーク",
            [.curiosity, .relaxation]: "カフェで始まる小さな探検"
        ]
        let title: String
        if let scene = scenes[Set(strongest)] {
            title = "\(scene)みたいな会話"
        } else if let second = strongest.dropFirst().first {
            title = "\(second.title)もある、\(first.scene)みたいな会話"
        } else {
            title = "\(first.scene)みたいな会話"
        }
        return Self(title: title, words: terms.map(\.term), tagCounts: tagCounts)
    }
}
