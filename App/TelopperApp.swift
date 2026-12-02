import SwiftUI

@main
struct TelopperApp: App {
    @StateObject private var history = HistoryStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(history)
                .preferredColorScheme(.dark)
                .tint(TVTheme.lime)
        }
    }
}
