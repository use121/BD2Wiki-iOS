import SwiftUI

struct RootTabView: View {
    @State private var selectedTab: TabItem = .home

    private enum TabItem: Hashable {
        case home
        case encyclopedia
        case guides
        case bookmarks
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeWikiTabView()
                .tabItem {
                    Label("首页", systemImage: "house.fill")
                }
                .tag(TabItem.home)

            EncyclopediaTabView()
                .tabItem {
                    Label("图鉴", systemImage: "person.2.crop.square.stack.fill")
                }
                .tag(TabItem.encyclopedia)

            GuidesTabView()
                .tabItem {
                    Label("攻略", systemImage: "book.fill")
                }
                .tag(TabItem.guides)

            BookmarksTabView()
                .tabItem {
                    Label("收藏", systemImage: "star.fill")
                }
                .tag(TabItem.bookmarks)
        }
    }
}
