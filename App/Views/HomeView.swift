import SwiftUI
import TelopperCore

struct HomeView: View {
    @EnvironmentObject private var history: HistoryStore
    @State private var style: ProgramStyle = .variety
    @State private var showingConsent = false
    @State private var consentCompleted = false
    @State private var recording: RecordingLaunch?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    HStack {
                        Label("TELOPPER", systemImage: "tv")
                            .font(TVTheme.number(14).weight(.bold))
                            .tracking(3)
                            .foregroundStyle(TVTheme.lime)
                        Spacer()
                        Text("日本語 / マイク1台")
                            .font(TVTheme.font(11, relativeTo: .caption))
                            .foregroundStyle(TVTheme.secondary)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("その会話、\n番組になる。")
                            .font(TVTheme.font(38, relativeTo: .largeTitle).weight(.black))
                            .fixedSize(horizontal: false, vertical: true)
                        Text("しゃべるだけで、字幕と解説。\nあなたの会話に、専属のテロップ班を。")
                            .font(TVTheme.font(14))
                            .foregroundStyle(TVTheme.secondary)
                            .lineSpacing(5)
                    }

                    TVPanel {
                        VStack(alignment: .leading, spacing: 13) {
                            Text("たとえば、こんなひとこと。")
                                .font(TVTheme.font(11, relativeTo: .caption))
                                .foregroundStyle(TVTheme.secondary)
                            Text("「最近、サウナにハマってて」")
                                .font(TVTheme.font(17).weight(.bold))
                            Divider().overlay(.white.opacity(0.08))
                            Label("サウナ", systemImage: "sparkles")
                                .font(TVTheme.font(24, relativeTo: .title2).weight(.black))
                                .foregroundStyle(TVTheme.lime)
                            Text("※ 蒸気や熱気で体を温める入浴法")
                                .font(TVTheme.font(14))
                            Text("辞書から、すぐにひとこと解説。")
                                .font(TVTheme.font(11, relativeTo: .caption))
                                .foregroundStyle(TVTheme.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("番組の雰囲気を選ぶ")
                            .font(TVTheme.font(16, relativeTo: .headline).weight(.bold))
                        ForEach(ProgramStyle.allCases) { item in
                            styleCard(item)
                        }
                    }

                    VStack(spacing: 12) {
                        Button { showingConsent = true } label: {
                            Label("収録スタート", systemImage: "mic.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        Button("まずはデモを見る（マイク不要）") {
                            recording = RecordingLaunch(style: style, isDemo: true)
                        }
                        .font(TVTheme.font(13))
                        .padding(.vertical, 6)
                        Text("端末内で音声認識 · 音声の保存なし · 1回10分まで")
                            .font(TVTheme.font(10, relativeTo: .caption2))
                            .foregroundStyle(TVTheme.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(24)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .background(TVTheme.background)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink { HistoryView() } label: {
                        Label("履歴", systemImage: "clock.arrow.circlepath")
                    }
                    NavigationLink { AboutView() } label: {
                        Label("使い方とプライバシー", systemImage: "info.circle")
                    }
                }
            }
            .sheet(isPresented: $showingConsent, onDismiss: {
                if consentCompleted {
                    consentCompleted = false
                    recording = RecordingLaunch(style: style, isDemo: false)
                }
            }) {
                ConsentView {
                    consentCompleted = true
                    showingConsent = false
                }
            }
            .fullScreenCover(item: $recording) { launch in
                StudioView(style: launch.style, isDemo: launch.isDemo)
            }
            .task {
                #if DEBUG
                let arguments = ProcessInfo.processInfo.arguments
                if arguments.contains("-SCREENSHOT_MODE") {
                    if arguments.contains("-TELOPPER_DEMO") {
                        recording = RecordingLaunch(style: .variety, isDemo: true)
                    } else if arguments.contains("-TELOPPER_CONSENT") {
                        showingConsent = true
                    }
                }
                #endif
            }
        }
    }

    private func styleCard(_ item: ProgramStyle) -> some View {
        Button { style = item } label: {
            HStack(spacing: 16) {
                Image(systemName: item == .variety ? "sparkles.tv" : "text.bubble")
                    .font(.title2)
                    .foregroundStyle(TVTheme.accent(for: item))
                    .frame(width: 44, height: 48)
                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title).font(TVTheme.font(16).weight(.bold))
                    Text(item == .variety ? "大きな文字で、会話をにぎやかに。" : "すっきり読める、落ち着いた解説。")
                        .font(TVTheme.font(11, relativeTo: .caption))
                        .foregroundStyle(TVTheme.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: style == item ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(style == item ? TVTheme.accent(for: item) : TVTheme.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(style == item ? TVTheme.accent(for: item) : .white.opacity(0.08), lineWidth: style == item ? 2 : 1))
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(style == item ? .isSelected : [])
    }
}

private struct RecordingLaunch: Identifiable {
    let id = UUID()
    let style: ProgramStyle
    let isDemo: Bool
}
