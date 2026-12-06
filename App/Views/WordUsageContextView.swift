import SwiftUI
import TelopperCore

struct WordUsageContextView: View {
    let term: GlossaryTerm
    let session: RecordingSession
    @State private var pageIndex = 0

    var body: some View {
        let occurrences = WordUsageContext.occurrences(of: term, in: session)
        let page = LibraryPage(totalCount: occurrences.count, pageSize: 10, index: pageIndex)
        LibraryPagedScrollView(pageIndex: pageIndex) {
            LazyVStack(alignment: .leading, spacing: 20) {
                Text("「\(term.term)」を使った場面")
                    .font(TVTheme.displayFont(25, relativeTo: .title2))
                Text("時刻は字幕の区間が始まった位置の目安です。音声は保存していません。")
                    .font(TVTheme.font(12)).foregroundStyle(TVTheme.secondary)
                ForEach(Array(occurrences[page.range])) { occurrence in
                    TVPanel {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("\(TVTheme.duration(occurrence.segment.startTime))付近")
                                .font(TVTheme.number(17).weight(.bold)).foregroundStyle(TVTheme.pink)
                            if let before = occurrence.before { caption(before, label: "前の字幕") }
                            VStack(alignment: .leading, spacing: 6) {
                                Text("このことばが出た字幕").font(TVTheme.font(11).weight(.bold))
                                Text(occurrence.segment.text)
                                    .font(TVTheme.font(17).weight(.bold)).textSelection(.enabled)
                            }
                            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                            .background(TVTheme.lime, in: RoundedRectangle(cornerRadius: 10))
                            if let after = occurrence.after { caption(after, label: "次の字幕") }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if occurrences.isEmpty {
                    Text("この語を含む字幕は残っていません。以前のテロップだけが保存されている場合があります。")
                        .font(TVTheme.font(14))
                }
                if page.count > 1 {
                    HStack {
                        Button("前へ") { pageIndex = page.index - 1 }.disabled(page.index == 0)
                        Spacer()
                        Text("\(page.index + 1) / \(page.count)")
                        Spacer()
                        Button("次へ") { pageIndex = page.index + 1 }.disabled(page.index + 1 >= page.count)
                    }.font(TVTheme.font(14)).frame(minHeight: 44)
                }
                NavigationLink("この会話の字幕をすべて見る") { SessionDetailView(session: session) }
                    .font(TVTheme.font(14).weight(.bold)).frame(minHeight: 44)
            }
            .padding(20).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(TVTheme.background).foregroundStyle(TVTheme.ink)
        .navigationTitle("前後の字幕").navigationBarTitleDisplayMode(.inline)
    }

    private func caption(_ text: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(TVTheme.font(11))
            Text(text).font(TVTheme.font(14)).textSelection(.enabled)
        }.foregroundStyle(TVTheme.secondary)
    }
}
