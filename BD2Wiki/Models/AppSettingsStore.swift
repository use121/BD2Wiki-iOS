import Foundation
import SwiftUI
import WebKit

@MainActor
final class AppSettingsStore: ObservableObject {
    @Published var themeOption: AppThemeOption {
        didSet { saveTheme() }
    }
    @Published var cleanReadingMode: Bool {
        didSet { UserDefaults.standard.set(cleanReadingMode, forKey: Keys.cleanReadingMode) }
    }
    @Published var webFontScale: Double {
        didSet { UserDefaults.standard.set(webFontScale, forKey: Keys.webFontScale) }
    }
    @Published private(set) var bookmarks: [WikiBookmark] = []
    @Published private(set) var history: [WikiHistoryItem] = []

    private enum Keys {
        static let theme = "bd2wiki.themeOption"
        static let cleanReadingMode = "bd2wiki.cleanReadingMode"
        static let webFontScale = "bd2wiki.webFontScale"
        static let bookmarks = "bd2wiki.bookmarks"
        static let history = "bd2wiki.history"
    }

    init() {
        let savedTheme = UserDefaults.standard.string(forKey: Keys.theme)
            .flatMap(AppThemeOption.init(rawValue:)) ?? .system
        self.themeOption = savedTheme

        if UserDefaults.standard.object(forKey: Keys.cleanReadingMode) == nil {
            self.cleanReadingMode = true
        } else {
            self.cleanReadingMode = UserDefaults.standard.bool(forKey: Keys.cleanReadingMode)
        }

        let savedScale = UserDefaults.standard.double(forKey: Keys.webFontScale)
        self.webFontScale = savedScale >= 0.85 && savedScale <= 1.3 ? savedScale : 1.0

        self.bookmarks = Self.loadCodable(forKey: Keys.bookmarks) ?? []
        self.history = Self.loadCodable(forKey: Keys.history) ?? []
    }

    // MARK: - Bookmarks

    func isBookmarked(_ urlString: String) -> Bool {
        let normalized = Self.normalizeURLString(urlString)
        return bookmarks.contains { Self.normalizeURLString($0.urlString) == normalized }
    }

    func toggleBookmark(title: String, urlString: String) {
        let normalized = Self.normalizeURLString(urlString)
        if let index = bookmarks.firstIndex(where: { Self.normalizeURLString($0.urlString) == normalized }) {
            bookmarks.remove(at: index)
        } else {
            let cleanTitle = Self.cleanTitle(title)
            let item = WikiBookmark(title: cleanTitle, urlString: normalized)
            bookmarks.insert(item, at: 0)
        }
        Self.saveCodable(bookmarks, forKey: Keys.bookmarks)
    }

    func removeBookmarks(at offsets: IndexSet) {
        bookmarks.remove(atOffsets: offsets)
        Self.saveCodable(bookmarks, forKey: Keys.bookmarks)
    }

    func removeBookmark(_ bookmark: WikiBookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
        Self.saveCodable(bookmarks, forKey: Keys.bookmarks)
    }

    // MARK: - History

    func recordHistory(title: String, urlString: String) {
        let normalized = Self.normalizeURLString(urlString)
        guard normalized.contains("gamekee.com/zsca2") else { return }

        let cleanTitle = Self.cleanTitle(title)
        history.removeAll { Self.normalizeURLString($0.urlString) == normalized }
        history.insert(WikiHistoryItem(title: cleanTitle, urlString: normalized), at: 0)
        if history.count > 60 {
            history = Array(history.prefix(60))
        }
        Self.saveCodable(history, forKey: Keys.history)
    }

    func clearHistory() {
        history.removeAll()
        Self.saveCodable(history, forKey: Keys.history)
    }

    // MARK: - Cache Management

    func clearWebCache() async {
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await WKWebsiteDataStore.default().dataRecords(ofTypes: types)
        await WKWebsiteDataStore.default().removeData(ofTypes: types, for: records)
        URLCache.shared.removeAllCachedResponses()
    }

    // MARK: - Helpers

    private func saveTheme() {
        UserDefaults.standard.set(themeOption.rawValue, forKey: Keys.theme)
    }

    private static func normalizeURLString(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func cleanTitle(_ raw: String) -> String {
        let trimmed = raw
            .replacingOccurrences(of: "_棕色尘埃2wiki官网_棕色尘埃2图鉴|GameKee", with: "")
            .replacingOccurrences(of: "_棕色尘埃2_GameKee", with: "")
            .replacingOccurrences(of: " - GameKee", with: "")
            .replacingOccurrences(of: "|GameKee", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "棕色尘埃2 Wiki" : trimmed
    }

    private static func saveCodable<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private static func loadCodable<T: Decodable>(forKey key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
