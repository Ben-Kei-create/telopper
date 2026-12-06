import Foundation

extension GlossaryCatalog {
    static let reviewedNewsVocabulary: [GlossaryTerm] = [
        .init(term: "夏日", conversationTags: [.analysis], explanation: "最高気温が25℃以上になる日のこと。", metadata: .init(category: .nature, tags: [.standard], era: .unspecified, reading: "なつび", sources: [URL(string: "https://www.jma.go.jp/jma/press/2602/27a/20260227_40degree.html")!])),
        .init(term: "真夏日", conversationTags: [.analysis], explanation: "最高気温が30℃以上になる日のこと。", metadata: .init(category: .nature, tags: [.standard], era: .unspecified, reading: "まなつび", sources: [URL(string: "https://www.jma.go.jp/jma/press/2602/27a/20260227_40degree.html")!])),
        .init(term: "猛暑日", conversationTags: [.analysis], explanation: "最高気温が35℃以上になる日のこと。", metadata: .init(category: .nature, tags: [.standard], era: .unspecified, reading: "もうしょび", sources: [URL(string: "https://www.jma.go.jp/jma/press/2602/27a/20260227_40degree.html")!])),
        .init(term: "熱帯夜", conversationTags: [.analysis, .empathy], explanation: "夜間の最低気温が25℃以上になること。", metadata: .init(category: .nature, tags: [.standard], era: .unspecified, reading: "ねったいや", sources: [URL(string: "https://www.mlit.go.jp/common/001182472.pdf")!])),
        .init(term: "冬日", conversationTags: [.analysis], explanation: "最低気温が0℃未満になる日のこと。", metadata: .init(category: .nature, tags: [.standard], era: .unspecified, reading: "ふゆび", sources: [URL(string: "https://www.mlit.go.jp/common/001182472.pdf")!])),
        .init(term: "真冬日", conversationTags: [.analysis], explanation: "最高気温が0℃未満の日のこと。", metadata: .init(category: .nature, tags: [.standard], era: .unspecified, reading: "まふゆび", sources: [URL(string: "https://www.mlit.go.jp/common/001182472.pdf")!])),
        .init(term: "円高", conversationTags: [.analysis, .expertise], explanation: "円の価値が他の通貨に比べて相対的に高い状態。", metadata: .init(category: .everyday, tags: [.standard], era: .unspecified, reading: "えんだか", sources: [URL(string: "https://www.boj.or.jp/about/education/oshiete/intl/g18.htm")!])),
        .init(term: "円安", conversationTags: [.analysis, .expertise], explanation: "円の価値が他の通貨に比べて相対的に低い状態。", metadata: .init(category: .everyday, tags: [.standard], era: .unspecified, reading: "えんやす", sources: [URL(string: "https://www.boj.or.jp/about/education/oshiete/intl/g18.htm")!])),
    ]
}
