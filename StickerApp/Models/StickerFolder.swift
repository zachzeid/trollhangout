import Foundation

struct StickerFolder: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var iconName: String
    var dateCreated: Date

    init(id: UUID = UUID(), name: String, iconName: String = "folder.fill", dateCreated: Date = Date()) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.dateCreated = dateCreated
    }
}
