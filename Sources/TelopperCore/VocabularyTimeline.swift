import Foundation

public enum WordBrowseMode: String, CaseIterable, Identifiable, Sendable {
    case generation, unused, random, kana
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .generation: return "世代のことば"
        case .unused: return "未使用"
        case .random: return "ランダム"
        case .kana: return "五十音順"
        }
    }
}

public enum VocabularyTimeline {
    /// Unknown years stay unknown; never infer an exact trend year from Showa/Heisei/Reiwa.
    public static func trendYears(in term: GlossaryTerm) -> [Int] {
        Array(Set(term.metadata?.trendYears ?? [])).sorted()
    }
    public static func generationDistance(for term: GlossaryTerm, birthDecade: Int, currentYear: Int) -> Int? {
        guard (1900...currentYear).contains(birthDecade), birthDecade.isMultiple(of: 10) else { return nil }
        let youthYear = min(currentYear, birthDecade + 20)
        let years = (term.metadata?.associatedYears ?? []) + trendYears(in: term)
        return years.filter { (1800...currentYear).contains($0) }.map { abs($0 - youthYear) }.min()
    }
    /// Stable across pagination and history refreshes; only the explicit shuffle changes it.
    public static func randomKey(for id: String, seed: UInt64) -> UInt64 {
        id.utf8.reduce(14_695_981_039_346_656_037 ^ seed) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
    }
}

extension GlossaryCatalog {
    /// Exact, documented years only. New years are appended after source review, never rolled forward.
    static func applyingVocabularyTimeline(_ term: GlossaryTerm) -> GlossaryTerm {
        var term = term
        let trends: [String: [Int]] = ["エモい": [2016, 2018], "サブスク": [2019], "3密": [2020], "タイパ": [2022], "ビジュ": [2025], "ドパガキ": [2026], "メロい": [2026], "フレネミー": [2026], "すぎて滅": [2026]]
        let associations: [String: [Int]] = [
            "ファミコン": [1983], "写ルンです": [1986], "テレホンカード": [1982],
            "ウォークマン": [1979], "VHS": [1976]
        ]
        if let years = trends[term.id] {
            term.metadata?.trendYears = years
            if term.metadata?.tags.contains(.trending) == false { term.metadata?.tags.append(.trending) }
        }
        let evidence: [String: String] = [
            "エモい": "https://dictionary.sanseido-publ.co.jp/topic/shingo2018/archive/2016/Preferenceall.html",
            "サブスク": "https://dictionary.sanseido-publ.co.jp/shingo/2019/best10/Preferenceall.html",
            "タイパ": "https://dictionary.sanseido-publ.co.jp/shingo/2022/best10/Preferenceall.html",
            "ビジュ": "https://dictionary.sanseido-publ.co.jp/shingo/2026/archive/2025/Preferenceall.html"
        ]
        if let source = evidence[term.id], let url = URL(string: source),
           term.metadata?.sources.contains(url) == false { term.metadata?.sources.append(url) }
        if term.id == "エモい", let url = URL(string: "https://dictionary.sanseido-publ.co.jp/topic/shingo2018/2018/Preferenceall.html") {
            term.metadata?.sources.append(url)
        }
        if let years = associations[term.id] { term.metadata?.associatedYears = years }
        return term
    }
}
