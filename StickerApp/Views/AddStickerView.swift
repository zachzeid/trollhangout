import SwiftUI
import PhotosUI

struct AddStickerView: View {
    @EnvironmentObject var store: StickerStore
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var tagsText = ""
    @State private var selectedFolder: UUID?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var selectedImageExt: String = "png"
    @State private var previewImage: UIImage?

    var body: some View {
        NavigationStack {
            Form {
                Section("Image") {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        if let previewImage {
                            Image(uiImage: previewImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            HStack {
                                Image(systemName: "photo.on.rectangle.angled")
                                Text("Choose from Photo Library")
                            }
                            .foregroundStyle(.purple)
                        }
                    }
                }

                Section("Details") {
                    TextField("Sticker Name", text: $name)
                    TextField("Tags (comma separated)", text: $tagsText)
                }

                Section("Folder") {
                    Picker("Folder", selection: $selectedFolder) {
                        Text("None").tag(UUID?.none)
                        ForEach(store.folders) { folder in
                            Label(folder.name, systemImage: folder.iconName)
                                .tag(Optional(folder.id))
                        }
                    }
                }
            }
            .navigationTitle("Add Sticker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveSticker() }
                        .disabled(name.isEmpty || selectedImageData == nil)
                        .bold()
                }
            }
            .onChange(of: selectedPhoto) { loadImage() }
        }
    }

    private func loadImage() {
        Task {
            guard let item = selectedPhoto,
                  let data = try? await item.loadTransferable(type: Data.self) else { return }
            // Detect if it's a GIF
            let ext: String
            if data.prefix(6).elementsEqual([0x47, 0x49, 0x46, 0x38, 0x39, 0x61]) ||
               data.prefix(6).elementsEqual([0x47, 0x49, 0x46, 0x38, 0x37, 0x61]) {
                ext = "gif"
            } else {
                ext = "png"
            }
            await MainActor.run {
                selectedImageData = data
                selectedImageExt = ext
                previewImage = UIImage(data: data)
            }
        }
    }

    private func saveSticker() {
        guard let data = selectedImageData else { return }
        let tags = tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        store.addSticker(name: name, tags: tags, folderID: selectedFolder,
                         imageData: data, fileExtension: selectedImageExt)
        dismiss()
    }
}
