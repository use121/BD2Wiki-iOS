import SwiftUI

struct EncyclopediaTabView: View {
    @EnvironmentObject private var apiService: GameKeeAPIService
    @State private var selectedCategoryId: Int?
    @State private var searchText: String = ""

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var categories: [GameKeeEntryNode] {
        apiService.encyclopediaCategories
    }

    private var activeCategory: GameKeeEntryNode? {
        if let id = selectedCategoryId, let match = categories.first(where: { $0.id == id }) {
            return match
        }
        return categories.first
    }

    private var displayedItems: [GameKeeEntryNode] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !query.isEmpty {
            return categories
                .flatMap { $0.child }
                .filter { $0.resolvedURL != nil && $0.name.localizedCaseInsensitiveContains(query) }
        }
        return (activeCategory?.child ?? []).filter { $0.resolvedURL != nil }
    }

    var body: some View {
        NavigationStack {
            Group {
                if apiService.isLoading && categories.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("正在同步 GameKee 图鉴目录...")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if categories.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "books.vertical")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text(apiService.errorMessage ?? "暂无图鉴数据")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                        Button("重新加载") {
                            Task { await apiService.refresh() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 0) {
                        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            categoryBar
                        }

                        ScrollView {
                            if displayedItems.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.title)
                                        .foregroundStyle(.secondary)
                                    Text("未找到匹配的图鉴条目")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.top, 60)
                            } else {
                                LazyVGrid(columns: columns, spacing: 10) {
                                    ForEach(displayedItems) { item in
                                        if let url = item.resolvedURL {
                                            NavigationLink(value: WikiPageTarget(title: item.name, url: url)) {
                                                EntryPortraitCard(node: item)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                            }
                        }
                        .background(Color(.systemGroupedBackground))
                        .refreshable {
                            await apiService.refresh()
                        }
                    }
                }
            }
            .navigationTitle("角色与装备图鉴")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜索角色名或装备名")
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
                if selectedCategoryId == nil {
                    selectedCategoryId = apiService.encyclopediaCategories.first?.id
                }
            }
        }
    }

    private var categoryBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(categories) { category in
                    let isSelected = category.id == activeCategory?.id
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedCategoryId = category.id
                        }
                    } label: {
                        Text("\(category.name) (\(category.child.count))")
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                isSelected ? Color.accentColor : Color(.secondarySystemGroupedBackground),
                                in: Capsule()
                            )
                            .foregroundStyle(isSelected ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .background(Color(.systemBackground))
        .overlay(alignment: .bottom) {
            Divider()
        }
    }
}
