import SwiftUI

struct WordDiscoveryPreferencesView: View {
    var onboarding = false
    var onFinish: (() -> Void)? = nil
    @AppStorage("wordBirthDecade") private var birthDecade = 0
    @State private var selectedDecade = 0
    @Environment(\.dismiss) private var dismiss

    private var decades: [Int] {
        let year = Calendar(identifier: .gregorian).component(.year, from: .now)
        return Array(stride(from: 1920, through: year / 10 * 10, by: 10)).reversed()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("生まれた年代")
                    .font(TVTheme.displayFont(32, relativeTo: .largeTitle))
                    .accessibilityAddTraits(.isHeader)
                Text("若い頃に近い年のことばが先に並びます。")
                    .font(TVTheme.font(15)).fixedSize(horizontal: false, vertical: true)
                TVPanel {
                    Picker("生まれた年代", selection: $selectedDecade) {
                        Text("選ばない").tag(0)
                        ForEach(decades, id: \.self) { decade in
                            Text("\(decade, format: .number.grouping(.never))年代生まれ").tag(decade)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(maxWidth: .infinity)
                }
                Button(onboarding ? "はじめる" : "保存") {
                    birthDecade = selectedDecade
                    onFinish?()
                    dismiss()
                }.buttonStyle(PrimaryButtonStyle())
            }.padding(24).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background).foregroundStyle(TVTheme.ink)
        .navigationTitle("図鑑の表示設定").navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedDecade = birthDecade
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-SCREENSHOT_MODE") { selectedDecade = 1990 }
            #endif
        }
    }
}
