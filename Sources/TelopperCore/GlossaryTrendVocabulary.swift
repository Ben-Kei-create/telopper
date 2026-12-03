import Foundation

extension GlossaryCatalog {
    /// Reviewed slang, shipped through the same local catalog as other entries.
    static let trendVocabulary: [GlossaryTerm] = [
        .init(term: "ドパガキ", conversationTags: [.humor, .empathy],
              explanation: "刺激を求めがちな人を指す、自虐にも使う俗語。",
              aliases: ["どぱがき"],
              metadata: trendMetadata("どぱがき", source: "https://simeji.me/blog/details/16125")),
        .init(term: "メロい", conversationTags: [.empathy, .relaxation],
              explanation: "見た目や振る舞いに心を奪われるほど魅力的。",
              aliases: ["メロかった"],
              metadata: trendMetadata("めろい", source: "https://shibuya-trendresearch.jp/monthlytrendsurvey/4622/")),
        .init(term: "フレネミー", conversationTags: [.empathy, .analysis],
              explanation: "友人として振る舞いながら敵意を持つ人を指す語。",
              metadata: trendMetadata("ふれねみー", source: "https://shibuya-trendresearch.jp/monthlytrendsurvey/4622/")),
        .init(term: "すぎて滅", conversationTags: [.empathy, .humor],
              explanation: "好きなどの気持ちが強すぎることを誇張する表現。",
              aliases: ["過ぎて滅"],
              metadata: trendMetadata("すぎてめつ", source: "https://prtimes.jp/main/html/rd/p/000000970.000006410.html"),
              excludedSuffixes: ["亡", "茶", "び", "ぶ", "する", "し"]),
        .init(term: "風呂キャン", conversationTags: [.relaxation, .humor],
              explanation: "風呂に入るのをその日は見送る、という俗語。",
              aliases: ["風呂キャンセル界隈", "風呂キャンセル"],
              metadata: trendMetadata("ふろきゃん", source: "https://myhome-style.com/column/kaji/251126509670/")),
        .init(term: "ビジュ", conversationTags: [.ideas, .empathy],
              explanation: "髪型や服装、写真の写り方などを含む見た目。",
              metadata: trendMetadata("びじゅ", source: "https://dictionary.sanseido-publ.co.jp/shingo/2026/archive/2025/Preference02.html")),
        .init(term: "ホビ垢", conversationTags: [.ideas, .empathy],
              explanation: "趣味や推し活を中心に投稿するＳＮＳアカウント。",
              aliases: ["ホビアカ"],
              metadata: trendMetadata("ほびあか", source: "https://www.itmedia.co.jp/mobile/articles/2610/23/news002.html")),
        .init(term: "ガチャ活", conversationTags: [.curiosity, .humor],
              explanation: "カプセルトイを回し、集めたり飾ったりする趣味。",
              metadata: trendMetadata("がちゃかつ", source: "https://www.trans.co.jp/entertainment-goods/column/goods/gacha_pouch/"))
    ]

    private static func trendMetadata(_ reading: String, source: String) -> GlossaryMetadata {
        .init(tags: [.trending, .slang], era: .reiwa, reading: reading, sources: [URL(string: source)!])
    }
}
