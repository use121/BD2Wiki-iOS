import Foundation
import SwiftUI

// MARK: - App Theme

enum AppThemeOption: String, CaseIterable, Identifiable, Codable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色模式"
        case .dark: return "深色模式"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Bookmarks & History

struct WikiBookmark: Identifiable, Codable, Equatable {
    let id: String
    var title: String
    let urlString: String
    var createdAt: Date

    init(title: String, urlString: String, createdAt: Date = Date()) {
        self.id = urlString
        self.title = title.isEmpty ? "棕色尘埃2 Wiki" : title
        self.urlString = urlString
        self.createdAt = createdAt
    }

    var url: URL? {
        URL(string: urlString)
    }
}

struct WikiHistoryItem: Identifiable, Codable, Equatable {
    let id: String
    var title: String
    let urlString: String
    var visitedAt: Date

    init(title: String, urlString: String, visitedAt: Date = Date()) {
        self.id = urlString
        self.title = title.isEmpty ? "棕色尘埃2 Wiki" : title
        self.urlString = urlString
        self.visitedAt = visitedAt
    }

    var url: URL? {
        URL(string: urlString)
    }
}

// MARK: - GameKee API Models (/v1/wiki/entry)

struct GameKeeEntryResponse: Decodable {
    let code: Int
    let msg: String?
    let data: GameKeeEntryData?
}

struct GameKeeEntryData: Decodable {
    let entryList: [GameKeeEntryNode]
    let newUpdateList: [GameKeeUpdateItem]

    enum CodingKeys: String, CodingKey {
        case entryList = "entry_list"
        case newUpdateList = "new_update_list"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.entryList = (try? container.decode([GameKeeEntryNode].self, forKey: .entryList)) ?? []
        self.newUpdateList = (try? container.decode([GameKeeUpdateItem].self, forKey: .newUpdateList)) ?? []
    }
}

struct GameKeeEntryNode: Identifiable, Decodable, Hashable {
    let id: Int
    let name: String
    let icon: String?
    let contentId: Int?
    let url: String?
    let child: [GameKeeEntryNode]

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case icon
        case contentId = "content_id"
        case url
        case child
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = Self.decodeInt(container: container, key: .id) ?? Int.random(in: 1000000...9999999)
        self.name = (try? container.decode(String.self, forKey: .name)) ?? ""
        self.icon = try? container.decodeIfPresent(String.self, forKey: .icon)
        self.contentId = Self.decodeInt(container: container, key: .contentId)
        self.url = try? container.decodeIfPresent(String.self, forKey: .url)
        self.child = (try? container.decodeIfPresent([GameKeeEntryNode].self, forKey: .child)) ?? []
    }

    private static func decodeInt(container: KeyedDecodingContainer<CodingKeys>, key: CodingKeys) -> Int? {
        if let intVal = try? container.decodeIfPresent(Int.self, forKey: key) {
            return intVal > 0 ? intVal : nil
        }
        if let strVal = try? container.decodeIfPresent(String.self, forKey: key),
           let parsed = Int(strVal.trimmingCharacters(in: .whitespacesAndNewlines)),
           parsed > 0 {
            return parsed
        }
        return nil
    }

    var resolvedURL: URL? {
        if let rawURL = url?.trimmingCharacters(in: .whitespacesAndNewlines), !rawURL.isEmpty {
            if rawURL.hasPrefix("http://") || rawURL.hasPrefix("https://") {
                return URL(string: rawURL)
            }
            if rawURL.hasPrefix("//") {
                return URL(string: "https:" + rawURL)
            }
            if rawURL.hasPrefix("/") {
                return URL(string: "https://www.gamekee.com" + rawURL)
            }
        }
        if let cid = contentId, cid > 0 {
            return URL(string: "https://www.gamekee.com/zsca2/\(cid).html")
        }
        return nil
    }

    var resolvedIconURL: URL? {
        guard let raw = icon?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        if raw.hasPrefix("//") {
            return URL(string: "https:" + raw)
        }
        if raw.hasPrefix("http://") || raw.hasPrefix("https://") {
            return URL(string: raw)
        }
        return nil
    }
}

struct GameKeeUpdateItem: Identifiable, Decodable, Hashable {
    let id: Int
    let title: String
    let summary: String
    let thumb: String?
    let viewCount: Int
    let likeCount: Int
    let updatedAt: TimeInterval

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case summary
        case thumb
        case viewCount = "view_count"
        case likeCount = "like_count"
        case updatedAt = "updated_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? container.decode(Int.self, forKey: .id)) ?? 0
        self.title = (try? container.decode(String.self, forKey: .title)) ?? ""
        self.summary = (try? container.decode(String.self, forKey: .summary)) ?? ""
        self.thumb = try? container.decodeIfPresent(String.self, forKey: .thumb)
        self.viewCount = (try? container.decode(Int.self, forKey: .viewCount)) ?? 0
        self.likeCount = (try? container.decode(Int.self, forKey: .likeCount)) ?? 0
        self.updatedAt = (try? container.decode(TimeInterval.self, forKey: .updatedAt)) ?? 0
    }

    var articleURL: URL? {
        guard id > 0 else { return nil }
        return URL(string: "https://www.gamekee.com/zsca2/\(id).html")
    }

    var firstThumbURL: URL? {
        guard let thumb = thumb, !thumb.isEmpty else { return nil }
        let first = thumb.split(separator: ",").first.map(String.init)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !first.isEmpty else { return nil }
        if first.hasPrefix("//") {
            return URL(string: "https:" + first)
        }
        if first.hasPrefix("http://") || first.hasPrefix("https://") {
            return URL(string: first)
        }
        return nil
    }
}

// MARK: - Navigation Destination

struct WikiPageTarget: Identifiable, Hashable {
    let id: String
    let title: String
    let url: URL

    init(title: String, url: URL) {
        self.id = url.absoluteString
        self.title = title
        self.url = url
    }
}

// MARK: - Constants

enum BD2WikiURL {
    static let home = URL(string: "https://www.gamekee.com/zsca2/")!
    static let entryAPI = URL(string: "https://www.gamekee.com/v1/wiki/entry")!
}
