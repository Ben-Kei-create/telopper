import Foundation

extension GlossaryCatalog {
    static let retroVocabulary: [GlossaryTerm] = [
        .init(term: "ファミコン", conversationTags: [.humor, .relaxation, .curiosity],
              explanation: "任天堂が1983年に発売した家庭用ゲーム機。",
              aliases: ["ファミリーコンピュータ", "ファミリーコンピューター"],
              metadata: retroMetadata("ふぁみこん", source: "https://www.nintendo.com/jp/famicom/hardware/index.html"),
              periodTag: .eighties),
        .init(term: "写ルンです", conversationTags: [.ideas, .curiosity, .relaxation],
              explanation: "富士フイルムが1986年に発売したレンズ付きフィルム。",
              aliases: ["写ルンデス"],
              metadata: retroMetadata("うつるんです", source: "https://quicksnap.fujifilm.com/ja-jp/history/"),
              periodTag: .eighties),
        .init(term: "テレホンカード", conversationTags: [.planning, .expertise],
              explanation: "1982年に販売が始まった公衆電話用の前払いカード。",
              metadata: retroMetadata("てれほんかーど", source: "https://www.ntt-card.co.jp/company/history.html"),
              periodTag: .eighties),
        .init(term: "黒電話", conversationTags: [.expertise, .curiosity],
              explanation: "かつて家庭に広まった、回転ダイヤル式の黒い電話機。",
              metadata: retroMetadata("くろでんわ", source: "https://group.ntt/jp/group/history/"),
              periodTag: .showa),
        .init(term: "ウォークマン", conversationTags: [.relaxation, .curiosity],
              explanation: "ソニーが1979年に発売した携帯型音楽プレーヤー。",
              metadata: retroMetadata("うぉーくまん", source: "https://www.sony.com/ja/SonyInfo/CorporateInfo/History/sonyhistory-e.html"),
              periodTag: .showa),
        .init(term: "VHS", conversationTags: [.expertise, .relaxation],
              explanation: "1976年に家庭用機が登場したビデオテープの規格。",
              aliases: ["ブイエイチエス"],
              metadata: retroMetadata("ぶいえいちえす", source: "https://www.jvc.com/content/dam/pdf/jkh_ar_2008_ja_cps.pdf#page=22"),
              periodTag: .showa)
    ]

    private static func retroMetadata(_ reading: String, source: String) -> GlossaryMetadata {
        .init(category: .culture, era: .showa, reading: reading, sources: [URL(string: source)!])
    }
}
