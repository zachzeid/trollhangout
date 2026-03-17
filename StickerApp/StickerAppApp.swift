import SwiftUI

@main
struct StickerAppApp: App {
    @StateObject private var store = StickerStore()
    @State private var seedingProgress: Double? = nil  // nil = done

    var body: some Scene {
        WindowGroup {
            if let progress = seedingProgress {
                SeedingView(progress: progress)
            } else {
                MainTabView()
                    .environmentObject(store)
                    .task {
                        guard !store.isSeeded else { return }
                        seedingProgress = 0
                        await store.seedEmojiLibrary { p in
                            seedingProgress = p
                        }
                        seedingProgress = nil
                    }
            }
        }
    }
}

struct SeedingView: View {
    let progress: Double

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "face.smiling.inverse")
                .font(.system(size: 64))
                .foregroundStyle(.purple)
            Text("Loading Emoji Library")
                .font(.title2.bold())
            Text("This only happens once")
                .foregroundStyle(.secondary)

            ProgressView(value: progress)
                .tint(.purple)
                .padding(.horizontal, 40)

            Text("\(Int(progress * 100))%")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
