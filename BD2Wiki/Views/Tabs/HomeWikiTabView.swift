import SwiftUI

struct HomeWikiTabView: View {
    @StateObject private var webStore = WikiWebViewStore(
        initialURL: BD2WikiURL.home,
        initialTitle: "棕色尘埃2 Wiki"
    )

    var body: some View {
        NavigationStack {
            WikiBrowserView(store: webStore, showHomeButton: true)
                .navigationTitle(cleanedTitle)
                .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var cleanedTitle: String {
        let raw = webStore.pageTitle
            .replacingOccurrences(of: "_棕色尘埃2wiki官网_棕色尘埃2图鉴|GameKee", with: "")
            .replacingOccurrences(of: "_棕色尘埃2_GameKee", with: "")
            .replacingOccurrences(of: "|GameKee", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? "棕色尘埃2 Wiki" : raw
    }
}
