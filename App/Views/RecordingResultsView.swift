import SwiftUI
import TelopperCore
import UIKit

struct RecordingResultsView: View {
    let session: RecordingSession
    let results: RecordingResults
    let isSaved: Bool
    var challenge: RecordingChallengeProgress?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealStage = 1
    @EnvironmentObject private var preferences: RecordingPreferences
    @EnvironmentObject private var haptics: TelopHaptics
    private var resultHapticsEnabled: Bool { preferences.current.resultVibration }
    @Environment(\.scenePhase) private var scenePhase

    init(session: RecordingSession, knownTerms: Set<String>, isSaved: Bool, challenge: RecordingChallengeProgress? = nil) {
        self.session = session
        results = RecordingResults(session: session, knownTerms: knownTerms)
        self.isSaved = isSaved
        self.challenge = challenge
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("結果発表！")
                .font(TVTheme.displayFont(30, relativeTo: .largeTitle))
            if revealStage >= 1 {
                ConversationSummaryCard(session: session, showsReveal: true)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            }
            if revealStage >= 2 {
                statistics
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            }
            if revealStage >= 3 {
                VocabularyGrowthView(results: results, isSaved: isSaved, challengeCleared: challenge?.isComplete == true)
                    .transition(.opacity)
            }
        }
        .task(id: reduceMotion) {
            if reduceMotion || UIAccessibility.isVoiceOverRunning {
                revealStage = 3
                return
            }
            do {
                for stage in 1...3 where stage > revealStage {
                    if stage > 1 { try await Task.sleep(for: .milliseconds(stage == 2 ? 350 : 650)) }
                    try Task.checkCancellation()
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) { revealStage = stage }
                }
            } catch { }
        }
        .onDisappear { haptics.stop() }
        .onChange(of: preferences.current.resultVibration) { _, enabled in if !enabled { haptics.stop() } }
        .onChange(of: scenePhase) { _, phase in if phase != .active { haptics.stop() } }
        .onChange(of: revealStage) { _, stage in
            if resultHapticsEnabled, scenePhase == .active, !reduceMotion,
               !UIAccessibility.isVoiceOverRunning, stage == 2 {
                haptics.play(.word, enabled: resultHapticsEnabled)
            }

        }
    }

    private var statistics: some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 16) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 24) { wordCounts }
                    VStack(alignment: .leading, spacing: 16) { wordCounts }
                }
                if !results.newWords.isEmpty {
                    Text(results.newWords.map(\.term).joined(separator: "・"))
                        .font(TVTheme.font(14).weight(.bold))
                        .foregroundStyle(TVTheme.pink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let challenge {
                    Label("チャレンジ \(challenge.completed) / \(challenge.total)語", systemImage: "flag.fill")
                        .font(TVTheme.font(14).weight(.bold))
                }
            }
        }
    }

    @ViewBuilder private var wordCounts: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("テロップ").font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
            Text("\(results.telopCount)枚").font(TVTheme.displayFont(32, relativeTo: .largeTitle))
        }
        VStack(alignment: .leading, spacing: 6) {
            Text(isSaved ? "図鑑に追加" : "図鑑に追加予定")
                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
            Text("\(results.newWords.count)語")
                .font(TVTheme.displayFont(32, relativeTo: .largeTitle)).foregroundStyle(TVTheme.pink)
        }
    }
}

private struct VocabularyGrowthView: View {
    let results: RecordingResults
    let isSaved: Bool
    let challengeCleared: Bool
    @EnvironmentObject private var preferences: RecordingPreferences
    @EnvironmentObject private var haptics: TelopHaptics
    private var resultHapticsEnabled: Bool { preferences.current.resultVibration }
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double
    @State private var advanced = false
    @State private var celebrated = false
    @State private var showBurst = false

    private var stamp: VocabularyStamp { advanced ? results.afterStamp : results.beforeStamp }

    init(results: RecordingResults, isSaved: Bool, challengeCleared: Bool) {
        self.results = results
        self.isSaved = isSaved
        self.challengeCleared = challengeCleared
        _progress = State(initialValue: results.beforeFraction)
    }

    var body: some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 14) {
                if isSaved {
                    Label(challengeCleared ? "チャレンジクリア！" : "収録クリア！", systemImage: "checkmark.seal.fill")
                        .font(TVTheme.displayFont(21, relativeTo: .title2))
                        .foregroundStyle(TVTheme.pink)
                }
                Label("語彙力レベル", systemImage: "seal.fill")
                    .font(TVTheme.displayFont(17, relativeTo: .headline))
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Lv.\(advanced ? results.afterLevel : results.beforeLevel)")
                            .font(TVTheme.number(32, relativeTo: .largeTitle).weight(.black))
                            .contentTransition(.numericText())
                        Text(stamp.title)
                            .font(TVTheme.font(14).weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    TVIllustration(stamp.illustrationName).frame(width: 80, height: 80)
                }
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(TVTheme.ink.opacity(0.1))
                        Capsule().fill(TVTheme.pink)
                            .frame(width: geometry.size.width * progress)
                    }
                }
                .frame(height: 18)
                .accessibilityLabel("ことば図鑑の達成率")
                .accessibilityValue("\(advanced ? results.afterPercentage : results.beforePercentage)パーセント")
                Text("集めたことば \(results.beforeCount) → \(advanced ? results.afterCount : results.beforeCount)語")
                    .font(TVTheme.font(13)).contentTransition(.numericText())
                ForEach([3, 10, 30, 50].filter { results.beforeCount < $0 && results.afterCount >= $0 }, id: \.self) { goal in
                    Text("\(goal)語コレクション達成！")
                        .font(TVTheme.font(14).weight(.bold))
                        .padding(8).background(TVTheme.lime, in: Capsule())
                }
                if let goal = [3, 10, 30, 50].first(where: { $0 > results.afterCount }) {
                    Text("\(goal)語コレクションまで、あと\(goal - results.afterCount)語")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                }
                if advanced && results.afterLevel > results.beforeLevel {
                    Text("LEVEL UP!").font(TVTheme.number(18, relativeTo: .headline).weight(.black))
                        .foregroundStyle(TVTheme.pink)
                }
            }
        }
        .overlay(alignment: .top) {
            if showBurst && !reduceMotion && !UIAccessibility.isVoiceOverRunning {
                CelebrationBurst()
            }
        }
        .task(id: isSaved) {
            guard isSaved, !celebrated else { return }
            do {
                if !reduceMotion && !UIAccessibility.isVoiceOverRunning {
                    try await Task.sleep(for: .milliseconds(850))
                }
                try Task.checkCancellation()
                guard scenePhase == .active else { return }
                celebrated = true
                showBurst = true
                if resultHapticsEnabled {
                    haptics.play(.success, enabled: resultHapticsEnabled)
                }
            } catch { }
        }
        .onAppear { grow() }
        .onChange(of: isSaved) { _, _ in grow() }
        .onChange(of: reduceMotion) { _, _ in grow() }
    }

    private func grow() {
        guard isSaved else { return }
        if reduceMotion || UIAccessibility.isVoiceOverRunning {
            progress = results.afterFraction
            advanced = true
        } else {
            withAnimation(.easeOut(duration: 0.85)) {
                progress = results.afterFraction
                advanced = true
            }
        }
    }
}
