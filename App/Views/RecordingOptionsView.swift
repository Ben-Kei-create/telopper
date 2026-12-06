import SwiftUI

struct RecordingOptionsView: View {
    var isRecording = false
    var onStart: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @AppStorage("telopHapticsEnabled") private var hapticsEnabled = false
    @AppStorage("showRemainingTime") private var showRemainingTime = true
    @AppStorage("includeKnownWords") private var includeKnownWords = true
    @AppStorage("challengeEnabled") private var challengeEnabled = false
    @AppStorage("resultHapticsEnabled") private var resultHapticsEnabled = false
    @State private var showingDetails = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if !isRecording {
                        Text("今日は、どう話す？")
                            .font(TVTheme.displayFont(25, relativeTo: .title))
                        Picker("収録モード", selection: $challengeEnabled) {
                            Text("通常").tag(false)
                            Text("お題あり").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .padding(5)
                        .tvGlass(in: RoundedRectangle(cornerRadius: 14))
                        Text(challengeEnabled ? "まだ使っていないことばをお題に。まずは3語、合わないお題はパスできます。" : "いつもの会話を、そのままどうぞ。")
                            .font(TVTheme.font(14))
                            .fixedSize(horizontal: false, vertical: true)
                        if let onStart {
                            Button(action: onStart) { Label("同意画面へ", systemImage: "arrow.right") }
                                .buttonStyle(PrimaryButtonStyle())
                        }
                    }
                    DisclosureGroup(isExpanded: $showingDetails) {
                        VStack(alignment: .leading, spacing: 18) {
                            if !isRecording {
                                Toggle("登場済みのことばも表示", isOn: $includeKnownWords)
                                    .disabled(challengeEnabled)
                                Text(challengeEnabled ? "お題は未登場語から。3語ごとに区切り、最大15語です。" : "相手が変わっても同じ解説を楽しめます。オフにすると未登場語だけ。")
                                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                            }
                            Toggle("残り時間を表示", isOn: $showRemainingTime)
                            Toggle("テロップが出たときに振動", isOn: $hapticsEnabled)
                            Toggle("クリア・結果発表で振動", isOn: $resultHapticsEnabled)
                            Text("1回10分まで。効果音はありません。")
                                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                        }
                        .padding(.top, 16)
                    } label: {
                        Text("詳細設定").font(TVTheme.font(15).weight(.bold))
                    }
                    .tint(TVTheme.ink)
                    .font(TVTheme.font(15))
                }
                .tint(TVTheme.pink)
                .padding(24)
            }
            .background(TVTheme.background)
            .foregroundStyle(TVTheme.ink)
            .navigationTitle(isRecording ? "収録中の設定" : "収録オプション")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("閉じる") { dismiss() } }
            }
            .onAppear { if isRecording { showingDetails = true } }
        }
    }
}
