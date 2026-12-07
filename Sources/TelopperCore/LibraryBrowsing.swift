import Foundation

public enum KanaSection: String, CaseIterable, Identifiable, Sendable {
    case a = "あ", ka = "か", sa = "さ", ta = "た", na = "な", ha = "は", ma = "ま", ya = "や", ra = "ら", wa = "わ", alphanumeric = "英数", other = "その他"
    public var id: String { rawValue }
    public static func sortKey(for term: GlossaryTerm) -> String {
        let reading = term.metadata?.reading ?? ""
        return (reading.isEmpty ? term.term : reading)
            .precomposedStringWithCompatibilityMapping
            .applyingTransform(.hiraganaToKatakana, reverse: true)?
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "ja_JP"))
            .replacingOccurrences(of: "ゔ", with: "う") ?? term.term
    }
    public static func section(for term: GlossaryTerm) -> Self {
        guard let first = sortKey(for: term).unicodeScalars.first else { return .other }
        let c = first.value
        if (48...57).contains(c) || (65...90).contains(c) || (97...122).contains(c) { return .alphanumeric }
        switch c {
        case 0x3041...0x304A: return .a
        case 0x304B...0x3054: return .ka
        case 0x3055...0x305E: return .sa
        case 0x305F...0x3069: return .ta
        case 0x306A...0x306E: return .na
        case 0x306F...0x307D: return .ha
        case 0x307E...0x3082: return .ma
        case 0x3083...0x3088: return .ya
        case 0x3089...0x308D: return .ra
        case 0x308E...0x3093: return .wa
        default: return .other
        }
    }
}

public struct LibraryPage: Sendable {
    public let totalCount: Int
    public let pageSize: Int
    public let index: Int
    public var count: Int { max(1, (totalCount + pageSize - 1) / pageSize) }
    public var range: Range<Int> { let start = index * pageSize; return start..<min(totalCount, start + pageSize) }
    public init(totalCount: Int, pageSize: Int = 24, index: Int) {
        self.totalCount = max(0, totalCount)
        self.pageSize = max(1, pageSize)
        self.index = min(max(0, index), max(0, (max(0, totalCount) - 1) / max(1, pageSize)))
    }
}

public struct WordUsageContext: Identifiable, Sendable {
    public var id: UUID { segment.id }
    public let segment: TranscriptSegment
    public let before: String?
    public let after: String?

    /// Segment timestamps are approximate; no audio or inferred word-level timing is stored.
    public static func occurrences(of term: GlossaryTerm, in session: RecordingSession) -> [Self] {
        let catalog = GlossaryCatalog(terms: [term])
        let segments = session.segments.sorted { $0.startTime < $1.startTime }
        return segments.indices.compactMap { i in
            guard !catalog.candidates(in: segments[i].text).isEmpty else { return nil }
            return Self(segment: segments[i],
                        before: i > 0 ? segments[i - 1].text : nil,
                        after: i + 1 < segments.count ? segments[i + 1].text : nil)
        }
    }
}
