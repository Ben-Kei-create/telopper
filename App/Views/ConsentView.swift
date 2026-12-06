import SwiftUI

struct ConsentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var agreed = false
    let onAgree: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Image(systemName: "person.2.wave.2.fill")
                        .font(.system(size: 42)).foregroundStyle(TVTheme.ink)
                    Text("この画面を、\n全員に見せてください。")
                        .font(TVTheme.displayFont(27, relativeTo: .title))
                    Text("全員の同意がそろったら、収録を始めます。")
                        .font(TVTheme.font(17, relativeTo: .headline))
                    TVPanel {
                        VStack(alignment: .leading, spacing: 18) {
                            Label("音声は端末内で認識し、保存しません。", systemImage: "mic.badge.xmark")
                            Label("別のアプリに切り替えても収録は続きます。終了ボタンで止めてください。", systemImage: "mic.fill")
                            Label("字幕と解説はこのiPhoneに保存します。履歴から削除できます。", systemImage: "text.book.closed")
                            Label("周りの人の声も拾うことがあります。同意のない場所では始めないでください。", systemImage: "person.2")
                        }
                        .font(TVTheme.font(14))
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    Toggle("参加者全員に説明し、同意を得ました", isOn: $agreed)
                        .font(TVTheme.font(15))
                        .toggleStyle(TVCheckboxStyle())
                    Button(action: onAgree) {
                        Label("同意して収録を始める", systemImage: "mic.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!agreed)
                    .opacity(agreed ? 1 : 0.4)
                    Text("端末内認識に対応するiPhoneが必要です。別のアプリの通話音声は取り込めません。")
                        .font(TVTheme.font(12, relativeTo: .caption))
                        .foregroundStyle(TVTheme.secondary)
                }
                .padding(24)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(TVTheme.background)
            .foregroundStyle(TVTheme.ink)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
            }
        }
        .interactiveDismissDisabled(agreed)
    }
}
