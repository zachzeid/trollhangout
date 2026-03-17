import SwiftUI

struct FolderListView: View {
    @EnvironmentObject var store: StickerStore
    @State private var showingAddFolder = false
    @State private var newFolderName = ""
    @State private var selectedIcon = "folder.fill"

    private let folderIcons = [
        "folder.fill", "star.fill", "heart.fill", "flame.fill",
        "bolt.fill", "moon.fill", "sun.max.fill", "leaf.fill",
        "pawprint.fill", "gamecontroller.fill", "music.note", "camera.fill"
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        FolderContentView(folder: nil)
                    } label: {
                        HStack {
                            Image(systemName: "tray.fill")
                                .foregroundStyle(.gray)
                                .frame(width: 30)
                            Text("Unfiled")
                            Spacer()
                            Text("\(store.unfiledStickerCount)")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("My Folders") {
                    if store.folders.isEmpty {
                        Text("No folders yet")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.folders) { folder in
                            NavigationLink {
                                FolderContentView(folder: folder)
                            } label: {
                                HStack {
                                    Image(systemName: folder.iconName)
                                        .foregroundStyle(.purple)
                                        .frame(width: 30)
                                    Text(folder.name)
                                    Spacer()
                                    Text("\(store.stickerCount(in: folder))")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    store.deleteFolder(folder)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Folders")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddFolder = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                            .font(.title3)
                    }
                }
            }
            .alert("New Folder", isPresented: $showingAddFolder) {
                TextField("Folder Name", text: $newFolderName)
                Button("Cancel", role: .cancel) {
                    newFolderName = ""
                }
                Button("Create") {
                    if !newFolderName.isEmpty {
                        store.addFolder(name: newFolderName, iconName: selectedIcon)
                        newFolderName = ""
                        selectedIcon = "folder.fill"
                    }
                }
            } message: {
                Text("Enter a name for the new folder")
            }
        }
    }
}

struct FolderContentView: View {
    @EnvironmentObject var store: StickerStore
    let folder: StickerFolder?
    @State private var selectedSticker: Sticker?

    private let columns = [
        GridItem(.adaptive(minimum: 100, maximum: 150), spacing: 12)
    ]

    private var stickers: [Sticker] {
        store.stickers(in: folder?.id)
            .sorted(by: { $0.dateAdded > $1.dateAdded })
    }

    var body: some View {
        ScrollView {
            if stickers.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text("No stickers in this folder")
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 80)
            } else {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(stickers) { sticker in
                        StickerTile(sticker: sticker)
                            .onTapGesture {
                                selectedSticker = sticker
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.deleteSticker(sticker)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }

                                Menu("Move to Folder") {
                                    Button("Unfiled") {
                                        store.moveSticker(sticker, to: nil)
                                    }
                                    ForEach(store.folders.filter { $0.id != folder?.id }) { f in
                                        Button(f.name) {
                                            store.moveSticker(sticker, to: f.id)
                                        }
                                    }
                                }
                            }
                    }
                }
                .padding()
            }
        }
        .navigationTitle(folder?.name ?? "Unfiled")
        .sheet(item: $selectedSticker) { sticker in
            StickerDetailView(sticker: sticker)
        }
    }
}
