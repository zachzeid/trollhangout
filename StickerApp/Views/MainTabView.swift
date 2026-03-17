import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            StickerGridView()
                .tabItem {
                    Label("Stickers", systemImage: "face.smiling")
                }

            FolderListView()
                .tabItem {
                    Label("Folders", systemImage: "folder.fill")
                }

            SearchView()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
        }
        .tint(.purple)
    }
}
