import Foundation

extension GlossaryCatalog {
    /// Deliberately narrow phrase rules. These do not infer arbitrary homophones from context.
    static let contextVocabulary: [GlossaryTerm] = [
        .init(term: "橋", conversationTags: [.curiosity],
              explanation: "川や道路などを越えて通行できるように架けた構造物。",
              metadata: .init(category: .everyday, reading: "はし",
                              sources: [URL(string: "https://www.hkd.mlit.go.jp/ks/douro_keikaku/qgmend0000002dyt.html")!]),
              excludedPrefixes: ["お", "御"],
              contextPhrases: ["はしをわたる", "はしを渡る", "はしをわたった", "はしを渡った",
                               "はしをわたって", "はしを渡って", "はしをわたり", "はしを渡り"])
    ]
}
