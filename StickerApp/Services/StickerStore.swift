import Foundation
import UIKit

class StickerStore: ObservableObject {
    @Published var stickers: [Sticker] = []
    @Published var folders: [StickerFolder] = []

    private let stickersKey = "saved_stickers"
    private let foldersKey = "saved_folders"
    private let seededKey = "emojiLibrarySeeded"

    static let appGroupID = "group.com.stickerapp.shared"

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static var sharedContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    var isSeeded: Bool {
        Self.sharedDefaults.bool(forKey: seededKey)
    }

    init() {
        load()
    }

    // MARK: - Persistence

    private func load() {
        let defaults = Self.sharedDefaults
        if let data = defaults.data(forKey: stickersKey),
           let decoded = try? JSONDecoder().decode([Sticker].self, from: data) {
            stickers = decoded
        }
        if let data = defaults.data(forKey: foldersKey),
           let decoded = try? JSONDecoder().decode([StickerFolder].self, from: data) {
            folders = decoded
        }
    }

    private func saveMetadata() {
        if let data = try? JSONEncoder().encode(stickers) {
            Self.sharedDefaults.set(data, forKey: stickersKey)
        }
    }

    private func saveFolders() {
        if let data = try? JSONEncoder().encode(folders) {
            Self.sharedDefaults.set(data, forKey: foldersKey)
        }
    }

    func imageURL(for sticker: Sticker) -> URL? {
        guard let containerURL = Self.sharedContainerURL else { return nil }
        return sticker.imageURL(in: containerURL)
    }

    private func stickersDirectory() -> URL? {
        guard let containerURL = Self.sharedContainerURL else { return nil }
        let dir = containerURL.appendingPathComponent("Stickers", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - Emoji Seeder

    /// Copies all images from the emoji repo into the shared container and registers them.
    /// Runs on a background thread; calls progressHandler on the main thread with 0.0–1.0.
    func seedEmojiLibrary(progressHandler: @escaping (Double) -> Void) async {
        guard !isSeeded else { return }
        guard let stickersDir = stickersDirectory() else { return }

        let emojiDir = URL(fileURLWithPath: "/Users/zzeid/github/emoji")
        let fm = FileManager.default

        let allFiles = (try? fm.contentsOfDirectory(at: emojiDir, includingPropertiesForKeys: nil)) ?? []
        let supported = allFiles.filter {
            ["png", "gif", "jpg", "jpeg"].contains($0.pathExtension.lowercased())
        }

        let total = supported.count
        guard total > 0 else { return }

        var newStickers: [Sticker] = []
        newStickers.reserveCapacity(total)

        for (i, fileURL) in supported.enumerated() {
            let rawExt = fileURL.pathExtension.lowercased()
            let ext = rawExt == "jpeg" ? "jpg" : rawExt
            let rawName = fileURL.deletingPathExtension().lastPathComponent
            let name = rawName
                .replacingOccurrences(of: "-", with: " ")
                .replacingOccurrences(of: "_", with: " ")

            let sticker = Sticker(name: name, fileExtension: ext)
            let destURL = stickersDir.appendingPathComponent("\(sticker.id.uuidString).\(ext)")

            try? fm.copyItem(at: fileURL, to: destURL)
            newStickers.append(sticker)

            if i % 100 == 0 {
                let progress = Double(i + 1) / Double(total)
                await MainActor.run { progressHandler(progress) }
            }
        }

        await MainActor.run {
            stickers.append(contentsOf: newStickers)
            saveMetadata()
            Self.sharedDefaults.set(true, forKey: seededKey)
            progressHandler(1.0)
        }
    }

    // MARK: - Sticker Operations

    func addSticker(name: String, tags: [String], folderID: UUID?, imageData: Data, fileExtension: String) {
        guard let stickersDir = stickersDirectory() else { return }
        let sticker = Sticker(name: name, tags: tags, folderID: folderID, fileExtension: fileExtension)
        let fileURL = stickersDir.appendingPathComponent("\(sticker.id.uuidString).\(fileExtension)")
        try? imageData.write(to: fileURL)
        stickers.append(sticker)
        saveMetadata()
    }

    func addSticker(name: String, tags: [String], folderID: UUID?, image: UIImage) {
        guard let data = image.pngData() else { return }
        addSticker(name: name, tags: tags, folderID: folderID, imageData: data, fileExtension: "png")
    }

    func deleteSticker(_ sticker: Sticker) {
        if let url = imageURL(for: sticker) {
            try? FileManager.default.removeItem(at: url)
        }
        stickers.removeAll { $0.id == sticker.id }
        saveMetadata()
    }

    func deleteStickers(at offsets: IndexSet, from list: [Sticker]) {
        let toRemove = offsets.map { list[$0] }
        for s in toRemove { deleteSticker(s) }
    }

    func moveSticker(_ sticker: Sticker, to folderID: UUID?) {
        if let index = stickers.firstIndex(where: { $0.id == sticker.id }) {
            stickers[index].folderID = folderID
            saveMetadata()
        }
    }

    func updateSticker(_ sticker: Sticker, name: String, tags: [String]) {
        if let index = stickers.firstIndex(where: { $0.id == sticker.id }) {
            stickers[index].name = name
            stickers[index].tags = tags
            saveMetadata()
        }
    }

    func stickers(in folderID: UUID?) -> [Sticker] {
        stickers.filter { $0.folderID == folderID }
    }

    func search(query: String) -> [Sticker] {
        guard !query.isEmpty else { return stickers }
        return stickers.filter { $0.matches(query: query) }
    }

    // MARK: - Folder Operations

    func addFolder(name: String, iconName: String = "folder.fill") {
        let folder = StickerFolder(name: name, iconName: iconName)
        folders.append(folder)
        saveFolders()
    }

    func deleteFolder(_ folder: StickerFolder) {
        for i in stickers.indices where stickers[i].folderID == folder.id {
            stickers[i].folderID = nil
        }
        saveMetadata()
        folders.removeAll { $0.id == folder.id }
        saveFolders()
    }

    func renameFolder(_ folder: StickerFolder, to name: String) {
        if let index = folders.firstIndex(where: { $0.id == folder.id }) {
            folders[index].name = name
            saveFolders()
        }
    }

    var unfiledStickerCount: Int {
        stickers.filter { $0.folderID == nil }.count
    }

    func stickerCount(in folder: StickerFolder) -> Int {
        stickers.filter { $0.folderID == folder.id }.count
    }
}
