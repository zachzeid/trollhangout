import UIKit
import Messages

class MessagesViewController: MSMessagesAppViewController {

    private var browserViewController: StickerBrowserVC!

    override func viewDidLoad() {
        super.viewDidLoad()
        browserViewController = StickerBrowserVC(stickerSize: .regular)
        addChild(browserViewController)
        view.addSubview(browserViewController.view)
        browserViewController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            browserViewController.view.topAnchor.constraint(equalTo: view.topAnchor),
            browserViewController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            browserViewController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            browserViewController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        browserViewController.didMove(toParent: self)
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        browserViewController.loadStickers()
    }
}

class StickerBrowserVC: MSStickerBrowserViewController {

    private var stickers: [MSSticker] = []

    func loadStickers() {
        stickers.removeAll()

        let appGroupID = "group.com.stickerapp.shared"
        guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else { return }
        let stickersDir = containerURL.appendingPathComponent("Stickers", isDirectory: true)

        guard let files = try? FileManager.default.contentsOfDirectory(at: stickersDir, includingPropertiesForKeys: nil) else { return }

        for fileURL in files where fileURL.pathExtension == "png" {
            if let sticker = try? MSSticker(contentsOfFileURL: fileURL, localizedDescription: fileURL.deletingPathExtension().lastPathComponent) {
                stickers.append(sticker)
            }
        }

        stickerBrowserView.reloadData()
    }

    override func numberOfStickers(in stickerBrowserView: MSStickerBrowserView) -> Int {
        return stickers.count
    }

    override func stickerBrowserView(_ stickerBrowserView: MSStickerBrowserView, stickerAt index: Int) -> MSSticker {
        return stickers[index]
    }
}
