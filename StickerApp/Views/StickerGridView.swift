import SwiftUI
import PhotosUI

struct StickerGridView: View {
    @EnvironmentObject var store: StickerStore
    @State private var showingAddSheet = false
    @State private var selectedSticker: Sticker?

    private let columns = [
        GridItem(.adaptive(minimum: 100, maximum: 150), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                if store.stickers.isEmpty {
                    emptyState
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.stickers.sorted(by: { $0.dateAdded > $1.dateAdded })) { sticker in
                            StickerTile(sticker: sticker)
                                .onTapGesture { selectedSticker = sticker }
                                .contextMenu { stickerContextMenu(sticker) }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("My Stickers")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAddSheet = true } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) { AddStickerView() }
            .sheet(item: $selectedSticker) { StickerDetailView(sticker: $0) }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "face.smiling")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text("No Stickers Yet")
                .font(.title2.bold())
            Text("Tap + to add your first sticker")
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 100)
    }

    @ViewBuilder
    private func stickerContextMenu(_ sticker: Sticker) -> some View {
        Menu("Move to Folder") {
            Button("Unfiled") { store.moveSticker(sticker, to: nil) }
            ForEach(store.folders) { folder in
                Button(folder.name) { store.moveSticker(sticker, to: folder.id) }
            }
        }
        Divider()
        Button(role: .destructive) {
            store.deleteSticker(sticker)
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }
}

struct StickerTile: View {
    @EnvironmentObject var store: StickerStore
    let sticker: Sticker

    var body: some View {
        VStack(spacing: 4) {
            if let url = store.imageURL(for: sticker) {
                if sticker.isGIF {
                    AnimatedImageView(url: url)
                        .frame(width: 90, height: 90)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    FileImageView(url: url)
                        .frame(width: 90, height: 90)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.15))
                    .frame(width: 90, height: 90)
            }
            Text(sticker.name)
                .font(.caption)
                .lineLimit(1)
                .foregroundStyle(.primary)
        }
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
    }
}
