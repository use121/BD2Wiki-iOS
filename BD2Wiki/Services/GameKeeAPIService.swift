import Combine
import Foundation

@MainActor
final class GameKeeAPIService: ObservableObject {
    @Published private(set) var rootEntries: [GameKeeEntryNode] = []
    @Published private(set) var latestUpdates: [GameKeeUpdateItem] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String?

    private let cacheKey = "bd2wiki.cachedEntryResponse.v1"

    init() {
        loadFromDiskCache()
    }

    var encyclopediaCategories: [GameKeeEntryNode] {
        // Match the "角色/物品图鉴" root category (id 194491 or name containing 图鉴)
        if let node = rootEntries.first(where: { $0.id == 194491 || $0.name.contains("图鉴") }) {
            return node.child.filter { !$0.child.isEmpty }
        }
        return []
    }

    var guideRootCategories: [GameKeeEntryNode] {
        rootEntries.filter { $0.id != 194491 && !$0.name.contains("图鉴") }
    }

    func loadIfNeeded() async {
        if rootEntries.isEmpty {
            await refresh()
        }
    }

    func refresh() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        var request = URLRequest(url: BD2WikiURL.entryAPI)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("zsca2", forHTTPHeaderField: "game-alias")
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148", forHTTPHeaderField: "User-Agent")
        request.setValue("https://www.gamekee.com/zsca2/", forHTTPHeaderField: "Referer")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                throw URLError(.badServerResponse)
            }
            let decoded = try JSONDecoder().decode(GameKeeEntryResponse.self, from: data)
            guard decoded.code == 0, let payload = decoded.data else {
                throw NSError(
                    domain: "GameKeeAPI",
                    code: decoded.code,
                    userInfo: [NSLocalizedDescriptionKey: decoded.msg ?? "Wiki 目录接口返回异常"]
                )
            }
            self.rootEntries = payload.entryList
            self.latestUpdates = payload.newUpdateList
            UserDefaults.standard.set(data, forKey: cacheKey)
        } catch {
            if rootEntries.isEmpty {
                errorMessage = "目录加载失败，请检查网络后重试（也可直接前往首页浏览官网）。"
            }
        }
    }

    private func loadFromDiskCache() {
        guard let data = UserDefaults.standard.data(forKey: cacheKey),
              let decoded = try? JSONDecoder().decode(GameKeeEntryResponse.self, from: data),
              decoded.code == 0,
              let payload = decoded.data else {
            return
        }
        self.rootEntries = payload.entryList
        self.latestUpdates = payload.newUpdateList
    }
}
