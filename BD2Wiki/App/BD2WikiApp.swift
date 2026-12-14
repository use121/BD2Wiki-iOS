import SwiftUI

@main
struct BD2WikiApp: App {
    @StateObject private var settings = AppSettingsStore()
    @StateObject private var apiService = GameKeeAPIService()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(settings)
                .environmentObject(apiService)
                .preferredColorScheme(settings.themeOption.preferredColorScheme)
        }
    }
}
