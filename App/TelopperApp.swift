import SwiftUI

@main
struct TelopperApp: App {
    @StateObject private var history = HistoryStore.makeForLaunch()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(history)
                .preferredColorScheme(.light)
                .foregroundStyle(TVTheme.ink)
                .tint(TVTheme.ink)
        }
    }
}
