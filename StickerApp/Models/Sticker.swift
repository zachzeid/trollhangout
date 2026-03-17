import Foundation

struct Sticker: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var tags: [String]
    var folderID: UUID?
    var fileExtension: String  // "png", "gif", "jpg"
    var dateAdded: Date

    init(id: UUID = UUID(), name: String, tags: [String] = [], folderID: UUID? = nil, fileExtension: String = "png", dateAdded: Date = Date()) {
        self.id = id
        self.name = name
        self.tags = tags
        self.folderID = folderID
        self.fileExtension = fileExtension
        self.dateAdded = dateAdded
    }

    var isGIF: Bool { fileExtension.lowercased() == "gif" }

    func imageURL(in containerURL: URL) -> URL {
        containerURL.appendingPathComponent("Stickers/\(id.uuidString).\(fileExtension)")
    }

    func matches(query: String) -> Bool {
        let lowered = query.lowercased()
        if name.lowercased().contains(lowered) { return true }
        if tags.contains(where: { $0.lowercased().contains(lowered) }) { return true }
        return false
    }
}
