import Foundation

public struct GlossaryTerm: Identifiable, Codable, Equatable, Sendable {
    public var id: String { term }
    public var term: String
    public var explanation: String
    public var aliases: [String]
    public var metadata: GlossaryMetadata?
    public var conversationTags: [ConversationAxis]?
    public var settingTag: ConversationSetting?
    public var periodTag: ConversationPeriod?
    /// Reviewed phrases that identify this meaning; never expose them as spelling aliases.
    public var contextPhrases: [String]?
    /// If true, only reviewed phrases identify this meaning; bare spellings are ambiguous.
    public var requiresContext: Bool?
    /// Conservative compound boundaries for reviewed additions; never infer kana homonyms.
    public var matchesWholeKanjiWord: Bool?
    /// Keep this word available for lookups and captions without proposing it as a challenge prompt.
    public var excludedFromChallenge: Bool?
    private let excludedSuffixes: [String]?
    private let excludedPrefixes: [String]?

    public var category: WordCategory { metadata?.category ?? .everyday }
    public var tags: [WordTag] { metadata?.tags ?? [.standard] }
    public var era: WordEra { metadata?.era ?? .unspecified }

    public init(term: String, conversationTags: [ConversationAxis]? = nil, explanation: String,
                aliases: [String] = [], metadata: GlossaryMetadata? = nil,
                settingTag: ConversationSetting? = nil, periodTag: ConversationPeriod? = nil,
                excludedSuffixes: [String]? = nil, excludedPrefixes: [String]? = nil, contextPhrases: [String]? = nil, requiresContext: Bool? = nil,
                matchesWholeKanjiWord: Bool? = nil, excludedFromChallenge: Bool? = nil) {
        self.term = term
        self.conversationTags = conversationTags
        self.explanation = explanation
        self.aliases = aliases
        self.metadata = metadata
        self.settingTag = settingTag
        self.periodTag = periodTag
        self.excludedSuffixes = excludedSuffixes
        self.excludedPrefixes = excludedPrefixes
        self.contextPhrases = contextPhrases
        self.requiresContext = requiresContext
        self.matchesWholeKanjiWord = matchesWholeKanjiWord
        self.excludedFromChallenge = excludedFromChallenge
    }

    var blockedSuffixes: [String] { excludedSuffixes ?? [] }
    var blockedPrefixes: [String] { excludedPrefixes ?? [] }
}

/// A curated allowlist. Arbitrary names and unrecognized words are never sent to AI.
public struct GlossaryCatalog: Sendable {
    public var terms: [GlossaryTerm] {
        didSet { index = GlossaryIndex(terms: terms) }
    }
    private var index: GlossaryIndex
    private static let bundledIndex = GlossaryIndex(terms: defaultTerms)

    public init() {
        terms = Self.defaultTerms
        index = Self.bundledIndex
    }

    public init(terms: [GlossaryTerm]) {
        self.terms = terms
        index = GlossaryIndex(terms: terms)
    }

    public func candidates(in text: String) -> [GlossaryTerm] {
        matches(in: [text], canonicalOnly: false)
    }

    func matches(in captions: [String], canonicalOnly: Bool = true) -> [GlossaryTerm] {
        var hits: Set<Int> = []
        for caption in captions {
            index.scan(caption) { match in
                if !canonicalOnly || index.isCanonical(match.termIndex) {
                    hits.insert(match.termIndex)
                }
            }
        }
        return hits.sorted().map { terms[$0] }
    }

    var canonicalTerms: [GlossaryTerm] {
        index.canonicalIndices.map { terms[$0] }
    }

    /// Count saved-caption mentions, merging overlapping aliases of the same word.
    public func occurrenceCount(of term: GlossaryTerm, in text: String) -> Int {
        GlossaryCatalog(terms: [term]).occurrenceCounts(in: text)[0, default: 0]
    }

    func occurrenceCounts(in text: String) -> [Int: Int] {
        var rangesByTerm: [Int: [Range<Int>]] = [:]
        index.scan(text) { match in
            if index.isCanonical(match.termIndex) {
                rangesByTerm[match.termIndex, default: []].append(match.range)
            }
        }
        return rangesByTerm.mapValues { ranges in
            let ordered = ranges.sorted {
                if $0.lowerBound != $1.lowerBound { return $0.lowerBound < $1.lowerBound }
                return $0.upperBound > $1.upperBound
            }
            var end = 0
            var count = 0
            for range in ordered where range.lowerBound >= end {
                count += 1
                end = range.upperBound
            }
            return count
        }
    }

    /// Use the first registered meaning at runtime while keeping later raw entries for editorial review.
    static func preferredSpellings(in terms: [GlossaryTerm]) -> [GlossaryTerm] {
        func key(_ spelling: String) -> String {
            spelling.precomposedStringWithCompatibilityMapping.lowercased()
        }
        var registered: Set<String> = []
        var result: [GlossaryTerm] = []
        for var term in terms {
            guard registered.insert(key(term.term)).inserted else { continue }
            term.aliases = term.aliases.filter { registered.insert(key($0)).inserted }
            result.append(term)
        }
        return result
    }

    /// Original short descriptions, in order of registration.
    public static let defaultTerms: [GlossaryTerm] = preferredSpellings(in: ([
        .init(term: "サウナ", conversationTags: [.curiosity, .relaxation], explanation: "高温の室内で体を温める温浴の一種。"),
        .init(term: "整う", conversationTags: [.relaxation, .empathy], explanation: "サウナなどの後に感じる心地よい状態。", aliases: ["整った", "ととのう", "ととのった"]),
        .init(term: "エモい", conversationTags: [.empathy, .humor, .relaxation], explanation: "懐かしさや感動で心が動くこと。", aliases: ["エモかった"]),
        .init(term: "伏線", conversationTags: [.analysis, .ideas, .curiosity], explanation: "後の展開につながる、さりげない手掛かり。"),
        .init(term: "フラグ", conversationTags: [.analysis, .humor], explanation: "後の出来事を予感させるきっかけ。"),
        .init(term: "沼", conversationTags: [.empathy, .humor], explanation: "俗に、趣味などに深く夢中になった状態。", aliases: ["沼った", "沼る"]),
        .init(term: "推し", conversationTags: [.empathy, .humor], explanation: "特に応援したい、お気に入りの存在。"),
        .init(term: "解像度", conversationTags: [.expertise, .analysis], explanation: "比喩では、物事を捉える細かさのこと。"),
        .init(term: "リスケ", conversationTags: [.planning, .empathy], explanation: "決まっていた予定の日時を組み直すこと。"),
        .init(term: "コスパ", conversationTags: [.analysis, .planning], explanation: "支払う費用に対して得られる価値。"),
        .init(term: "タイパ", conversationTags: [.analysis, .planning], explanation: "かけた時間に対して得られる価値。"),
        .init(term: "フルリモート", conversationTags: [.expertise, .planning], explanation: "職場への出勤をせず、離れた場所で働く形。"),
        .init(term: "アサイン", conversationTags: [.expertise, .planning], explanation: "人やチームに、担当や役割を割り当てること。"),
        .init(term: "アジェンダ", conversationTags: [.expertise, .planning], explanation: "会議などで話し合う議題の一覧。"),
        .init(term: "ブレスト", conversationTags: [.ideas, .planning], explanation: "自由に案を出し合う、発想のための話し合い。"),
        .init(term: "サブスク", conversationTags: [.expertise, .analysis, .planning], explanation: "定額料金を継続して払う利用の仕組み。"),
        .init(term: "メタ", conversationTags: [.analysis, .ideas, .humor], explanation: "一歩引いた視点から、物事を捉えること。"),
        .init(term: "チル", conversationTags: [.relaxation, .empathy], explanation: "ゆったり落ち着いて過ごすこと。"),
        .init(term: "ガチ", conversationTags: [.planning, .empathy, .humor], explanation: "冗談ではなく、本気で取り組むこと。"),
        .init(term: "バズる", conversationTags: [.empathy, .humor], explanation: "口コミなどで一気に話題が広がること。", aliases: ["バズった"]),
        .init(term: "ドーパミン", conversationTags: [.expertise, .analysis, .curiosity], explanation: "意欲や学習などに関わる神経伝達物質。"),
        .init(term: "ルーティン", conversationTags: [.planning, .relaxation], explanation: "日々、決まった手順で繰り返すこと。", aliases: ["ルーチン"]),
        .init(term: "デジャブ", conversationTags: [.humor, .curiosity], explanation: "初めてなのに、経験済みと感じること。", aliases: ["デジャヴ"]),
        .init(term: "ジンクス", conversationTags: [.humor, .curiosity], explanation: "縁起などと結びつけて語られる言い伝え。"),
        .init(term: "アンコール", conversationTags: [.empathy, .humor], explanation: "終演後に、もう一度演奏などを求めること。"),
        .init(term: "アドリブ", conversationTags: [.ideas, .humor], explanation: "台本によらず、その場で考えて演じること。"),
        .init(term: "オチ", conversationTags: [.humor, .ideas], explanation: "笑い話などの、結末や締めくくり。"),
        .init(term: "大喜利", conversationTags: [.ideas, .humor], explanation: "お題に対して、面白い答えを出し合う遊び。"),
        .init(term: "カンペ", conversationTags: [.expertise, .planning], explanation: "出演者に見せる、せりふや進行のメモ。"),
        .init(term: "テロップ", conversationTags: [.expertise, .ideas, .humor], explanation: "映像に重ねて表示する、説明などの文字。"),
        .init(term: "リハーサル", conversationTags: [.planning, .expertise], explanation: "本番の前に、流れや動きを確かめる練習。"),
        .init(term: "逆光", conversationTags: [.expertise, .ideas], explanation: "見る側から見て、被写体の後ろにある光。"),
        .init(term: "画角", conversationTags: [.expertise, .ideas], explanation: "カメラが写せる範囲を角度で表したもの。"),
        .init(term: "リズム", conversationTags: [.expertise, .analysis, .relaxation], explanation: "音や動きに感じる、規則的な流れ。"),
        .init(term: "テンポ", conversationTags: [.expertise, .analysis, .relaxation], explanation: "音楽や会話などが、どのくらいの速さで進むか。"),
        .init(term: "ポモドーロ", conversationTags: [.expertise, .planning], explanation: "短い集中と休憩を繰り返す時間管理法。"),
        .init(term: "マルチタスク", conversationTags: [.expertise, .planning], explanation: "複数の作業を並行して進めること。"),
        .init(term: "インプット", conversationTags: [.ideas, .curiosity], explanation: "見聞きして、知識や情報を取り入れること。"),
        .init(term: "アウトプット", conversationTags: [.ideas, .planning], explanation: "学んだことを言葉や行動で外へ出すこと。"),
        .init(term: "フィードバック", conversationTags: [.analysis, .planning, .empathy], explanation: "結果や反応を、次の改善につなげること。"),
        .init(term: "デジタルデトックス", conversationTags: [.planning, .relaxation], explanation: "電子機器から距離を置いて過ごすこと。"),
        .init(term: "ミニマリスト", conversationTags: [.planning, .relaxation], explanation: "持ち物を厳選し、少なく暮らす人。"),
        .init(term: "アップサイクル", conversationTags: [.expertise, .ideas, .curiosity], explanation: "不要な物に、新しい価値を加えて作り替えること。"),
        .init(term: "カフェイン", conversationTags: [.expertise, .analysis, .curiosity], explanation: "コーヒーや茶などに含まれる成分の一つ。"),
        .init(term: "発酵", conversationTags: [.expertise, .analysis, .curiosity], explanation: "微生物の働きを生かして物質を変化させること。"),
        .init(term: "うま味", conversationTags: [.expertise, .analysis, .curiosity, .relaxation], explanation: "甘味などと並ぶ、基本的な味の一つ。", aliases: ["旨味", "旨み", "うまみ"])
    ] + expansion + everydayVocabulary + schoolVocabulary + trendVocabulary + retroVocabulary + reviewedDailyVocabulary + contextVocabulary + reviewedHistoryTrendAnimals + bundledVocabulary).map(categorized).map(applyingReviewedReading).map(applyingVocabularyTimeline))
}
