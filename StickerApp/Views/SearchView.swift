import SwiftUI

struct SearchView: View {
    @EnvironmentObject var store: StickerStore
    @State private var searchText = ""
    @State private var selectedSticker: Sticker?

    private let columns = [
        GridItem(.adaptive(minimum: 100, maximum: 150), spacing: 12)
    ]

    private var results: [Sticker] {
        store.search(query: searchText)
            .sorted(by: { $0.dateAdded > $1.dateAdded })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if searchText.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("Search by name or tag")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 80)
                } else if results.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("No stickers found for \"\(searchText)\"")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 80)
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(results) { sticker in
                            StickerTile(sticker: sticker)
                                .onTapGesture {
                                    selectedSticker = sticker
                                }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Search")
            .searchable(text: $searchText, prompt: "Search stickers...")
            .sheet(item: $selectedSticker) { sticker in
                StickerDetailView(sticker: sticker)
            }
        }
    }
}
