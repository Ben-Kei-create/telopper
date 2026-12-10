import SwiftUI
import TelopperCore

struct VoiceTutorialProgress {
    static let sample = "週末はサウナで整うのが楽しみ。"
    static let targetIDs: Set<String> = ["サウナ", "整う"]
    static var catalog: GlossaryCatalog {
        GlossaryCatalog(terms: GlossaryCatalog.defaultTerms.filter { targetIDs.contains($0.id) })
    }
    private(set) var cards: [TelopEvent] = []
    var isComplete: Bool { Self.targetIDs.isSubset(of: Set(cards.map(\.term))) }
    mutating func receive(_ events: [TelopEvent]) {
        for event in events where Self.targetIDs.contains(event.term) && !cards.contains(where: { $0.term == event.term }) {
            cards.append(event)
        }
    }
}

struct VoiceTutorialView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var preferences: RecordingPreferences
    @EnvironmentObject private var haptics: TelopHaptics
    @AppStorage("voiceTutorialCompleted") private var completed = false
    @StateObject private var controller = RecordingController()
    @State private var progress = VoiceTutorialProgress()
    @State private var sequence = TelopHapticSequence()
    @State private var showingOptions = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text(progress.isComplete ? "声が、テロップになった！" : "この一文を、読んでみて。")
                        .font(TVTheme.displayFont(26, relativeTo: .title))
                    Text("音声は端末内で認識します。この練習は履歴・図鑑に残らず、音声も保存しません。周りの方にも声を拾うことを伝えてください。")
                        .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                    TVPanel {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("読む文章").font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                            Text(VoiceTutorialProgress.sample).font(TVTheme.displayFont(23, relativeTo: .title2))
                                .fixedSize(horizontal: false, vertical: true)
                            HStack {
                                ForEach(["サウナ", "整う"], id: \.self) { term in
                                    Label(term, systemImage: progress.cards.contains { $0.term == term } ? "checkmark.circle.fill" : "circle.dashed")
                                        .font(TVTheme.font(14).weight(.bold))
                                }
                            }.foregroundStyle(TVTheme.cyan)
                        }
                    }
                    if !controller.liveCaption.isEmpty {
                        Text(controller.liveCaption).font(TVTheme.displayFont(20, relativeTo: .headline))
                            .accessibilityLabel("聞き取った字幕、\(controller.liveCaption)")
                    }
                    ForEach(progress.cards) { card in
                        VStack(alignment: .leading, spacing: 8) {
                            Text("※ \(card.term)").font(TVTheme.displayFont(23, relativeTo: .title2))
                            Text(card.explanation).font(TVTheme.font(15))
                        }
                        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                        .background(TVTheme.lime, in: RoundedRectangle(cornerRadius: 18))
                    }
                    if progress.isComplete {
                        Label("2つのことばを確認できました", systemImage: "checkmark.seal.fill")
                            .font(TVTheme.font(16).weight(.bold)).foregroundStyle(TVTheme.cyan)
                        Button("確認できた・ホームへ") { completed = true; dismiss() }
                            .buttonStyle(PrimaryButtonStyle())
                    } else if controller.state == .recording || controller.state == .preparing {
                        Text(controller.state == .preparing ? "マイクを準備しています…" : "聞いています。ゆっくり、はっきり読んでください。")
                            .font(TVTheme.font(14))
                        Button("いったん止める") { controller.stop(); haptics.stop() }
                            .buttonStyle(.bordered)
                    } else {
                        if let error = controller.errorMessage {
                            Text(error).font(TVTheme.font(14)).foregroundStyle(TVTheme.pink)
                            Link("iPhoneの設定を開く", destination: URL(string: "app-settings:")!)
                        } else if controller.state == .finished {
                            Text("読み取れなかったら、静かな場所で短く区切って試してください。練習は60秒で止まります。")
                                .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                        }
                        Button(controller.state == .idle ? "マイクをオンにして試す" : "もう一度試す") { start() }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                    Button("詳細設定・バイブレーション") {
                        controller.stop(); haptics.stop(); showingOptions = true
                    }.font(TVTheme.font(14))
                    Text(preferences.current.hapticsEnabled ? "バイブレーション：オン" : "バイブレーション：オフ（詳細設定で変更できます）")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                }.padding(24)
            }
            .background(PopBackdrop()).foregroundStyle(TVTheme.ink)
            .navigationTitle("声でテロップを試す").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("あとで") { dismiss() } } }
            .sheet(isPresented: $showingOptions) { RecordingOptionsView(isRecording: true) }
            .onChange(of: controller.activeTelops) { _, events in
                guard scenePhase == .active, !progress.isComplete else { return }
                let cue = sequence.receive(ids: events.map(\.id), at: controller.elapsed, enabled: preferences.current.hapticsEnabled)
                progress.receive(events)
                if progress.isComplete {
                    controller.stop()
                    haptics.play(preferences.current.resultVibration ? .success : (cue ?? .word), enabled: preferences.current.hapticsEnabled)
                } else if let cue {
                    haptics.play(cue, enabled: preferences.current.hapticsEnabled)
                }
            }
            .onChange(of: controller.elapsed) { _, elapsed in if elapsed >= 60 { controller.stop() } }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { haptics.stop() }
                if phase == .background { controller.stop() }
            }
            .onDisappear { controller.stop(); haptics.stop() }
        }
    }

    private func start() {
        progress = VoiceTutorialProgress()
        sequence = TelopHapticSequence()
        controller.start(style: .variety, hapticsEnabled: preferences.current.hapticsEnabled,
                         catalog: VoiceTutorialProgress.catalog) { _ in false }
    }
}
