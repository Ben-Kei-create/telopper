import SwiftUI
import TelopperCore
import UIKit

enum RecordingResultSection: Hashable { case radar, title, counts, growth }

struct RecordingResultsView: View {
    let session: RecordingSession
    let results: RecordingResults
    let isSaved: Bool
    var challenge: WordChallenge?
    let onReveal: (RecordingResultSection) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealStage = 0

    init(session: RecordingSession, knownTerms: Set<String>, isSaved: Bool, challenge: WordChallenge? = nil,
         onReveal: @escaping (RecordingResultSection) -> Void = { _ in }) {
        self.session = session
        results = RecordingResults(session: session, knownTerms: knownTerms)
        self.isSaved = isSaved
        self.challenge = challenge
        self.onReveal = onReveal
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("結果発表！")
                .font(TVTheme.displayFont(30, relativeTo: .largeTitle))
            if revealStage >= 1 {
                ConversationSummaryCard(session: session, revealStage: revealStage)
                    .id(RecordingResultSection.radar)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            }
            if revealStage >= 3 {
                statistics
                    .id(RecordingResultSection.counts)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            }
            if revealStage >= 4 {
                VocabularyGrowthView(results: results, isSaved: isSaved)
                    .id(RecordingResultSection.growth)
                    .transition(.opacity)
            }
        }
        .task(id: reduceMotion) {
            if reduceMotion || UIAccessibility.isVoiceOverRunning {
                revealStage = 4
                return
            }
            do {
                for stage in 1...4 where stage > revealStage {
                    if stage > 1 { try await Task.sleep(for: .milliseconds(stage == 2 ? 300 : stage == 3 ? 600 : 500)) }
                    try Task.checkCancellation()
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) { revealStage = stage }
                }
            } catch { }
        }
        .onChange(of: revealStage) { _, stage in
            guard !reduceMotion, !UIAccessibility.isVoiceOverRunning else { return }
            switch stage {
            case 1: onReveal(.radar)
            case 2: onReveal(.title)
            case 3: onReveal(.counts)
            case 4: onReveal(.growth)
            default: break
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
                if let challenge {
                    Label("チャレンジ \(challenge.completed.count) / \(challenge.targets.count)語", systemImage: "flag.fill")
                        .font(TVTheme.font(14).weight(.bold))
                }
                Text("新規は、この会話で初めて図鑑に登場したことばです。")
                    .font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
                Text("収録時間 \(TVTheme.duration(session.duration))")
                    .font(TVTheme.font(11, relativeTo: .caption)).foregroundStyle(TVTheme.secondary)
            }
        }
    }

    @ViewBuilder private var wordCounts: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("テロップ").font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
            Text("\(results.telopCount)枚").font(TVTheme.displayFont(32, relativeTo: .largeTitle))
        }
        VStack(alignment: .leading, spacing: 6) {
            Text(isSaved ? "図鑑の新規ことば" : "新しいことば・保存待ち")
                .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
            Text("\(results.newWords.count)語")
                .font(TVTheme.displayFont(32, relativeTo: .largeTitle)).foregroundStyle(TVTheme.pink)
        }
    }
}

private struct VocabularyGrowthView: View {
    let results: RecordingResults
    let isSaved: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double
    @State private var advanced = false

    init(results: RecordingResults, isSaved: Bool) {
        self.results = results
        self.isSaved = isSaved
        _progress = State(initialValue: results.beforeFraction)
    }

    var body: some View {
        TVPanel {
            VStack(alignment: .leading, spacing: 14) {
                Label("語彙力レベル", systemImage: "seal.fill")
                    .font(TVTheme.displayFont(17, relativeTo: .headline))
                HStack(alignment: .firstTextBaseline) {
                    Text("Lv.\(advanced ? results.afterLevel : results.beforeLevel)")
                        .font(TVTheme.number(32, relativeTo: .largeTitle).weight(.black))
                        .contentTransition(.numericText())
                    Spacer(minLength: 8)
                    Text(isSaved ? "+\(results.newWords.count)語" : "保存待ち")
                        .font(TVTheme.font(16).weight(.black)).foregroundStyle(TVTheme.pink)
                }
                Text(advanced ? results.afterStamp.title : results.beforeStamp.title)
                    .font(TVTheme.font(14).weight(.bold))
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
                Text("図鑑 \(results.beforeCount) → \(advanced ? results.afterCount : results.beforeCount) / \(results.totalWords)語")
                    .font(TVTheme.font(13)).contentTransition(.numericText())
                if advanced && results.afterLevel > results.beforeLevel {
                    Text("LEVEL UP!").font(TVTheme.number(18, relativeTo: .headline).weight(.black))
                        .foregroundStyle(TVTheme.pink)
                } else if isSaved && results.newWords.isEmpty {
                    Text("今回は新しいことばの追加はありません。")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                }
                if !isSaved {
                    Text("履歴を保存すると、図鑑とレベルに反映されます。")
                        .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                }
            }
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
