import Foundation

public struct WordSuggestion: Sendable {
    public var term: String
    public var explanation: String
    public var category: WordCategory
    public var context: String
    public var permitsPublication: Bool

    public init(term: String, explanation: String, category: WordCategory = .everyday,
                context: String = "", permitsPublication: Bool = false) {
        self.term = term
        self.explanation = explanation
        self.category = category
        self.context = context
        self.permitsPublication = permitsPublication
    }

    public var validationMessage: String? {
        let word = term.trimmingCharacters(in: .whitespacesAndNewlines)
        let meaning = explanation.trimmingCharacters(in: .whitespacesAndNewlines)
        if !(1...40).contains(word.count) || word.contains(where: { $0.isNewline }) {
            return "ことばを1〜40文字で、改行せず入力してください。"
        }
        if !(1...200).contains(meaning.count) { return "解説を1〜200文字で入力してください。" }
        if context.count > 200 { return "補足は200文字以内にしてください。" }
        if !permitsPublication { return "公開と、採用時の編集・掲載への同意を確認してください。" }
        return nil
    }

    /// Construct only on explicit user action. No transcript, recording, identity or device data.
    public func submissionURL() -> URL? {
        guard validationMessage == nil else { return nil }
        let word = term.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = """
        ## 単語の追加・修正提案
        ことば: \(word)
        分類: \(category.title)

        ### 解説案
        \(explanation.trimmingCharacters(in: .whitespacesAndNewlines))

        ### 補足・出典（任意）
        \(context.trimmingCharacters(in: .whitespacesAndNewlines))

        公開と、採用時の編集・掲載に同意しました。
        会話履歴・音声・端末情報は添付していません。
        """
        var components = URLComponents(string: "https://github.com/Ben-Kei-create/telopper/issues/new")!
        components.queryItems = [
            URLQueryItem(name: "template", value: "word-suggestion.md"),
            URLQueryItem(name: "title", value: "[単語提案] \(word)"),
            URLQueryItem(name: "body", value: body)
        ]
        // GitHub decodes form-style query strings; preserve literal plus signs.
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = components.url, url.absoluteString.utf8.count <= 7_500 else { return nil }
        return url
    }
}
