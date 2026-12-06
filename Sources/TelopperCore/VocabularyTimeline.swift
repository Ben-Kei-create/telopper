import Foundation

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
    /// Shuffle both groups, with words from within a decade of the listener's youth first.
    public static func discoveryOrder(_ entries: [WordEntry], birthDecade: Int, currentYear: Int, seed: UInt64) -> [WordEntry] {
        let ranked = entries.map { entry in
            let distance = generationDistance(for: entry.term, birthDecade: birthDecade, currentYear: currentYear)
            let group = (distance ?? Int.max) <= 10 ? 0 : 1
            return (entry: entry, key: (group, randomKey(for: entry.id, seed: seed), entry.id))
        }
        return ranked.sorted { $0.key < $1.key }.map(\.entry)
    }

    /// A fixed seed holds the order steady while filtering and paging in the same presentation.
    public static func randomKey(for id: String, seed: UInt64) -> UInt64 {
        var hasher = Hasher()
        hasher.combine(seed)
        hasher.combine(id)
        return UInt64(truncatingIfNeeded: hasher.finalize())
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
