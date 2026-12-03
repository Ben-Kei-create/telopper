/// A historical association of a word, independent of when the speakers lived.
public enum ConversationPeriod: String, Codable, Sendable {
    case eighties, showa

    public var title: String {
        switch self {
        case .eighties: return "1980年代"
        case .showa: return "昭和"
        }
    }

    /// 1980s entries also count as Showa clues because the selected items are from before 1989.
    static func strongest(in terms: [GlossaryTerm]) -> Self? {
        let cues = terms.compactMap(\.periodTag)
        let eighties = cues.filter { $0 == .eighties }.count
        let minimum = max(2, (terms.count + 2) / 3)
        if eighties >= minimum { return .eighties }
        if cues.count >= minimum { return .showa }
        return nil
    }

    func recap(settingTitle: String?) -> String {
        if let settingTitle { return "\(title)の\(settingTitle)" }
        switch self {
        case .eighties: return "1980年代の放課後"
        case .showa: return "昭和の茶の間"
        }
    }
}
