import SwiftUI

struct WikiDetailView: View {
    let target: WikiPageTarget
    @StateObject private var store: WikiWebViewStore

    init(target: WikiPageTarget) {
        self.target = target
        _store = StateObject(wrappedValue: WikiWebViewStore(initialURL: target.url, initialTitle: target.title))
    }

    var body: some View {
        WikiBrowserView(store: store, showHomeButton: false)
            .navigationTitle(displayTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)
    }

    private var displayTitle: String {
        let title = store.pageTitle
            .replacingOccurrences(of: "_棕色尘埃2wiki官网_棕色尘埃2图鉴|GameKee", with: "")
            .replacingOccurrences(of: "_棕色尘埃2_GameKee", with: "")
            .replacingOccurrences(of: "|GameKee", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? target.title : title
    }
}
