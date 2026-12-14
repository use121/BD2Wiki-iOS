import SwiftUI

struct BookmarksTabView: View {
    @EnvironmentObject private var settings: AppSettingsStore
    @State private var showClearCacheAlert: Bool = false
    @State private var cacheClearedNotice: Bool = false

    private let fontScaleOptions: [(label: String, value: Double)] = [
        ("90%（紧凑）", 0.90),
        ("100%（默认）", 1.00),
        ("110%（适中）", 1.10),
        ("120%（大字）", 1.20)
    ]

    var body: some View {
        NavigationStack {
            List {
                bookmarksSection
                historySection
                settingsSection
                aboutSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("收藏与设置")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: WikiPageTarget.self) { target in
                WikiDetailView(target: target)
            }
            .alert("清除网页缓存", isPresented: $showClearCacheAlert) {
                Button("取消", role: .cancel) {}
                Button("确认清除", role: .destructive) {
                    Task {
                        await settings.clearWebCache()
                        cacheClearedNotice = true
                    }
                }
            } message: {
                Text("将清除本地网页缓存与 Cookie（包括网站登录状态），是否继续？")
            }
            .alert("缓存已清除", isPresented: $cacheClearedNotice) {
                Button("好的", role: .cancel) {}
            }
        }
    }

    private var bookmarksSection: some View {
        Section {
            if settings.bookmarks.isEmpty {
                Label("暂无收藏，浏览任意词条时点击右上角星标即可收藏", systemImage: "star")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(settings.bookmarks) { item in
                    if let url = item.url {
                        NavigationLink(value: WikiPageTarget(title: item.title, url: url)) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                Text(item.urlString)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
                .onDelete(perform: settings.removeBookmarks)
            }
        } header: {
            Text("我的收藏 (\(settings.bookmarks.count))")
        }
    }

    private var historySection: some View {
        Section {
            if settings.history.isEmpty {
                Text("暂无最近浏览记录")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(settings.history.prefix(15)) { item in
                    if let url = item.url {
                        NavigationLink(value: WikiPageTarget(title: item.title, url: url)) {
                            HStack {
                                Image(systemName: "clock")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(item.title)
                                    .font(.subheadline)
                                    .lineLimit(1)
                            }
                        }
                    }
                }

                Button("清空浏览历史", role: .destructive) {
                    settings.clearHistory()
                }
                .font(.footnote)
            }
        } header: {
            Text("最近浏览")
        }
    }

    private var settingsSection: some View {
        Section("外观与浏览体验") {
            Picker("深浅色外观", selection: $settings.themeOption) {
                ForEach(AppThemeOption.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }

            Toggle(isOn: $settings.cleanReadingMode) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("网页净化模式")
                    Text("自动隐藏下载 App 横幅与部分悬浮干扰元素")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Picker("网页字体大小", selection: $settings.webFontScale) {
                ForEach(fontScaleOptions, id: \.value) { option in
                    Text(option.label).tag(option.value)
                }
            }

            Button("清除网页缓存与 Cookie", role: .destructive) {
                showClearCacheAlert = true
            }
        }
    }

    private var aboutSection: some View {
        Section("关于") {
            HStack {
                Text("数据来源")
                Spacer()
                Link("GameKee 棕色尘埃2 Wiki", destination: BD2WikiURL.home)
                    .font(.footnote)
            }

            HStack {
                Text("版本")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Text("本应用为第三方开源客户端壳程序，实时展示 GameKee 棕色尘埃2 Wiki 网页与公开目录内容，版权归原作者及 GameKee 平台所有。")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
