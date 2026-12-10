import SwiftUI

@main
struct TelopperApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var history = HistoryStore.makeForLaunch()
    @StateObject private var preferences = RecordingPreferences()
    @StateObject private var haptics = TelopHaptics()

    var body: some Scene {
        WindowGroup {
            AppEntryView()
                .environmentObject(history)
                .environmentObject(preferences)
                .environmentObject(haptics)
                .preferredColorScheme(.light)
                .foregroundStyle(TVTheme.ink)
                .tint(TVTheme.ink)
                .onChange(of: scenePhase) { _, phase in
                    if phase != .active { haptics.stop() }
                }
        }
    }
}
