import Foundation

extension GlossaryCatalog {
    static let expansion: [GlossaryTerm] = [
        .init(term: "夏目漱石", conversationTags: [.ideas, .empathy, .curiosity], explanation: "『吾輩は猫である』などを著した日本の小説家。", metadata: .init(category: .people, era: .meijiTaisho, reading: "なつめそうせき", sources: [URL(string: "https://soseki-museum.jp/soseki-natsume/work-introduction/")!])),
        .init(term: "森鴎外", conversationTags: [.analysis, .ideas, .curiosity], explanation: "『舞姫』などを著した、医師でもある日本の作家。", aliases: ["森鷗外"], metadata: .init(category: .people, era: .meijiTaisho, reading: "もりおうがい", sources: [URL(string: "https://moriogai-kinenkan.jp/modules/contents/index.php?content_id=11")!])),
        .init(term: "紫式部", conversationTags: [.ideas, .empathy, .curiosity], explanation: "平安時代に『源氏物語』を著したとされる作家。", metadata: .init(category: .people, era: .ancient, reading: "むらさきしきぶ", sources: [URL(string: "https://www.bunka.go.jp/prmagazine/rensai/bunkazai/bunkazai_149.html")!])),
        .init(term: "源氏物語", conversationTags: [.ideas, .empathy, .curiosity], explanation: "紫式部が著したとされる、平安時代の長編物語。", metadata: .init(category: .culture, era: .ancient, reading: "げんじものがたり", sources: [URL(string: "https://www.bunka.go.jp/prmagazine/rensai/bunkazai/bunkazai_149.html")!])),
        .init(term: "平安時代", conversationTags: [.analysis, .curiosity], explanation: "平安京への遷都から始まる、日本の歴史上の時代。", metadata: .init(category: .history, era: .ancient, reading: "へいあんじだい", sources: [URL(string: "https://www.city.kyoto.lg.jp/sogo/page/0000015599.html")!])),
        .init(term: "平安京", conversationTags: [.analysis, .curiosity], explanation: "七九四年に桓武天皇が都を移した、現在の京都の都。", metadata: .init(category: .history, era: .ancient, reading: "へいあんきょう", sources: [URL(string: "https://www.city.kyoto.lg.jp/sogo/page/0000097185.html?furigana=on")!])),
        .init(term: "API", conversationTags: [.expertise, .ideas, .curiosity], explanation: "ソフトウェア同士が機能やデータをやり取りする窓口。", metadata: .init(category: .specialist, tags: [.technical], reading: "エーピーアイ", sources: [URL(string: "https://www.ibm.com/jp-ja/think/topics/api")!])),
        .init(term: "生成AI", conversationTags: [.expertise, .ideas, .curiosity], explanation: "文章や画像などの新しい内容を作り出す人工知能。", aliases: ["生成ＡＩ"], metadata: .init(category: .specialist, tags: [.technical, .newWord], reading: "せいせいエーアイ", sources: [URL(string: "https://www.ibm.com/jp-ja/think/topics/generative-ai")!])),
        .init(term: "アルゴリズム", conversationTags: [.expertise, .analysis, .planning], explanation: "問題を解くための、順序立てられた手順や計算方法。", metadata: .init(category: .specialist, tags: [.technical])),
        .init(term: "機械学習", conversationTags: [.expertise, .analysis, .curiosity], explanation: "データのパターンから、予測や判断の方法を学ぶ技術。", metadata: .init(category: .specialist, tags: [.technical], reading: "きかいがくしゅう", sources: [URL(string: "https://www.ibm.com/jp-ja/think/topics/generative-ai")!])),
        .init(term: "相づち", conversationTags: [.empathy, .relaxation], explanation: "相手の話に合わせて、うなずきや短い返事をすること。", aliases: ["相槌", "あいづち"], metadata: .init(reading: "あいづち")),
        .init(term: "気配り", conversationTags: [.planning, .empathy], explanation: "周囲の状況を考え、細かなところまで心を配ること。", metadata: .init(reading: "きくばり")),
        .init(term: "ワンチャン", conversationTags: [.humor, .curiosity], explanation: "俗に、うまくいく可能性が少しはあるという言い方。", metadata: .init(tags: [.slang])),
        .init(term: "温故知新", conversationTags: [.analysis, .ideas, .curiosity], explanation: "昔の知識や出来事から、新しい理解や知恵を得ること。", metadata: .init(category: .culture, tags: [.archaic], reading: "おんこちしん"))
    ]

    static func categorized(_ term: GlossaryTerm) -> GlossaryTerm {
        guard term.metadata == nil else { return term }
        var result = term
        if term.id == "タイパ" {
            result.metadata = .init(tags: [.newWord, .trending], era: .reiwa, reading: "たいぱ",
                sources: [URL(string: "https://dictionary.sanseido-publ.co.jp/shingo/2022/")!])
            return result
        }
        let science: Set<String> = ["ドーパミン", "カフェイン", "発酵", "うま味"]
        let culture: Set<String> = ["伏線", "フラグ", "アンコール", "アドリブ", "オチ", "大喜利", "カンペ", "テロップ", "リハーサル", "逆光", "画角", "リズム", "テンポ"]
        let lifestyle: Set<String> = ["サウナ", "整う", "ルーティン", "ポモドーロ", "デジタルデトックス", "ミニマリスト", "アップサイクル"]
        let slang: Set<String> = ["整う", "エモい", "沼", "推し", "チル", "ガチ", "バズる"]
        let category: WordCategory = science.contains(term.id) ? .nature : culture.contains(term.id) ? .culture : lifestyle.contains(term.id) ? .lifestyle : .everyday
        result.metadata = .init(category: category, tags: slang.contains(term.id) ? [.slang] : [.standard])
        return result
    }
}
