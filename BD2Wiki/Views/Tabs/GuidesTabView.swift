import SwiftUI

struct GuidesTabView: View {
    @EnvironmentObject private var apiService: GameKeeAPIService
    @State private var searchText: String = ""
    @State private var selectedScope: GuideScope = .latest

    private enum GuideScope: String, CaseIterable, Identifiable {
        case latest = "近期更新"
        case directory = "全部分类"

        var id: String { rawValue }
    }

    private var flattenedGuides: [(category: String, node: GameKeeEntryNode)] {
        var result: [(String, GameKeeEntryNode)] = []
        for root in apiService.guideRootCategories {
            for sub in root.child {
                if sub.child.isEmpty, sub.resolvedURL != nil {
                    result.append((root.name, sub))
                } else {
                    for leaf in sub.child where leaf.resolvedURL != nil {
                        result.append(("\(root.name) · \(sub.name)", leaf))
                    }
                }
            }
        }
        return result
    }

    private var filteredGuides: [(category: String, node: GameKeeEntryNode)] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return flattenedGuides.filter {
            $0.node.name.localizedCaseInsensitiveContains(query) ||
            $0.category.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if apiService.isLoading && apiService.rootEntries.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("正在加载攻略与强度榜...")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    searchResultsList
                } else {
                    VStack(spacing: 0) {
                        Picker("攻略视图", selection: $selectedScope) {
                            ForEach(GuideScope.allCases) { scope in
                                Text(scope.rawValue).tag(scope)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)

                        if selectedScope == .latest {
                            latestUpdatesList
                        } else {
                            directoryList
                        }
                    }
                }
            }
            .navigationTitle("攻略与榜单")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜索魔兽、恶魔城、卡带、强度榜...")
            .navigationDestination(for: WikiPageTarget.self) { target in
                WikiDetailView(target: target)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await apiService.refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(apiService.isLoading)
                }
            }
            .task {
                await apiService.loadIfNeeded()
            }
        }
    }

    private var latestUpdatesList: some View {
        List {
            if apiService.latestUpdates.isEmpty {
                Text(apiService.errorMessage ?? "暂无近期更新记录，下拉刷新重试")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Section("Wiki 最新更新") {
                    ForEach(apiService.latestUpdates) { item in
                        if let url = item.articleURL {
                            NavigationLink(value: WikiPageTarget(title: item.title, url: url)) {
                                UpdateArticleRow(item: item)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable {
            await apiService.refresh()
        }
    }

    private var directoryList: some View {
        List {
            ForEach(apiService.guideRootCategories) { root in
                Section(root.name) {
                    ForEach(root.child) { sub in
                        let validLeaves = sub.child.filter { $0.resolvedURL != nil }
                        if !validLeaves.isEmpty {
                            DisclosureGroup {
                                ForEach(validLeaves) { leaf in
                                    if let url = leaf.resolvedURL {
                                        NavigationLink(value: WikiPageTarget(title: leaf.name, url: url)) {
                                            Text(leaf.name)
                                                .font(.subheadline)
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    Text(sub.name)
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    Text("\(validLeaves.count)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        } else if let url = sub.resolvedURL {
                            NavigationLink(value: WikiPageTarget(title: sub.name, url: url)) {
                                Text(sub.name)
                                    .font(.subheadline)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable {
            await apiService.refresh()
        }
    }

    private var searchResultsList: some View {
        List {
            if filteredGuides.isEmpty {
                Text("未找到相关攻略条目")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(filteredGuides, id: \.node.id) { entry in
                    if let url = entry.node.resolvedURL {
                        NavigationLink(value: WikiPageTarget(title: entry.node.name, url: url)) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(entry.node.name)
                                    .font(.subheadline.weight(.medium))
                                Text(entry.category)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}
