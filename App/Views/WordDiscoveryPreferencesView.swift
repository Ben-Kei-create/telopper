import SwiftUI
import TelopperCore

struct WordDiscoveryPreferencesView: View {
    var onboarding = false
    var onFinish: (() -> Void)? = nil
    @AppStorage("wordBirthDecade") private var birthDecade = 0
    @AppStorage("wordDefaultBrowseMode") private var defaultMode = WordBrowseMode.generation.rawValue
    @State private var selectedDecade = 0
    @State private var selectedMode = WordBrowseMode.generation.rawValue
    @Environment(\.dismiss) private var dismiss

    private var decades: [Int] {
        let year = Calendar.current.component(.year, from: .now)
        return Array(stride(from: 1920, through: year / 10 * 10, by: 10)).reversed()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("あなたの、\nことば図鑑に。")
                    .font(TVTheme.displayFont(32, relativeTo: .largeTitle))
                Text("生まれた年代に合わせて、若い頃に近い年のことばを先に並べられます。")
                    .font(TVTheme.font(15)).fixedSize(horizontal: false, vertical: true)
                TVPanel {
                    VStack(alignment: .leading, spacing: 16) {
                        Picker("生まれた年代", selection: $selectedDecade) {
                            Text("選ばない").tag(0)
                            ForEach(decades, id: \.self) { Text("\($0, format: .number.grouping(.never))年代生まれ").tag($0) }
                        }
                        Picker("図鑑を開いたとき", selection: $selectedMode) {
                            ForEach(WordBrowseMode.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                    }.font(TVTheme.font(15)).tint(TVTheme.ink)
                }
                Text("生年月日は入力不要。端末に保存し、設定からいつでも変更できます。")
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                Button(onboarding ? "はじめる" : "保存") {
                    birthDecade = selectedDecade
                    defaultMode = selectedDecade == 0 && selectedMode == WordBrowseMode.generation.rawValue
                        ? WordBrowseMode.kana.rawValue : selectedMode
                    onFinish?()
                    dismiss()
                }.buttonStyle(PrimaryButtonStyle())
            }.padding(24).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background).foregroundStyle(TVTheme.ink)
        .navigationTitle("図鑑の表示設定").navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedDecade = birthDecade; selectedMode = defaultMode
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-SCREENSHOT_MODE") { selectedDecade = 1990 }
            #endif
        }
    }
}
