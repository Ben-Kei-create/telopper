import Foundation

public enum WordCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case everyday, specialist, people, history, culture, lifestyle, nature
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .everyday: return "日常会話"
        case .specialist: return "専門用語"
        case .people: return "人物"
        case .history: return "歴史"
        case .culture: return "文化・作品"
        case .lifestyle: return "暮らし"
        case .nature: return "自然・科学"
        }
    }
}

public enum WordTag: String, CaseIterable, Codable, Identifiable, Sendable {
    case standard, technical, newWord, trending, slang, archaic
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .standard: return "一般語"
        case .technical: return "専門語"
        case .newWord: return "新語"
        case .trending: return "流行したことば"
        case .slang: return "俗語"
        case .archaic: return "古語・古典の表現"
        }
    }
}

public enum WordEra: String, CaseIterable, Codable, Identifiable, Sendable {
    case unspecified, ancient, medieval, earlyModern, meijiTaisho, showa, heisei, reiwa
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .unspecified: return "年代指定なし"
        case .ancient: return "古代"
        case .medieval: return "中世"
        case .earlyModern: return "近世"
        case .meijiTaisho: return "明治・大正"
        case .showa: return "昭和"
        case .heisei: return "平成"
        case .reiwa: return "令和"
        }
    }
}

public struct GlossaryMetadata: Codable, Equatable, Sendable {
    public var category: WordCategory
    public var tags: [WordTag]
    public var era: WordEra
    public var reading: String
    public var sources: [URL]
    public var dictionarySource: String?
    /// Documented years of popularity, not a claim that the word is currently trending.
    public var trendYears: [Int]?
    /// Years associated with a product, practice or expression, independently of its trend status.
    public var associatedYears: [Int]?

    public init(category: WordCategory = .everyday, tags: [WordTag] = [.standard],
                era: WordEra = .unspecified, reading: String = "", sources: [URL] = [],
                dictionarySource: String? = nil, trendYears: [Int]? = nil, associatedYears: [Int]? = nil) {
        self.category = category
        self.tags = tags
        self.era = era
        self.reading = reading
        self.sources = sources
        self.dictionarySource = dictionarySource
        self.trendYears = trendYears
        self.associatedYears = associatedYears
    }
}
