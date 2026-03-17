import SwiftUI
import UIKit
import ImageIO

/// Displays a static image or animated GIF from a file URL.
/// Uses UIImageView under the hood so GIF animation works natively.
struct AnimatedImageView: UIViewRepresentable {
    let url: URL
    var contentMode: UIView.ContentMode = .scaleAspectFit

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = contentMode
        view.clipsToBounds = true
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        loadImage(into: view)
        return view
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {}

    private func loadImage(into imageView: UIImageView) {
        let url = self.url
        DispatchQueue.global(qos: .userInitiated).async {
            guard let data = try? Data(contentsOf: url) else { return }
            let image: UIImage?
            if url.pathExtension.lowercased() == "gif" {
                image = Self.animatedImage(from: data)
            } else {
                image = UIImage(data: data)
            }
            DispatchQueue.main.async { imageView.image = image }
        }
    }

    static func animatedImage(from data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 1 else {
            if let cg = CGImageSourceCreateImageAtIndex(source, 0, nil) {
                return UIImage(cgImage: cg)
            }
            return nil
        }

        var frames: [UIImage] = []
        var totalDuration = 0.0

        for i in 0..<count {
            guard let cg = CGImageSourceCreateImageAtIndex(source, i, nil) else { continue }
            frames.append(UIImage(cgImage: cg))
            let props = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [String: Any]
            let gif = props?[kCGImagePropertyGIFDictionary as String] as? [String: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double)
                     ?? (gif?[kCGImagePropertyGIFDelayTime as String] as? Double)
                     ?? 0.1
            totalDuration += max(delay, 0.02)
        }

        return UIImage.animatedImage(with: frames, duration: totalDuration)
    }
}

/// Async-loads a static image (non-GIF) from a file URL for use in SwiftUI.
struct FileImageView: View {
    let url: URL
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                Color.gray.opacity(0.1)
            }
        }
        .task(id: url) {
            guard image == nil else { return }
            image = await loadImage()
        }
    }

    private func loadImage() async -> UIImage? {
        await Task.detached(priority: .userInitiated) {
            guard let data = try? Data(contentsOf: url) else { return nil }
            return UIImage(data: data)
        }.value
    }
}
