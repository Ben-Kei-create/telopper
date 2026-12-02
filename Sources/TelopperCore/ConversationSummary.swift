import Foundation

public struct ConversationSummary: Equatable, Sendable {
    public let title: String
    public let words: [String]

    /// Playful titles based on at least two distinct saved-caption terms, never speaker traits.
    public static func make(for session: RecordingSession, catalog: GlossaryCatalog = .init()) -> Self? {
        guard session.segments.contains(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else { return nil }
        let used = Set(WordEncyclopedia.usedTerms(in: session, catalog: catalog).map(\.id))
        let rules: [(String, Set<String>)] = [
            ("サウナ部の作戦会議", ["サウナ", "整う"]),
            ("生物学者の会話", ["発酵", "カフェイン", "ドーパミン", "うま味"]),
            ("文豪たちの談話室", ["森鴎外", "夏目漱石", "紫式部", "源氏物語"]),
            ("未来研究所の会話", ["生成AI", "API", "アルゴリズム", "機械学習"]),
            ("時間旅行者の会話", ["平安京", "平安時代", "源氏物語", "紫式部"]),
            ("バラエティの楽屋トーク", ["大喜利", "オチ", "カンペ", "アドリブ", "テロップ"]),
            ("暮らしを整える編集会議", ["ミニマリスト", "アップサイクル", "デジタルデトックス"]),
            ("時間管理のプロ会議", ["タイパ", "ポモドーロ", "マルチタスク", "ルーティン"]),
            ("カメラマンの休憩室", ["逆光", "画角"]),
            ("音楽スタジオのひととき", ["リズム", "テンポ", "アンコール", "リハーサル"]),
            ("企画が止まらない会話", ["ブレスト", "アジェンダ", "アサイン", "フィードバック"]),
            ("学びの作戦会議", ["インプット", "アウトプット", "解像度", "フィードバック"]),
            ("物語の考察チーム", ["伏線", "フラグ", "オチ", "メタ"]),
            ("推し活サミット", ["推し", "沼", "エモい", "バズる"]),
            ("休日を極める会話", ["チル", "サウナ", "デジタルデトックス"]),
            ("お得を見つける作戦会議", ["コスパ", "タイパ", "サブスク"]),
            ("童心にかえる会話", ["大喜利", "ガチ", "ワンチャン", "オチ"]),
            ("不思議を追いかける会話", ["デジャブ", "ジンクス", "伏線"])
        ]
        var best: Self?
        var bestScore = -1
        for (title, keywords) in rules {
            let evidence = used.intersection(keywords)
            guard evidence.count >= 2 else { continue }
            let score = evidence.count * 100 / keywords.count
            if score > bestScore {
                bestScore = score
                best = Self(title: title, words: evidence.sorted())
            }
        }
        return best
    }
}
