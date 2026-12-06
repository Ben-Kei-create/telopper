import SwiftUI
import TelopperCore

struct WordSuggestionView: View {
    @Environment(\.openURL) private var openURL
    @State private var term: String
    @State private var explanation: String
    @State private var category: WordCategory = .everyday
    @State private var context = ""
    @State private var permitsPublication = false
    @State private var confirming = false
    @State private var error: String?

    init(term: String = "", explanation: String = "") {
        _term = State(initialValue: term)
        _explanation = State(initialValue: explanation)
    }

    private var proposal: WordSuggestion {
        .init(term: term, explanation: explanation, category: category,
              context: context, permitsPublication: permitsPublication)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("辞書にほしい、ことばと解説。")
                    .font(TVTheme.displayFont(25, relativeTo: .title2))
                Text("追加の希望や解説の修正を開発者に提案できます。性的な内容・犯罪関連の語は掲載対象外です。採用前に内容を確認します。")
                    .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                TVPanel {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("ことば（40文字まで）").font(TVTheme.font(13).weight(.bold))
                        TextField("追加・修正したいことば", text: $term)
                            .tvGlassInput()
                        Text("解説案（200文字まで）").font(TVTheme.font(13).weight(.bold))
                        TextField("自分の言葉で、意味を教えてください", text: $explanation, axis: .vertical)
                            .lineLimit(3...8).tvGlassInput()
                        TVGlassSelect(title: "分類", value: category.title, selection: $category) {
                            ForEach(WordCategory.allCases) { item in Text(item.title).tag(item) }
                        }
                        TextField("補足・出典URLなど（任意・200文字まで）", text: $context, axis: .vertical)
                            .lineLimit(2...5).tvGlassInput()
                    }
                    .font(TVTheme.font(14))
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                Text("GitHubの公開投稿として受け付けます。アカウントが必要です。入力した提案だけをGitHubへ渡し、会話履歴や音声は添付しません。個人情報や非公開情報は書かないでください。")
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                Toggle("提案の公開と、採用時の編集・辞書への掲載に同意します", isOn: $permitsPublication)
                    .font(TVTheme.font(13))
                    .toggleStyle(TVCheckboxStyle())
                if let message = proposal.validationMessage {
                    Text(message).font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                }
                Button("提案内容を確認") {
                    error = nil
                    confirming = true
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(proposal.validationMessage != nil)
                .opacity(proposal.validationMessage == nil ? 1 : 0.45)
            }
            .padding(24).frame(maxWidth: 680).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background).foregroundStyle(TVTheme.ink)
        .navigationTitle("ことばを提案")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $confirming) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text(proposal.term)
                            .font(TVTheme.displayFont(24, relativeTo: .title2))
                        Text(proposal.category.title)
                            .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                        Text(proposal.explanation).font(TVTheme.font(16))
                        if !proposal.context.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(proposal.context)
                                .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                        }
                        Text("GitHubの画面で公開投稿を確定します。")
                            .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                        if let error {
                            Text(error).font(TVTheme.font(13)).foregroundStyle(TVTheme.pink)
                        }
                    }
                    .frame(maxWidth: 620, alignment: .leading)
                    .padding(24)
                    .frame(maxWidth: .infinity)
                }
                .safeAreaInset(edge: .bottom) {
                    Button("GitHubの投稿画面を開く") { openSubmission() }
                        .buttonStyle(PrimaryButtonStyle())
                        .frame(maxWidth: 620)
                        .padding(20)
                        .frame(maxWidth: .infinity)
                        .background(TVTheme.background)
                }
                .background(PopBackdrop())
                .foregroundStyle(TVTheme.ink)
                .navigationTitle("提案の確認")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("戻る") { confirming = false }
                    }
                }
            }
        }
    }

    private func openSubmission() {
        guard let url = proposal.submissionURL() else {
            error = "提案文を短くして、もう一度お試しください。"
            return
        }
        openURL(url) { accepted in
            if accepted { confirming = false }
            else { error = "投稿画面を開けませんでした。通信環境とブラウザを確認してください。" }
        }
    }
}
