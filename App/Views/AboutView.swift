import SwiftUI
import TelopperCore

struct AboutView: View {
    @AppStorage("telopHapticsEnabled") private var telopHapticsEnabled = false

    @AppStorage("resultHapticsEnabled") private var resultHapticsEnabled = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("会話を、気持ちよく楽しむために。")
                    .font(TVTheme.font(25, relativeTo: .title).weight(.bold))
                TVPanel {
                    Toggle("テロップが出たときに振動", isOn: $telopHapticsEnabled)
                        .font(TVTheme.font(15))
                        .tint(TVTheme.pink)
                    Toggle("クリア・結果発表で振動", isOn: $resultHapticsEnabled)
                        .font(TVTheme.font(15)).tint(TVTheme.pink)
                }
                #if DEBUG
                NavigationLink { PlusPlanPreview() } label: {
                    Label("PLUS プレビュー", systemImage: "sparkles")
                        .font(TVTheme.font(15).weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .padding(.horizontal, 16)
                        .tvGlass(in: Capsule(), interactive: true)
                }
                .buttonStyle(.plain)
                #endif
                section("声の扱い", text: "マイクの音声を端末内で文字に変えます。音声ファイルの保存や、音声・字幕の自動送信は行いません。ことばの提案では、入力した提案だけを本人の操作でGitHubへ渡します。日本語の端末内音声認識が使えない端末では、収録できません。認識用データの準備は端末の設定をご確認ください。")
                section("参加者みんなの同意を", text: "始める前に、必ず参加者全員に同意画面を見せてください。同意をやめたい人がいたら、すぐに収録を終了してください。別のアプリの通話音声や、システム音声の取り込みには対応していません。")
                section("端末に残るもの", text: "会話の字幕・解説テロップ・日時・番組の雰囲気・収録時間を、端末内の履歴に保存します。「履歴」から会話ごとに削除できます。端末のバックアップには、OSの設定により含まれる場合があります。")
                section("ことば図鑑", text: "保存された字幕に出た登録語に、自動でチェックが付きます。単語の意味と登場した会話を見返せます。コンプリート率は登録語全体のうち使用済みの割合です。手動ではチェックを付けられません。会話を削除し、その語が他の履歴にもなければチェックは外れます。音声認識の聞き間違いが反映されることもあります。")
                section("解説について", text: "この試作版では、登録済みの用語を端末内の辞書から探し、すぐに解説を表示します。生成AIや外部APIは使用していません。解説は一般的な意味の目安で、文脈に合わないこともあります。カード右上のメニューから、その言葉を今回の収録で非表示にできます。通報の外部送信は行いません。")
                section("今できること", text: "日本語字幕、辞書解説、同意画面、字幕とテロップの履歴、ことば図鑑、よく出ることばTOP10、図鑑の達成率に応じたスタンプ。1回10分で自動終了します。収録中も設定と残り時間の表示・明るさを変更できます。同じことばの解説は1回の収録につき1度です。")
                section("ことばの提案", text: "図鑑やこの画面から、追加してほしいことばと解説を開発者へ提案できます。GitHubのアカウントが必要で、投稿は公開されます。性的な内容・犯罪関連の語は掲載対象外です。開発者が確認後に採用を判断し、自動登録はしません。")
                section("これからのこと", text: "AIによる解説生成、動画クリップ書き出し、話者の色分け、英語モード、課金は未対応です。この試作版で料金は発生しません。")
                NavigationLink { WordEncyclopediaView() } label: {
                    Label("ことば図鑑を見る", systemImage: "character.book.closed")
                        .font(TVTheme.font(15))
                }
                NavigationLink { WordDiscoveryPreferencesView() } label: {
                    Label("生まれた年代・図鑑の表示", systemImage: "books.vertical")
                        .font(TVTheme.font(15))
                }
                NavigationLink { DictionaryLicenseView() } label: {
                    Label("辞書の出典とライセンス", systemImage: "book.closed")
                        .font(TVTheme.font(15))
                }
                NavigationLink { FontLicenseView() } label: {
                    Label("フォントのライセンス", systemImage: "textformat")
                        .font(TVTheme.font(15))
                }
                NavigationLink { WordSuggestionView() } label: {
                    Label("ことば・解説を開発者に提案", systemImage: "plus.bubble")
                        .font(TVTheme.font(15))
                }
                Link("マイク・音声認識の設定を開く", destination: URL(string: "app-settings:")!)
                    .font(TVTheme.font(15))
            }
            .padding(24).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .foregroundStyle(TVTheme.ink)
        .navigationTitle("設定と使い方")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, text: String) -> some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(TVTheme.font(17, relativeTo: .headline).weight(.bold))
                Text(text).font(TVTheme.font(14)).foregroundStyle(TVTheme.secondary).lineSpacing(5)
            }
        }
    }
}

private struct FontLicenseView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Noto Sans JP / Inter")
                    .font(TVTheme.font(21, relativeTo: .title2).weight(.bold))
                Text("SIL Open Font License 1.1")
                    .font(TVTheme.font(14)).foregroundStyle(TVTheme.secondary)
                ForEach(["NotoSansJP-OFL", "Inter-OFL"], id: \.self) { name in
                    Text(license(name)).font(TVTheme.font(12, relativeTo: .caption)).textSelection(.enabled)
                }
            }
            .padding(24).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .navigationTitle("ライセンス")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func license(_ name: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return "ライセンスを読み込めませんでした。配布元: github.com/google/fonts"
        }
        return text
    }
}

private struct DictionaryLicenseView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("日本語WordNet 2.1")
                    .font(TVTheme.font(22, relativeTo: .title2).weight(.bold))
                Text("語義や読みを参照し、テロッパー向けの短い説明に編集しています。各語の出典は図鑑の解説から確認できます。")
                    .font(TVTheme.font(14))
                Link("配布元", destination: URL(string: "https://bond-lab.github.io/wnja/")!)
                Text(license).font(TVTheme.font(12)).textSelection(.enabled)
            }.padding(24)
        }.background(TVTheme.background).navigationTitle("辞書の出典")
    }
    private var license: String {
        guard let url = Bundle.main.url(forResource: "JapaneseWordNet-LICENSE", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return "ライセンスを読み込めませんでした。" }
        return text
    }
}
