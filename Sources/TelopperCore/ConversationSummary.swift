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
}

public struct ConversationSummary: Equatable, Sendable {
    public let title: String
    public let words: [String]
    public let decisiveWords: [String]
    public let tagCounts: [ConversationAxis: Int]
    public let periodClueFraction: Double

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
        let words = terms.map(\.term)
        let setting = ConversationSetting.strongest(in: terms)
        let period = ConversationPeriod.strongest(in: terms)
        let saunaWords = terms.filter { ["サウナ", "整う", "ロウリュ", "外気浴"].contains($0.id) }
        let title: String
        let evidence: [GlossaryTerm]
        if let saved = session.conversationScene {
            title = saved
            if let period, saved.hasPrefix(period.title) {
                evidence = terms.filter { $0.periodTag != nil }
            } else if let setting, saved.hasPrefix(setting.title) {
                evidence = terms.filter { $0.settingTag == setting }
            } else if saved == "湯上がりの休憩室", saunaWords.count >= 2 {
                evidence = saunaWords
            } else {
                evidence = terms.sorted {
                    let left = Set($0.conversationTags ?? []).intersection(strongest).count
                    let right = Set($1.conversationTags ?? []).intersection(strongest).count
                    return left == right ? $0.id < $1.id : left > right
                }
            }
        } else if let period {
            let settingTitle = strongest.first.flatMap { axis in setting?.recap(for: axis) }
            title = period.recap(settingTitle: settingTitle)
            evidence = terms.filter { $0.periodTag != nil }
        } else if let setting, let axis = strongest.first {
            title = setting.recap(for: axis)
            evidence = terms.filter { $0.settingTag == setting }
        } else if saunaWords.count >= 2 && saunaWords.count * 2 >= terms.count {
            title = "湯上がりの休憩室"
            evidence = saunaWords
        } else if let generic = ConversationScenes.title(for: Set(strongest), words: words) {
            title = generic
            evidence = terms.sorted { left, right in
                let leftScore = Set(left.conversationTags ?? []).intersection(strongest).count
                let rightScore = Set(right.conversationTags ?? []).intersection(strongest).count
                return leftScore == rightScore ? left.id < right.id : leftScore > rightScore
            }
        } else {
            return nil
        }
        let periodClueCount = terms.filter { $0.periodTag != nil }.count
        return Self(title: title, words: words, decisiveWords: Array(evidence.prefix(2)).map(\.term), tagCounts: tagCounts,
                    periodClueFraction: Double(periodClueCount) / Double(terms.count))
    }
}
