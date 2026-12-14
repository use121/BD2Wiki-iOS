import SwiftUI
import UIKit

final class GameKeeImageCache {
    static let shared = GameKeeImageCache()

    private let memoryCache: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.countLimit = 250
        cache.totalCostLimit = 80 * 1024 * 1024
        return cache
    }()

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .returnCacheDataElseLoad
        config.urlCache = URLCache(
            memoryCapacity: 30 * 1024 * 1024,
            diskCapacity: 150 * 1024 * 1024,
            diskPath: "bd2wiki_image_cache"
        )
        config.httpAdditionalHeaders = [
            "Referer": "https://www.gamekee.com/",
            "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        ]
        return URLSession(configuration: config)
    }()

    private init() {}

    func cachedImage(for url: URL) -> UIImage? {
        memoryCache.object(forKey: url as NSURL)
    }

    func loadImage(from url: URL) async -> UIImage? {
        if let cached = memoryCache.object(forKey: url as NSURL) {
            return cached
        }

        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad
        request.timeoutInterval = 15
        request.setValue("https://www.gamekee.com/", forHTTPHeaderField: "Referer")

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let image = UIImage(data: data) else {
                return nil
            }
            let cost = Int(image.size.width * image.size.height * image.scale * image.scale * 4)
            memoryCache.setObject(image, forKey: url as NSURL, cost: cost)
            return image
        } catch {
            return nil
        }
    }
}

struct GameKeeRemoteImage<Placeholder: View, FailureView: View>: View {
    let url: URL?
    let smartPortraitFit: Bool
    let placeholder: () -> Placeholder
    let failure: () -> FailureView

    @State private var loadedImage: UIImage?
    @State private var didFail: Bool = false

    init(
        url: URL?,
        smartPortraitFit: Bool = false,
        @ViewBuilder placeholder: @escaping () -> Placeholder,
        @ViewBuilder failure: @escaping () -> FailureView
    ) {
        self.url = url
        self.smartPortraitFit = smartPortraitFit
        self.placeholder = placeholder
        self.failure = failure
        if let url, let cached = GameKeeImageCache.shared.cachedImage(for: url) {
            _loadedImage = State(initialValue: cached)
        }
    }

    var body: some View {
        Group {
            if let uiImage = loadedImage {
                if smartPortraitFit {
                    let isTallPortrait = uiImage.size.height > uiImage.size.width * 1.15
                    if isTallPortrait {
                        GeometryReader { geo in
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
                                .clipped()
                        }
                    } else {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .padding(8)
                    }
                } else {
                    GeometryReader { geo in
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }
                }
            } else if didFail || url == nil {
                failure()
            } else {
                placeholder()
            }
        }
        .task(id: url) {
            guard let url else {
                didFail = true
                return
            }
            if let cached = GameKeeImageCache.shared.cachedImage(for: url) {
                loadedImage = cached
                didFail = false
                return
            }
            loadedImage = nil
            didFail = false
            if let fetched = await GameKeeImageCache.shared.loadImage(from: url) {
                loadedImage = fetched
            } else {
                didFail = true
            }
        }
    }
}
