import SwiftUI

/// Keep explicit page changes at the start of the new page.
struct LibraryPagedScrollView<Content: View>: View {
    let pageIndex: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Color.clear.frame(height: 0).id("library-page-top")
                    content()
                }
            }
            .task {
                #if DEBUG
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-SCREENSHOT_MODE") && args.contains("-TELOPPER_BROWSER_RESULTS") {
                    try? await Task.sleep(for: .seconds(1))
                    proxy.scrollTo("library-word-grid", anchor: .top)
                }
                #endif
            }
            .onChange(of: pageIndex) { _, _ in
                proxy.scrollTo("library-page-top", anchor: .top)
            }
        }
    }
}
