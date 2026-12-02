import SwiftUI
import TelopperCore

struct HomeView: View {
    @EnvironmentObject private var history: HistoryStore
    @State private var style: ProgramStyle = .variety
    @State private var showingConsent = false
    @State private var consentCompleted = false
    @State private var recording: RecordingLaunch?
    @State private var previewPage: PreviewPage?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("テロッパー")
                            .font(.custom("DelaGothicOne-Regular", size: 34, relativeTo: .largeTitle))
                            .foregroundStyle(TVTheme.pink)
                            .shadow(color: TVTheme.ink, radius: 0, x: 1.5, y: 2)
                            .rotationEffect(.degrees(-4))
                        Spacer(minLength: 8)
                        Text("日本語")
                            .font(TVTheme.font(11, relativeTo: .caption).weight(.bold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(TVTheme.lime, in: Capsule())
                            .overlay(Capsule().stroke(TVTheme.ink, lineWidth: 2))
                    }
                    VStack(alignment: .leading, spacing: 9) {
                        Text("その会話、番組になる。")
                            .font(TVTheme.displayFont(25, relativeTo: .title))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("雰囲気")
                            .font(TVTheme.displayFont(15, relativeTo: .headline))
                        ForEach(ProgramStyle.allCases) { item in styleCard(item) }
                    }
                    TVPanel {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("「最近、サウナにハマってて」")
                                .font(TVTheme.font(14))
                                .foregroundStyle(TVTheme.secondary)
                            HStack {
                                Text("サウナ")
                                    .font(TVTheme.displayFont(25, relativeTo: .title2))
                                    .padding(.horizontal, 14).padding(.vertical, 3)
                                    .background(TVTheme.lime)
                                Spacer()
                                Text("辞書解説").font(TVTheme.font(10, relativeTo: .caption2))
                            }
                            Text("※ 高温の室内で体を温める温浴の一種。")
                                .font(TVTheme.font(13))
                        }
                    }
                    NavigationLink { WordEncyclopediaView() } label: {
                        TVPanel {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack {
                                    Label("ことば図鑑", systemImage: "book.closed.fill")
                                        .font(TVTheme.displayFont(20, relativeTo: .title2))
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.headline)
                                }
                                HStack(alignment: .firstTextBaseline) {
                                    Text("\(history.encyclopedia.completionPercentage)%")
                                        .font(TVTheme.number(33, relativeTo: .largeTitle).weight(.bold))
                                        .foregroundStyle(TVTheme.pink)
                                    Spacer()
                                    Text("使用済み \(history.encyclopedia.usedCount) / 登録\(history.encyclopedia.totalCount)語")
                                        .font(TVTheme.font(12, relativeTo: .caption))
                                }
                                ProgressView(value: history.encyclopedia.completionFraction)
                                    .tint(TVTheme.pink)
                                Text("会話に出たことばと、そのときの会話。")
                                    .font(TVTheme.font(12, relativeTo: .caption))
                                    .foregroundStyle(TVTheme.secondary)
                                if history.ignoredFileCount > 0 || history.errorMessage != nil {
                                    Text("一部の履歴を確認できません。図鑑で詳細を確認してください。")
                                        .font(TVTheme.font(11, relativeTo: .caption))
                                        .foregroundStyle(TVTheme.pink)
                                }
                            }
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 22))
                    }
                    .buttonStyle(.plain)
                }
                .padding(22)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .background(PopBackdrop())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 10) {
                    Button { showingConsent = true } label: {
                        Label("収録スタート", systemImage: "mic.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Button("デモを見る（マイク不要）") {
                        recording = RecordingLaunch(style: style, isDemo: true)
                    }
                    .font(TVTheme.font(12))
                    Text("音声保存なし · 端末内認識 · 1回10分まで")
                        .font(TVTheme.font(10, relativeTo: .caption2))
                        .foregroundStyle(TVTheme.secondary)
                }
                .padding(.horizontal, 22).padding(.top, 14).padding(.bottom, 10)
                .frame(maxWidth: .infinity)
                .background(TVTheme.background)
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink { HistoryView() } label: {
                        Label("履歴", systemImage: "clock.arrow.circlepath")
                    }
                    NavigationLink { AboutView() } label: {
                        Label("設定と使い方", systemImage: "gearshape")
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
            .sheet(item: $previewPage) { page in
                NavigationStack {
                    previewDestination(page)
                        .safeAreaInset(edge: .top) {
                            Text("プレビュー用のサンプル履歴")
                                .font(TVTheme.font(10, relativeTo: .caption2))
                                .frame(maxWidth: .infinity).padding(6)
                                .background(TVTheme.lime)
                        }
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("閉じる") { previewPage = nil }
                            }
                        }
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
                    } else if arguments.contains("-TELOPPER_ENCYCLOPEDIA") {
                        previewPage = .encyclopedia
                    } else if arguments.contains("-TELOPPER_WORD_DETAIL") {
                        previewPage = .wordDetail
                    } else if arguments.contains("-TELOPPER_SESSION_WORDS") {
                        previewPage = .sessionWords
                    } else if arguments.contains("-TELOPPER_SESSION_DETAIL") {
                        previewPage = .sessionDetail
                    }
                }
                #endif
            }
        }
        .foregroundStyle(TVTheme.ink)
    }

    @ViewBuilder
    private func previewDestination(_ page: PreviewPage) -> some View {
        #if DEBUG
        switch page {
        case .encyclopedia: WordEncyclopediaView()
        case .wordDetail: WordDetailView(term: GlossaryCatalog.defaultTerms[0])
        case .sessionWords: WordEncyclopediaView(session: PreviewFixtures.sessions[0])
        case .sessionDetail: SessionDetailView(session: PreviewFixtures.sessions[0])
        }
        #else
        EmptyView()
        #endif
    }

    private func styleCard(_ item: ProgramStyle) -> some View {
        Button { style = item } label: {
            HStack(spacing: 14) {
                Image(systemName: item == .variety ? "sparkles.tv" : "text.bubble")
                    .font(.title2)
                    .frame(width: 42, height: 44)
                    .background(item == .variety ? TVTheme.lime : TVTheme.background,
                                in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title).font(TVTheme.displayFont(16, relativeTo: .headline))
                    Text(item == .variety ? "大きな文字で、にぎやかに。" : "すっきり読める、落ち着いた解説。")
                        .font(TVTheme.font(11, relativeTo: .caption))
                        .foregroundStyle(TVTheme.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: style == item ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(style == item ? TVTheme.pink : TVTheme.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TVTheme.panel, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(TVTheme.ink, lineWidth: style == item ? 3 : 1.5))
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

private enum PreviewPage: String, Identifiable {
    case encyclopedia, wordDetail, sessionWords, sessionDetail
    var id: String { rawValue }
}
