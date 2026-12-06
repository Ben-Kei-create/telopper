import Foundation

extension GlossaryCatalog {
 static let receivedClaudeNews003bVocabulary: [GlossaryTerm] = [
  .init(term: "特別警報", conversationTags: [.expertise, .planning], explanation: "警報の基準をはるかに超える現象が予想されるときの情報。", metadata: .init(category: .nature, tags: [.standard, .technical], era: .unspecified, reading: "とくべつけいほう", sources: [URL(string: "https://www.jma.go.jp/jma/kishou/know/tokubetsu-keiho")!])),
  .init(term: "大津波警報", conversationTags: [.expertise, .planning], explanation: "予想される津波が高いところで3mを超えるときの警報。", metadata: .init(category: .nature, tags: [.technical], era: .unspecified, reading: "おおつなみけいほう", sources: [URL(string: "https://www.jma.go.jp/jma/kishou/know/jishin/joho/tsunamiinfo.html")!])),
  .init(term: "津波警報", conversationTags: [.expertise, .planning], explanation: "津波が1mを超え3m以下と予想されるときの警報。", metadata: .init(category: .nature, tags: [.technical], era: .unspecified, reading: "つなみけいほう", sources: [URL(string: "https://www.jma.go.jp/jma/kishou/know/jishin/joho/tsunamiinfo.html")!])),
  .init(term: "津波注意報", conversationTags: [.expertise, .planning], explanation: "津波が0.2m以上1m以下と予想されるときの注意報。", metadata: .init(category: .nature, tags: [.technical], era: .unspecified, reading: "つなみちゅういほう", sources: [URL(string: "https://www.jma.go.jp/jma/kishou/know/jishin/joho/tsunamiinfo.html")!])),
  .init(term: "津波予報区", conversationTags: [.expertise], explanation: "津波の警報などを発表する単位として全国を分けた区域。", metadata: .init(category: .nature, tags: [.technical], era: .unspecified, reading: "つなみよほうく", sources: [URL(string: "https://www.jma.go.jp/jma/kishou/know/jishin/joho/tsunamiinfo.html")!])),
 ]
}
