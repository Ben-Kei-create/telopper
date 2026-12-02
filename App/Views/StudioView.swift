import SwiftUI
import TelopperCore

struct StudioView: View {
    let style: ProgramStyle
    let isDemo: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var history: HistoryStore
    @StateObject private var controller = RecordingController()
    @State private var saved = false
    @State private var attemptedSave = false
    @State private var showingSavedSession = false

    var body: some View {
        Group {
            switch controller.state {
            case .finished:
                summary
            case .failed:
                failure
            default:
                liveStudio
            }
        }
        .background(TVTheme.background.ignoresSafeArea())
        .task {
            if isDemo { controller.startDemo(style: style) }
            else { controller.start(style: style) }
        }
        .onChange(of: controller.state) { _, state in
            if state == .finished { saveIfNeeded() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { controller.stop() }
        }
        .onDisappear { controller.stop() }
        .sheet(isPresented: $showingSavedSession) {
            if let session = controller.session {
                NavigationStack {
                    SessionDetailView(session: session)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("閉じる") { showingSavedSession = false }
                            }
                        }
                }
            }
        }
    }

    private var liveStudio: some View {
        GeometryReader { geometry in
            if geometry.size.height < 560 || dynamicTypeSize.isAccessibilitySize {
                // Short screens and accessibility text need one scrolling surface so
                // the end button remains reachable without squeezing the captions.
                ScrollView {
                    VStack(spacing: 0) {
                        recordingHeader
                        telopContent
                        recordingFooter
                    }
                    .frame(minHeight: geometry.size.height, alignment: .top)
                }
            } else {
                VStack(spacing: 0) {
                    recordingHeader
                    ScrollView { telopContent }
                        .frame(maxHeight: .infinity)
                    recordingFooter
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var recordingHeader: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                recordingBadge.fixedSize()
                Spacer(minLength: 8)
                elapsedTime.fixedSize()
            }
            VStack(alignment: .leading, spacing: 12) {
                recordingBadge
                elapsedTime
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
    }

    private var recordingBadge: some View {
        HStack(spacing: 8) {
            Circle().fill(isDemo ? TVTheme.cyan : .red).frame(width: 8, height: 8)
            Text(isDemo ? "デモ再生中" : (controller.state == .recording ? "テロッパー収録中" : "収録の準備中"))
                .font(TVTheme.font(12, relativeTo: .caption).weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(.white.opacity(0.06), in: Capsule())
    }

    private var elapsedTime: some View {
        Text(TVTheme.duration(controller.elapsed))
            .font(TVTheme.number(20, relativeTo: .title3).weight(.semibold))
            .accessibilityLabel("経過時間 \(Int(controller.elapsed))秒")
    }

    private var telopContent: some View {
        VStack(spacing: 20) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(style.title)
                        .font(TVTheme.font(11, relativeTo: .caption))
                        .foregroundStyle(TVTheme.accent(for: style))
                        .fixedSize()
                    Spacer(minLength: 8)
                    Text("辞書のことばを、すぐ解説")
                        .font(TVTheme.font(10, relativeTo: .caption2))
                        .foregroundStyle(TVTheme.secondary)
                        .fixedSize()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(style.title)
                        .font(TVTheme.font(11, relativeTo: .caption))
                        .foregroundStyle(TVTheme.accent(for: style))
                    Text("辞書のことばを、すぐ解説")
                        .font(TVTheme.font(10, relativeTo: .caption2))
                        .foregroundStyle(TVTheme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if controller.activeTelops.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: controller.state == .preparing ? "mic" : "waveform")
                        .font(.system(size: 48, weight: .light))
                        .foregroundStyle(TVTheme.accent(for: style))
                    Text(controller.state == .preparing ? "マイクの準備をしています" : "いつもの会話を、どうぞ。")
                        .font(TVTheme.font(19, relativeTo: .title3).weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("「サウナ」「コスパ」などの言葉を\n見つけると、解説が現れます。")
                        .font(TVTheme.font(13))
                        .foregroundStyle(TVTheme.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 56)
                .accessibilityElement(children: .combine)
            } else {
                ForEach(controller.activeTelops) { event in
                    telopCard(event)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8), value: controller.activeTelops.map(\.id))
    }

    private var recordingFooter: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("字幕")
                .font(TVTheme.font(10, relativeTo: .caption2))
                .foregroundStyle(TVTheme.secondary)
            Text(controller.liveCaption.isEmpty ? "声を待っています…" : String(controller.liveCaption.suffix(100)))
                .font(TVTheme.font(20, relativeTo: .title3).weight(.bold))
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                .accessibilityLabel(controller.liveCaption.isEmpty ? "声を待っています" : controller.liveCaption)
            Button { controller.stop() } label: {
                Label(isDemo ? "デモを終了" : "収録を終了", systemImage: "stop.fill")
            }
            .buttonStyle(PrimaryButtonStyle(color: .white))
            Text(isDemo ? "サンプル会話です。音声認識・履歴保存は行いません。" : "音声保存なし · 10分で自動終了 · 離れると終了")
                .font(TVTheme.font(10, relativeTo: .caption2))
                .foregroundStyle(TVTheme.secondary)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .background(TVTheme.panel)
    }

    private func telopCard(_ event: TelopEvent) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text(event.term)
                    .font(TVTheme.font(style == .variety ? 34 : 27, relativeTo: .title).weight(.black))
                    .foregroundStyle(TVTheme.accent(for: style))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Menu {
                    Button(role: .destructive) { controller.reportTelop(id: event.id) } label: {
                        Label("この解説を非表示にする", systemImage: "eye.slash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("\(event.term)の解説メニュー")
            }
            Text("※ \(event.explanation)")
                .font(TVTheme.font(18, relativeTo: .headline).weight(style == .variety ? .bold : .regular))
                .fixedSize(horizontal: false, vertical: true)
            Text(event.origin == .dictionary ? "辞書解説" : "AI解説")
                .font(TVTheme.font(10, relativeTo: .caption2))
                .foregroundStyle(TVTheme.secondary)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: style == .variety ? 12 : 20))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(TVTheme.accent(for: style))
                .frame(width: style == .variety ? 6 : 3)
                .padding(.vertical, 16)
        }
    }

    private var summary: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Label(isDemo ? "デモ、おつかれさまでした。" : "収録、おつかれさまでした。", systemImage: "checkmark.circle")
                    .font(TVTheme.font(14)).foregroundStyle(TVTheme.lime)
                Text("いい会話に、\nいいテロップを。")
                    .font(TVTheme.font(32, relativeTo: .largeTitle).weight(.black))
                TVPanel {
                    HStack(spacing: 30) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("収録時間").font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
                            Text(TVTheme.duration(controller.elapsed)).font(TVTheme.number(30, relativeTo: .title))
                        }
                        VStack(alignment: .leading, spacing: 8) {
                            Text("テロップ").font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
                            Text("\(controller.telopCount) 枚").font(TVTheme.font(30, relativeTo: .title))
                        }
                    }
                }
                if isDemo {
                    Text("今回はサンプル会話です。ホームの「収録スタート」から、実際の会話で試せます。デモは履歴に残りません。")
                        .font(TVTheme.font(14)).foregroundStyle(TVTheme.secondary)
                } else if let session = controller.session {
                    Text(saved ? "字幕とテロップを端末内の履歴に保存しました。" : "履歴をまだ保存できていません。この画面を閉じる前に再試行してください。")
                        .font(TVTheme.font(14)).foregroundStyle(saved ? TVTheme.secondary : .orange)
                    if saved {
                        Button("今回の字幕とテロップを見る") {
                            showingSavedSession = true
                        }
                        .font(TVTheme.font(15))
                        .frame(maxWidth: .infinity, minHeight: 50)
                    } else {
                        Button("保存を再試行") { saved = history.save(session) }
                            .buttonStyle(PrimaryButtonStyle())
                        if let error = history.errorMessage {
                            Text(error).font(TVTheme.font(12)).foregroundStyle(.orange)
                        }
                    }
                }
                Button("ホームに戻る") { dismiss() }
                    .buttonStyle(PrimaryButtonStyle())
                Text("クリップ書き出し・パワーワードは、今後の対応予定です。")
                    .font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
            }
            .padding(24)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
    }

    private var failure: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Image(systemName: "mic.slash").font(.largeTitle).foregroundStyle(TVTheme.lime)
                Text("収録を続けられませんでした")
                    .font(TVTheme.font(25, relativeTo: .title).weight(.bold))
                Text(controller.errorMessage ?? "マイクと音声認識の設定を確認してください。")
                    .font(TVTheme.font(15))
                if controller.session != nil {
                    Text(saved ? "ここまでの字幕を履歴に保存しました。" : "ここまでの字幕を保存できます。")
                        .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                    if !saved, let session = controller.session {
                        Button("ここまでの字幕を保存") { saved = history.save(session) }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                }
                Link("端末の設定を開く", destination: URL(string: "app-settings:")!)
                    .font(TVTheme.font(15))
                Button("ホームに戻る") { dismiss() }.buttonStyle(PrimaryButtonStyle())
                Text("マイク不要のデモは、ホームから試せます。")
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
            }
            .padding(24).frame(maxWidth: 640).frame(maxWidth: .infinity)
        }
    }

    private func saveIfNeeded() {
        guard !attemptedSave, !isDemo, let session = controller.session else { return }
        attemptedSave = true
        saved = history.save(session)
    }
}
