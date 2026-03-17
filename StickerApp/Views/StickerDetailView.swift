import SwiftUI

struct StickerDetailView: View {
    @EnvironmentObject var store: StickerStore
    @Environment(\.dismiss) var dismiss

    let sticker: Sticker
    @State private var editedName: String = ""
    @State private var editedTags: String = ""
    @State private var isEditing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    stickerImage
                    if isEditing { editingSection } else { detailSection }
                }
                .padding()
            }
            .navigationTitle(sticker.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isEditing ? "Save" : "Edit") {
                        if isEditing {
                            let tags = editedTags
                                .split(separator: ",")
                                .map { $0.trimmingCharacters(in: .whitespaces) }
                                .filter { !$0.isEmpty }
                            store.updateSticker(sticker, name: editedName, tags: tags)
                            isEditing = false
                            dismiss()
                        } else {
                            editedName = sticker.name
                            editedTags = sticker.tags.joined(separator: ", ")
                            isEditing = true
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var stickerImage: some View {
        if let url = store.imageURL(for: sticker) {
            if sticker.isGIF {
                AnimatedImageView(url: url)
                    .frame(maxHeight: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
            } else {
                FileImageView(url: url)
                    .frame(maxHeight: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
            }
        }
    }

    private var detailSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !sticker.tags.isEmpty {
                Text("Tags").font(.headline)
                FlowLayout(spacing: 8) {
                    ForEach(sticker.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.purple.opacity(0.15))
                            .foregroundStyle(.purple)
                            .clipShape(Capsule())
                    }
                }
            }

            if let folder = store.folders.first(where: { $0.id == sticker.folderID }) {
                HStack {
                    Image(systemName: folder.iconName)
                    Text(folder.name)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            Text("Added \(sticker.dateAdded.formatted(date: .abbreviated, time: .omitted))")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var editingSection: some View {
        VStack(spacing: 12) {
            TextField("Name", text: $editedName)
                .textFieldStyle(.roundedBorder)
            TextField("Tags (comma separated)", text: $editedTags)
                .textFieldStyle(.roundedBorder)
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (positions: [CGPoint], size: CGSize) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, totalHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0; y += rowHeight + spacing; rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            totalHeight = y + rowHeight
        }

        return (positions, CGSize(width: maxWidth, height: totalHeight))
    }
}
