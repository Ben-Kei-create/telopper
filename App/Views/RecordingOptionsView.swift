import SwiftUI

struct RecordingOptionsView: View {
    var isRecording = false
    var onStart: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var preferences: RecordingPreferences
    @EnvironmentObject private var haptics: TelopHaptics
    @State private var draft = RecordingSettings()
    @State private var showingDetails = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if !isRecording {
                        Text("今日は、どう話す？").font(TVTheme.displayFont(25, relativeTo: .title))
                        Picker("収録モード", selection: $draft.challengeEnabled) {
                            Text("通常").tag(false)
                            Text("お題あり").tag(true)
                        }.pickerStyle(.segmented)
                        Text(draft.challengeEnabled ? "未登場のことばがお題に。まずは3語、パスもできます。" : "いつもの会話を、そのままどうぞ。")
                            .font(TVTheme.font(14))
                    }
                    DisclosureGroup(isExpanded: $showingDetails) {
                        VStack(alignment: .leading, spacing: 18) {
                            if !isRecording {
                                Toggle("登場済みのことばも表示", isOn: $draft.includeKnownWords)
                                    .disabled(draft.challengeEnabled)
                            }
                            Toggle("残り時間を表示", isOn: $draft.showRemainingTime)
                            Toggle("バイブレーション", isOn: $draft.hapticsEnabled)
                            Text("テロップに合わせて、ぽん。2.5秒以内に続くと、少し長くふわっと振動します。")
                                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                            if draft.hapticsEnabled {
                                Toggle("クリア・結果発表も振動", isOn: $draft.resultHapticsEnabled)
                                Button("振動を試す") { haptics.play(.success, enabled: true) }
                                    .buttonStyle(.bordered)
                            }
                            Text("机に置くときはオフに。初期設定はオフ、効果音はありません。")
                                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                        }.padding(.top, 16)
                    } label: { Text("詳細設定").font(TVTheme.font(15).weight(.bold)) }
                    Text(onStart == nil ? "変更を適用する範囲を選んでください。" : "設定を選んだら、参加者の同意画面へ進みます。")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                    Button(onStart == nil ? "今回だけ適用" : "今回だけで進む") { apply(save: false) }
                        .buttonStyle(PrimaryButtonStyle())
                    Button("次回以降も保存して\(onStart == nil ? "適用" : "進む")") { apply(save: true) }
                        .buttonStyle(.bordered)
                    Text("「今回だけ」は1回の収録が終わると元に戻ります。「保存」はアプリを閉じても残ります。")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                }.font(TVTheme.font(15)).tint(TVTheme.pink).padding(24)
            }
            .background(TVTheme.background).foregroundStyle(TVTheme.ink)
            .navigationTitle(isRecording ? "収録中の設定" : "収録オプション")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("キャンセル") { dismiss() } } }
            .onAppear {
                draft = preferences.current
                if isRecording { showingDetails = true }
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-SCREENSHOT_MODE") && ProcessInfo.processInfo.arguments.contains("-TELOPPER_OPTIONS_DETAILS") { showingDetails = true }
                #endif
            }
            .onChange(of: draft.resultHapticsEnabled) { _, enabled in if !enabled { haptics.stop() } }
            .onChange(of: draft.hapticsEnabled) { _, enabled in if !enabled { haptics.stop() } }
            .onDisappear { haptics.stop() }
        }
    }

    private func apply(save: Bool) {
        preferences.apply(draft, saveForFuture: save, reserveForNextSession: onStart == nil && !isRecording)
        haptics.stop()
        if let onStart { onStart() } else { dismiss() }
    }
}
