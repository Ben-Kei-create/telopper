import SwiftUI
import TelopperCore

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("会話を、気持ちよく楽しむために。")
                    .font(TVTheme.font(25, relativeTo: .title).weight(.bold))
                section("声の扱い", text: "マイクの音声を端末内で文字に変えます。音声ファイルの保存や、音声・字幕の外部送信は行いません。日本語の端末内音声認識が使えない端末では、収録できません。認識用データの準備は端末の設定をご確認ください。")
                section("参加者みんなの同意を", text: "始める前に、必ず参加者全員に同意画面を見せてください。同意をやめたい人がいたら、すぐに収録を終了してください。別のアプリの通話音声や、システム音声の取り込みには対応していません。")
                section("端末に残るもの", text: "会話の字幕・解説テロップ・日時・番組の雰囲気・収録時間を、端末内の履歴に保存します。「履歴」から会話ごとに削除できます。端末のバックアップには、OSの設定により含まれる場合があります。")
                section("解説について", text: "この試作版では、登録済みの用語を端末内の辞書から探し、すぐに解説を表示します。生成AIや外部APIは使用していません。解説は一般的な意味の目安で、文脈に合わないこともあります。カード右上のメニューから、その言葉を今回の収録で非表示にできます。通報の外部送信は行いません。")
                section("今できること", text: "日本語字幕、情報番組風・バラエティ風の2種類、辞書解説、同意画面、字幕とテロップの履歴。1回10分で自動終了します。デモはマイクを使わず、履歴にも残しません。効果音はマイクへの回り込みを避けるため、この試作では鳴らしません。")
                section("これからのこと", text: "AIによる解説生成、動画クリップ書き出し、話者の色分け、ランキング、単語帳、英語モード、課金は未対応です。この試作版で料金は発生しません。")
                NavigationLink { DictionaryView() } label: {
                    Label("登録済みのことばを見る", systemImage: "character.book.closed")
                        .font(TVTheme.font(15))
                }
                NavigationLink { FontLicenseView() } label: {
                    Label("フォントのライセンス", systemImage: "textformat")
                        .font(TVTheme.font(15))
                }
                Link("マイク・音声認識の設定を開く", destination: URL(string: "app-settings:")!)
                    .font(TVTheme.font(15))
            }
            .padding(24).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .navigationTitle("使い方とプライバシー")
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

private struct DictionaryView: View {
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                Text("この言葉が出たら、解説の出番です。")
                    .font(TVTheme.font(14)).foregroundStyle(TVTheme.secondary)
                ForEach(GlossaryCatalog.defaultTerms) { item in
                    TVPanel {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(item.term).font(TVTheme.font(20, relativeTo: .headline).weight(.bold)).foregroundStyle(TVTheme.lime)
                            Text(item.explanation).font(TVTheme.font(14))
                        }
                    }
                }
            }
            .padding(24).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background)
        .navigationTitle("登録済みのことば")
        .navigationBarTitleDisplayMode(.inline)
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
