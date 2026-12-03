import SwiftUI

struct RecordingOptionsView: View {
    var isRecording = false
    var onStart: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @AppStorage("telopHapticsEnabled") private var hapticsEnabled = false
    @AppStorage("showRemainingTime") private var showRemainingTime = true
    @AppStorage("includeKnownWords") private var includeKnownWords = true
    @AppStorage("challengeEnabled") private var challengeEnabled = false

    @AppStorage("resultHapticsEnabled") private var resultHapticsEnabled = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    TVPanel {
                        VStack(alignment: .leading, spacing: 20) {
                            if !isRecording {
                                Toggle("チャレンジモード", isOn: $challengeEnabled)
                                Text("図鑑に未登場のことばを1語ずつお題に。会話で使うと解説と次のお題が出ます。1回最大15語です。")
                                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                                Divider()
                                Toggle("図鑑に登場済みのことばも表示", isOn: $includeKnownWords)
                                    .disabled(challengeEnabled)
                                Text("会話相手が変わるときも、同じことばの解説を楽しめます。オフにすると未登場のことばだけを表示します。")
                                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                                if challengeEnabled {
                                    Text("チャレンジ中は、未登場のことばだけが対象です。")
                                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.pink)
                                }
                                Divider()
                            }
                            Toggle("残り時間を表示", isOn: $showRemainingTime)
                            Divider()
                            Toggle("テロップが出たときに振動", isOn: $hapticsEnabled)
                            Divider()
                            Toggle("クリア・結果発表で振動", isOn: $resultHapticsEnabled)
                        }
                        .font(TVTheme.font(15)).tint(TVTheme.pink)
                    }
                    Text("1回の会話は10分まで。時間を非表示にしても、10分で自動終了します。")
                        .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                    Text("効果音はありません。設定は次回の収録にも引き継がれます。")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                    if let onStart {
                        Button(action: onStart) {
                            Label("同意画面へ", systemImage: "arrow.right")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                }
                .padding(24)
            }
            .background(TVTheme.background)
            .foregroundStyle(TVTheme.ink)
            .navigationTitle("収録オプション")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}
