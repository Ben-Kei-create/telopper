import Foundation

/// A playful description of saved conversations, never speaker identification or a personality diagnosis.
public struct ConversationPersona: Equatable, Sendable {
    public let title: String
    public let primaryAxis: ConversationAxis
    public let conversationCount: Int
    public let evidenceWords: [String]

    public static func make(from encyclopedia: WordEncyclopedia) -> Self? {
        var bySession: [UUID: [GlossaryTerm]] = [:]
        for entry in encyclopedia.entries where !(entry.term.conversationTags ?? []).isEmpty {
            for session in entry.sessions where session.segments.contains(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                bySession[session.id, default: []].append(entry.term)
            }
        }
        let conversations = bySession.values.filter { $0.count >= 2 }
        guard conversations.count >= 3 else { return nil }
        let words = Dictionary(conversations.flatMap { $0 }.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        guard words.count >= 6 else { return nil }
        // Equal weight per conversation. Repeating one word cannot dominate a profile.
        var scores: [ConversationAxis: Double] = [:]
        for terms in conversations {
            for term in terms {
                for axis in Set(term.conversationTags ?? []) {
                    scores[axis, default: 0] += 1 / Double(terms.count)
                }
            }
        }
        let axes = ConversationAxis.allCases.enumerated().filter { scores[$0.element, default: 0] > 0 }.sorted {
            let left = scores[$0.element, default: 0], right = scores[$1.element, default: 0]
            return abs(left - right) < 0.000_001 ? $0.offset < $1.offset : left > right
        }.map(\.element)
        guard let primary = axes.first else { return nil }
        let strong = Set(axes.prefix(2))
        let title: String
        switch strong {
        case [.expertise, .analysis]: title = "深掘りが得意な人"
        case [.ideas, .curiosity]: title = "ひらめき豊かな人"
        case [.empathy, .relaxation]: title = "一緒にいてほっとする人"
        case [.humor, .ideas]: title = "会話をおもしろくする人"
        case [.planning, .analysis]: title = "じっくり組み立てる人"
        case [.empathy, .humor]: title = "みんなを笑顔にする人"
        default:
            switch primary {
            case .expertise: title = "探究熱心な人"
            case .analysis: title = "じっくり考える人"
            case .ideas: title = "発想が自由な人"
            case .planning: title = "段取り上手な人"
            case .empathy: title = "思いやり豊かな人"
            case .humor: title = "ユーモア豊かな人"
            case .curiosity: title = "好奇心旺盛な人"
            case .relaxation: title = "くつろぎ上手な人"
            }
        }
        let evidence = words.values.sorted {
            let left = Set($0.conversationTags ?? []).intersection(strong).count
            let right = Set($1.conversationTags ?? []).intersection(strong).count
            return left == right ? $0.id < $1.id : left > right
        }.prefix(3).map(\.term)
        return Self(title: title, primaryAxis: primary, conversationCount: conversations.count, evidenceWords: evidence)
    }
}
