import SwiftUI
import TelopperCore
import UIKit

struct StudioView: View {
    let style: ProgramStyle
    let isDemo: Bool
    var recoveredDraft: RecordingDraft? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var preferences: RecordingPreferences
    @EnvironmentObject private var haptics: TelopHaptics
    @State private var hapticSequence = TelopHapticSequence()
    private var telopHapticsEnabled: Bool { preferences.current.hapticsEnabled }
    private var resultHapticsEnabled: Bool { preferences.current.resultVibration }
    private var showRemainingTime: Bool { preferences.current.showRemainingTime }
    private var includeKnownWords: Bool { preferences.current.includeKnownWords }
    private var challengeEnabled: Bool { preferences.current.challengeEnabled }
    @StateObject private var controller = RecordingController()
    @StateObject private var brightness = ScreenBrightnessController()
    @State private var confirmingDiscard = false
    @State private var reviewPage: ReviewPage?
    @State private var showingOptions = false
    @State private var showingBrightness = false
    @State private var toast: TVToast?
    @State private var captionLines = 3
    @GestureState private var draggedCaptionLines = 0
    @ScaledMetric(relativeTo: .title2) private var captionDragStep: CGFloat = 36

    private var saved: Bool { controller.saved }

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
        .foregroundStyle(TVTheme.ink)
        .background(TVTheme.background.ignoresSafeArea())
        .testAdBar()
        .task {
            if let recoveredDraft {
                controller.restore(recoveredDraft) { [history] session in history.finishRecording(session) }
            } else if isDemo {
                #if DEBUG
                controller.startDemo(style: style, challengeEnabled: ProcessInfo.processInfo.arguments.contains("-TELOPPER_CHALLENGE_DEMO") || ProcessInfo.processInfo.arguments.contains("-TELOPPER_CHALLENGE_ROUND"))
                #else
                controller.startDemo(style: style)
                #endif
            } else {
                controller.start(style: style, hapticsEnabled: telopHapticsEnabled || (challengeEnabled && resultHapticsEnabled),
                    includeKnownWords: includeKnownWords,
                    knownTerms: Set(history.encyclopedia.entries.filter(\.isUsed).map(\.id)),
                    challengeEnabled: challengeEnabled,
                    persistDraft: { [history] draft in history.saveDraft(draft) }) { [history] session in
                    history.finishRecording(session)
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { brightness.restore(); haptics.stop() }
            if phase == .active, controller.state == .recording { brightness.begin() }
        }
        .onChange(of: preferences.current) { _, settings in
            controller.updateHapticsEnabled(settings.hapticsEnabled)
            _ = hapticSequence.receive(ids: controller.activeTelops.map(\.id), at: controller.elapsed, enabled: false)
            if !settings.hapticsEnabled { haptics.stop() }
        }
        .onChange(of: controller.challenge?.isComplete) { previous, complete in
            guard complete == true, previous != true, resultHapticsEnabled,
                  !isDemo, scenePhase == .active, controller.state == .recording else { return }
            haptics.play(.success, enabled: resultHapticsEnabled)
        }
        .onChange(of: controller.state) { _, state in
            if state == .recording, scenePhase == .active { brightness.begin() }
            if state == .finished || state == .failed { showingOptions = false; brightness.restore() }
        }
        .onChange(of: saved) { _, didSave in
            guard didSave, !isDemo else { return }
            toast = TVToast(message: recoveredDraft == nil ? "履歴に保存しました" : "前回の収録を復元しました")
        }
        .onChange(of: controller.activeTelops.map(\.id)) { _, current in
            let enabled = telopHapticsEnabled && !isDemo && !showingOptions && scenePhase == .active && controller.state == .recording
            if let cue = hapticSequence.receive(ids: current, at: controller.elapsed, enabled: enabled),
               controller.challenge?.isComplete != true {
                haptics.play(cue, enabled: enabled)
            }
        }
        .onDisappear { controller.stop(); brightness.restore(); haptics.stop() }
        .tvToast($toast)
        .sheet(isPresented: $showingOptions) { RecordingOptionsView(isRecording: true) }
        .alert("保存せずに戻りますか？", isPresented: $confirmingDiscard) {
            Button("保存を再試行") { controller.retrySave() }
            Button("保存せずに戻る", role: .destructive) { history.discardDraft(); dismiss() }
            Button("キャンセル", role: .cancel) { }
        } message: {
            Text("今回の字幕とテロップはまだ保存できていません。戻ると、この会話の記録は失われます。")
        }
        .sheet(item: $reviewPage) { page in
            if let session = controller.session {
                NavigationStack {
                    Group {
                        switch page {
                        case .session: SessionDetailView(session: session)
                        case .words: WordEncyclopediaView(session: session, knownTermsAtStart: controller.knownTermsAtStart)
                        case .scenes: ConversationSceneEncyclopediaView()
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("閉じる") { reviewPage = nil }
                        }
                    }
                }
            }
        }
    }

    private var liveStudio: some View {
        GeometryReader { geometry in
            let compactHeight: CGFloat = controller.challenge == nil ? 600 : 680
            if geometry.size.height < compactHeight || dynamicTypeSize > .large {
                // Short screens and accessibility text share one scrolling surface,
                // so captions and the end control remain reachable.
                ScrollView {
                    VStack(spacing: 0) {
                        recordingHeader
                        telopContent
                        recordingFooter(showEndControl: false)
                    }
                    .frame(minHeight: geometry.size.height, alignment: .top)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    recordingEndControls
                        .padding(.horizontal, 22).padding(.vertical, 10)
                        .background(TVTheme.panel)
                }
            } else {
                VStack(spacing: 0) {
                    recordingHeader
                    ScrollView { telopContent }
                        .frame(maxHeight: .infinity)
                    recordingFooter()
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var recordingHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image("HomeWordmark")
                .resizable().scaledToFit()
                .frame(maxWidth: 182, maxHeight: 48)
                .padding(.horizontal, 48)
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityLabel("テロッパー")
                .accessibilityAddTraits(.isHeader)
                .overlay(alignment: .trailing) {
                    Button { showingOptions = true } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 20, weight: .bold))
                            .frame(width: 48, height: 48)
                            .tvGlass(in: Circle(), interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("収録オプションを開く")
                }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    recordingBadge.fixedSize()
                    Spacer(minLength: 0)
                    elapsedTime.fixedSize()
                }
                VStack(alignment: .leading, spacing: 10) {
                    recordingBadge
                    elapsedTime
                }
            }
            if let challenge = controller.challenge { challengePrompt(challenge) }
        }
        .padding(.horizontal, 22)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    private var recordingBadge: some View {
        TVGlassBadge(
            title: isDemo ? "サンプル会話" : (controller.state == .recording ? "収録中" : "収録の準備中"),
            symbol: "circle.fill",
            accent: isDemo ? TVTheme.cyan : TVTheme.pink
        )
    }

    private var elapsedTime: some View {
        HStack(spacing: 8) {
            if showRemainingTime {
                Text("残り \(TVTheme.duration(Double(controller.remainingSeconds)))")
                    .font(TVTheme.number(16, relativeTo: .headline).weight(.bold))
            }
            Button { preferences.current.showRemainingTime.toggle() } label: {
                Image(systemName: showRemainingTime ? "eye.slash" : "timer")
                    .font(.system(size: 18, weight: .bold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(showRemainingTime ? "残り時間を非表示にする" : "残り時間を表示する")
        }
        .padding(.leading, showRemainingTime ? 12 : 0)
        .tvGlass(in: Capsule())
    }

    private var telopContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            if controller.activeTelops.isEmpty {
                VoiceWaveform(isLive: !isDemo && controller.state == .recording && scenePhase == .active) {
                    controller.waveformLevels
                }
                .padding(.vertical, 20)
            } else {
                ForEach(Array(controller.activeTelops.enumerated()), id: \.element.id) { index, event in
                    Group {
                        if index == 0 { telopCard(event) }
                        else { compactTelop(event) }
                    }
                    .overlay(alignment: .topLeading) {
                        if !reduceMotion { TelopSparkle() }
                    }
                    .transition(reduceMotion ? .identity : .scale(scale: 0.94, anchor: .top).combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 24)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.64), value: controller.activeTelops.map(\.id))
    }

    private func challengePrompt(_ challenge: WordChallenge) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(challenge.isBetweenRounds ? "3語クリア！" : "お題のことば")
                if challenge.isBetweenRounds && !dynamicTypeSize.isAccessibilitySize {
                    TVIllustration("challenge_clear").frame(width: 76, height: 30)
                }
                Spacer(minLength: 8)
                Text("\(challenge.completed.count) / \(challenge.isBetweenRounds ? challenge.completed.count : challenge.roundGoal)語")
            }
            .font(TVTheme.font(12).weight(.bold))
            if let word = challenge.current {
                HStack(alignment: .center) {
                    Text(word.term)
                        .font(TVTheme.displayFont(25, relativeTo: .title2))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Button("パス") { controller.passChallengeWord() }
                        .font(TVTheme.font(13).weight(.bold))
                        .frame(minWidth: 60, minHeight: 44)
                        .background(TVTheme.panel, in: Capsule())
                        .accessibilityLabel("お題の\(word.term)をパス")
                }
            } else if challenge.isBetweenRounds {
                Button("次の\(min(3, challenge.targets.count - challenge.completed.count))語に挑戦") { controller.continueChallengeRound() }
                    .font(TVTheme.font(15).weight(.bold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(TVTheme.panel, in: Capsule())
            } else {
                Text(challenge.isComplete ? "お題をすべてクリア！" : "未登場のことばはありません")
                    .font(TVTheme.displayFont(18, relativeTo: .headline))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(TVTheme.lime, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(TVTheme.ink, lineWidth: 2))
        .accessibilityElement(children: .contain)
    }

    private var visibleCaptionLines: Int {
        min(6, max(2, captionLines + draggedCaptionLines))
    }

    private var captionDragHandle: some View {
        Capsule()
            .fill(.white.opacity(0.65))
            .frame(width: 38, height: 5)
            .frame(width: 88, height: 44)
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 6, coordinateSpace: .global)
                    .updating($draggedCaptionLines) { value, change, _ in
                        change = Int((-value.translation.height / captionDragStep).rounded())
                    }
                    .onEnded { value in
                        let change = Int((-value.translation.height / captionDragStep).rounded())
                        captionLines = min(6, max(2, captionLines + change))
                    }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("字幕の高さ")
            .accessibilityValue("\(visibleCaptionLines)行")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: captionLines = min(6, captionLines + 1)
                case .decrement: captionLines = max(2, captionLines - 1)
                @unknown default: break
                }
            }
    }

    private func recordingFooter(showEndControl: Bool = true) -> some View {
        VStack(spacing: 10) {
            if showingBrightness {
                HStack(spacing: 12) {
                    Image(systemName: "sun.min.fill").accessibilityHidden(true)
                    Slider(value: Binding(get: { brightness.value }, set: { brightness.set($0) }), in: 0...1)
                        .tint(TVTheme.pink)
                        .accessibilityLabel("画面の明るさ")
                        .accessibilityValue("\(Int(brightness.value * 100))パーセント")
                    Image(systemName: "sun.max.fill").accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .disabled(controller.state != .recording)
            }
            VStack(alignment: .leading, spacing: 0) {
                captionDragHandle
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .trailing) {
                        Button { showingBrightness.toggle() } label: {
                            Image(systemName: "sun.max.fill").frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(showingBrightness ? "明るさのつまみを閉じる" : "明るさのつまみを表示")
                    }
                LiveCaptionText(caption: controller.liveCaption, lineCount: visibleCaptionLines,
                                highlightedTerms: controller.activeTelops.map(\.term))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
            .background(TVTheme.ink, in: RoundedRectangle(cornerRadius: 18))

            if showEndControl { recordingEndControls }

        }
        .padding(.horizontal, 22)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .background(TVTheme.panel.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(TVTheme.ink).frame(height: 3) }
    }

    private var recordingEndControls: some View {
        Button { controller.stop() } label: {
            Label(isDemo ? "デモを終了" : "収録を終了", systemImage: "stop.fill")
                .font(TVTheme.font(19, relativeTo: .headline).weight(.black))
                .frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(.white)
                .background(TVTheme.pink, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(TVTheme.ink, lineWidth: 3))
                .background(RoundedRectangle(cornerRadius: 16).fill(TVTheme.ink).offset(x: 3, y: 4))
                .padding(.bottom, 4)
        }
        .buttonStyle(.plain)
    }

    private func compactTelop(_ event: TelopEvent) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Text("※").font(TVTheme.displayFont(20)).foregroundStyle(TVTheme.ink)
            Text(event.term + " · " + event.explanation)
                .font(TVTheme.font(13).weight(.bold))
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            Spacer(minLength: 0)
            Menu {
                Button("この解説を非表示にする", role: .destructive) { controller.reportTelop(id: event.id) }
            } label: {
                Image(systemName: "ellipsis").frame(width: 44, height: 44)
            }
            .accessibilityLabel("\(event.term)の解説メニュー")
        }
        .padding(.leading, 12).padding(.trailing, 4)
        .background(TVTheme.lime, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(TVTheme.ink, lineWidth: 2))
    }

    private func telopCard(_ event: TelopEvent) -> some View {
        let headerColor = controller.activeTelops.first?.id == event.id ? TVTheme.lime : TVTheme.pink
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                Text("※")
                    .font(TVTheme.font(21, relativeTo: .title2).weight(.black))
                Text(event.term)
                    .font(TVTheme.displayFont(style == .variety ? 31 : 27, relativeTo: .title))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Menu {
                    Button(role: .destructive) { controller.reportTelop(id: event.id) } label: {
                        Label("この解説を非表示にする", systemImage: "eye.slash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.headline.weight(.black))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("\(event.term)の解説メニュー")
            }
            .padding(.leading, 16)
            .padding(.trailing, 8)
            .padding(.vertical, 7)
            .background(headerColor)
            .foregroundStyle(controller.activeTelops.first?.id == event.id ? TVTheme.ink : .white)
            Rectangle().fill(TVTheme.ink).frame(height: 3)
            VStack(alignment: .leading, spacing: 10) {
                Text(event.explanation)
                    .font(TVTheme.font(18, relativeTo: .headline).weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)

            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TVTheme.panel)
        }
        .foregroundStyle(TVTheme.ink)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(TVTheme.ink, lineWidth: 3))
        .background(RoundedRectangle(cornerRadius: 18).fill(TVTheme.ink).offset(x: 5, y: 5))
        .padding(.trailing, 5)
        .padding(.bottom, 5)
    }

    private var summary: some View {
        ScrollView {
            Group {
                VStack(alignment: .leading, spacing: 24) {
                    if isDemo {
                        Label("デモ終了", systemImage: "checkmark.circle.fill")
                            .font(TVTheme.font(14).weight(.bold))
                        TVPanel {
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 30) { summaryStatistics }
                                VStack(alignment: .leading, spacing: 22) { summaryStatistics }
                            }
                        }
                        Text("デモは履歴に残りません。")
                            .font(TVTheme.font(14)).foregroundStyle(TVTheme.secondary)
                    } else if let session = controller.session {
                        if recoveredDraft != nil {
                            Text("前回の収録を復元")
                                .font(TVTheme.font(13).weight(.bold)).foregroundStyle(TVTheme.secondary)
                        }
                        RecordingResultsView(session: session, knownTerms: controller.knownTermsAtStart,
                                             isSaved: saved, challenge: controller.challengeProgress)
                            .id(session.id)
                        if saved {
                            TVPanel {
                                VStack(alignment: .leading, spacing: 14) {
                                    Label("出てきたことば \(WordEncyclopedia.usedTerms(in: session).count)語", systemImage: "book.closed.fill")
                                        .font(TVTheme.font(17, relativeTo: .headline).weight(.black))
                                    Button("今回のことばを見る") {
                                        reviewPage = .words
                                    }
                                    .buttonStyle(PrimaryButtonStyle())
                                }
                            }
                            Button {
                                reviewPage = .scenes
                            } label: {
                                Label("会話図鑑を見る", systemImage: "sparkles")
                                    .font(TVTheme.font(15).weight(.bold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            Button("今回の字幕とテロップを見る") {
                                reviewPage = .session
                            }
                            .font(TVTheme.font(15).weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .contentShape(Rectangle())
                        } else {
                            Text("履歴を保存できませんでした。")
                                .font(TVTheme.font(14))
                            Button("保存を再試行") { controller.retrySave() }
                                .buttonStyle(PrimaryButtonStyle())
                            if let error = history.errorMessage {
                                Text(error).font(TVTheme.font(12)).foregroundStyle(TVTheme.ink)
                            }
                        }
                    }
                    Button("ホームに戻る") { returnHome() }
                        .buttonStyle(PrimaryButtonStyle(color: TVTheme.pink, textColor: .white))
                }
                .padding(24)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var summaryStatistics: some View {
        if let challenge = controller.challenge {
            VStack(alignment: .leading, spacing: 8) {
                Text("チャレンジ").font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
                Text("\(challenge.completed.count) / \(challenge.targets.count)語")
                    .font(TVTheme.font(25, relativeTo: .title2).weight(.black))
            }
        }
        VStack(alignment: .leading, spacing: 8) {
            Text("収録時間").font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
            Text(TVTheme.duration(controller.elapsed)).font(TVTheme.number(30, relativeTo: .title).weight(.bold))
        }
        VStack(alignment: .leading, spacing: 8) {
            Text("テロップ").font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
            Text("\(controller.telopCount) 枚").font(TVTheme.font(30, relativeTo: .title).weight(.black))
        }
    }

    private var failure: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Image(systemName: "mic.slash").font(.largeTitle).foregroundStyle(TVTheme.ink)
                Text("収録を続けられませんでした")
                    .font(TVTheme.displayFont(25, relativeTo: .title))
                Text(controller.errorMessage ?? "マイクと音声認識の設定を確認してください。")
                    .font(TVTheme.font(15))
                if controller.session != nil {
                    Text(saved ? "ここまでの字幕を履歴に保存しました。" : "ここまでの字幕をまだ保存できていません。")
                        .font(TVTheme.font(13)).foregroundStyle(TVTheme.secondary)
                    if !saved {
                        Button("保存を再試行") { controller.retrySave() }
                            .buttonStyle(PrimaryButtonStyle())
                        if let error = history.errorMessage {
                            Text(error).font(TVTheme.font(12)).foregroundStyle(TVTheme.ink)
                        }
                    }
                }
                Link("端末の設定を開く", destination: URL(string: "app-settings:")!)
                    .font(TVTheme.font(15).weight(.bold))
                Button("ホームに戻る") { returnHome() }.buttonStyle(PrimaryButtonStyle(color: TVTheme.pink, textColor: .white))
            }
            .padding(24).frame(maxWidth: 640).frame(maxWidth: .infinity)
        }
    }

    private enum ReviewPage: String, Identifiable {
        case session, words, scenes
        var id: String { rawValue }
    }

    private func returnHome() {
        if controller.session != nil && !saved { confirmingDiscard = true }
        else { dismiss() }
    }
}

private struct VoiceWaveform: View {
    let isLive: Bool
    let readLevels: () -> [Float]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 0.15 : 1.0 / 24, paused: !isLive)) { _ in
            let levels = readLevels()
            Canvas { context, size in
                let spacing = size.width / CGFloat(max(1, levels.count))
                let barWidth = min(5, spacing * 0.56)
                for (index, level) in levels.enumerated() {
                    let height = max(barWidth, CGFloat(level) * size.height)
                    let rect = CGRect(x: (CGFloat(index) + 0.5) * spacing - barWidth / 2,
                                      y: (size.height - height) / 2, width: barWidth, height: height)
                    let color = level > 0.04 ? TVTheme.pink : TVTheme.ink.opacity(0.22)
                    context.fill(Path(roundedRect: rect, cornerRadius: barWidth / 2), with: .color(color))
                }
            }
        }
        .frame(maxWidth: 420)
        .frame(height: 90)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

private struct LiveCaptionText: View {
    let caption: String
    let lineCount: Int
    var highlightedTerms: [String] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealedCaption = ""

    var body: some View {
        let visible = reduceMotion ? caption : revealedCaption
        Text(markedCaption(visible.isEmpty ? " " : visible))
            .font(TVTheme.displayFont(26, relativeTo: .title2))
            .lineLimit(lineCount, reservesSpace: true)
            .truncationMode(.head)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(caption.isEmpty ? "字幕はまだありません" : caption)
            .task(id: reduceMotion ? nil : caption) {
                await reveal(caption, immediately: reduceMotion)
            }
    }

    private func markedCaption(_ text: String) -> AttributedString {
        var result = AttributedString(text)
        for term in highlightedTerms {
            if let range = result.range(of: term) {
                result[range].foregroundColor = TVTheme.lime
            }
        }
        return result
    }

    @MainActor
    private func reveal(_ target: String, immediately: Bool) async {
        guard !Task.isCancelled else { return }
        // Apply recognizer corrections immediately instead of replaying earlier text.
        guard !immediately, target.hasPrefix(revealedCaption) else {
            revealedCaption = target
            return
        }

        var remaining = target.dropFirst(revealedCaption.count)
        // Show the first characters now and finish in at most three short pauses.
        let chunkSize = max(1, (remaining.count + 3) / 4)
        while !remaining.isEmpty {
            let chunk = remaining.prefix(chunkSize)
            revealedCaption.append(contentsOf: chunk)
            remaining = remaining.dropFirst(chunk.count)
            guard !remaining.isEmpty else { break }
            do {
                try await Task.sleep(for: .milliseconds(24))
                try Task.checkCancellation()
            } catch {
                return
            }
        }
    }
}

private struct TelopSparkle: View {
    @State private var hasFaded = false

    var body: some View {
        Text("※")
            .font(TVTheme.displayFont(23))
            .foregroundStyle(TVTheme.lime)
            .padding(6)
            .background(TVTheme.ink, in: Circle())
            .rotationEffect(.degrees(hasFaded ? 12 : -12))
            .scaleEffect(hasFaded ? 1.15 : 0.85)
            .offset(x: 14, y: hasFaded ? -24 : -12)
            .opacity(hasFaded ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                do {
                    try await Task.sleep(for: .milliseconds(140))
                } catch {
                    return
                }
                withAnimation(.easeOut(duration: 0.28)) {
                    hasFaded = true
                }
            }
    }
}
