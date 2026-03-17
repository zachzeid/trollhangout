import UIKit
import Messages

class MessagesViewController: MSMessagesAppViewController {

    // MARK: - Data

    private let appGroupID = "group.com.stickerapp.shared"
    private var allStickers: [StickerMeta] = []
    private var folders: [FolderMeta] = []
    private var filteredStickers: [StickerMeta] = []
    private var stickersDir: URL?

    // Lazy cache — only create MSSticker when a cell is about to display
    private var stickerCache: [UUID: MSSticker] = [:]

    private var selectedFolderID: UUID? // nil = "All" sentinel handled by showingAllFolders
    private var showingAllFolders = true
    private var searchQuery = ""

    // MARK: - UI

    private let searchBar = UISearchBar()
    private let folderStrip = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())
    private let stickerGrid = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupSearchBar()
        setupFolderStrip()
        setupStickerGrid()
        setupConstraints()
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        loadData()
        applyFilters()
    }

    // MARK: - Data Loading

    private func loadData() {
        guard let defaults = UserDefaults(suiteName: appGroupID) else { return }
        let decoder = JSONDecoder()

        if let data = defaults.data(forKey: "saved_stickers"),
           let decoded = try? decoder.decode([StickerMeta].self, from: data) {
            allStickers = decoded
        }
        if let data = defaults.data(forKey: "saved_folders"),
           let decoded = try? decoder.decode([FolderMeta].self, from: data) {
            folders = decoded
        }

        stickersDir = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent("Stickers", isDirectory: true)
    }

    private func msSticker(for meta: StickerMeta) -> MSSticker? {
        if let cached = stickerCache[meta.id] { return cached }
        guard let dir = stickersDir else { return nil }
        let url = dir.appendingPathComponent("\(meta.id.uuidString).\(meta.fileExtension)")
        let sticker = try? MSSticker(contentsOfFileURL: url, localizedDescription: meta.name)
        stickerCache[meta.id] = sticker
        return sticker
    }

    // MARK: - Filtering

    private func applyFilters() {
        var result = allStickers

        if !showingAllFolders {
            result = result.filter { $0.folderID == selectedFolderID }
        }

        if !searchQuery.isEmpty {
            let q = searchQuery.lowercased()
            result = result.filter {
                $0.name.lowercased().contains(q) ||
                $0.tags.contains(where: { $0.lowercased().contains(q) })
            }
        }

        filteredStickers = result.sorted { $0.dateAdded > $1.dateAdded }
        stickerGrid.reloadData()
    }

    // MARK: - UI Setup

    private func setupSearchBar() {
        searchBar.placeholder = "Search stickers..."
        searchBar.delegate = self
        searchBar.searchBarStyle = .minimal
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(searchBar)
    }

    private func setupFolderStrip() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.estimatedItemSize = UICollectionViewFlowLayout.automaticSize
        layout.minimumInteritemSpacing = 8
        layout.sectionInset = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        folderStrip.collectionViewLayout = layout
        folderStrip.backgroundColor = .clear
        folderStrip.showsHorizontalScrollIndicator = false
        folderStrip.delegate = self
        folderStrip.dataSource = self
        folderStrip.register(FolderChipCell.self, forCellWithReuseIdentifier: FolderChipCell.reuseID)
        folderStrip.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(folderStrip)
    }

    private func setupStickerGrid() {
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: 90, height: 90)
        layout.minimumInteritemSpacing = 10
        layout.minimumLineSpacing = 10
        layout.sectionInset = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        stickerGrid.collectionViewLayout = layout
        stickerGrid.backgroundColor = .clear
        stickerGrid.delegate = self
        stickerGrid.dataSource = self
        stickerGrid.register(StickerCell.self, forCellWithReuseIdentifier: StickerCell.reuseID)
        stickerGrid.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stickerGrid)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            folderStrip.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 4),
            folderStrip.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            folderStrip.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            folderStrip.heightAnchor.constraint(equalToConstant: 36),

            stickerGrid.topAnchor.constraint(equalTo: folderStrip.bottomAnchor, constant: 8),
            stickerGrid.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            stickerGrid.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stickerGrid.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private var folderChips: [FolderChip] {
        var chips: [FolderChip] = [.all]
        folders.forEach { chips.append(.folder($0)) }
        chips.append(.unfiled)
        return chips
    }
}

// MARK: - Search

extension MessagesViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        searchQuery = searchText
        applyFilters()
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}

// MARK: - Collection View

extension MessagesViewController: UICollectionViewDelegate, UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        collectionView === folderStrip ? folderChips.count : filteredStickers.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if collectionView === folderStrip {
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: FolderChipCell.reuseID, for: indexPath) as! FolderChipCell
            let chip = folderChips[indexPath.item]
            let isSelected: Bool
            switch chip {
            case .all:       isSelected = showingAllFolders
            case .folder(let f): isSelected = !showingAllFolders && selectedFolderID == f.id
            case .unfiled:   isSelected = !showingAllFolders && selectedFolderID == nil
            }
            cell.configure(chip: chip, isSelected: isSelected)
            return cell
        }

        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: StickerCell.reuseID, for: indexPath) as! StickerCell
        let meta = filteredStickers[indexPath.item]
        cell.configure(with: msSticker(for: meta))
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard collectionView === folderStrip else { return }
        switch folderChips[indexPath.item] {
        case .all:
            showingAllFolders = true
            selectedFolderID = nil
        case .folder(let f):
            showingAllFolders = false
            selectedFolderID = f.id
        case .unfiled:
            showingAllFolders = false
            selectedFolderID = nil
        }
        folderStrip.reloadData()
        applyFilters()
    }
}

// MARK: - Lightweight models

struct StickerMeta: Codable {
    let id: UUID
    var name: String
    var tags: [String]
    var folderID: UUID?
    var fileExtension: String
    var dateAdded: Date
}

struct FolderMeta: Codable {
    let id: UUID
    var name: String
    var iconName: String
    var dateCreated: Date
}

// MARK: - Folder Chip

enum FolderChip {
    case all, folder(FolderMeta), unfiled

    var title: String {
        switch self {
        case .all: return "All"
        case .folder(let f): return f.name
        case .unfiled: return "Unfiled"
        }
    }
}

// MARK: - Folder Chip Cell

class FolderChipCell: UICollectionViewCell {
    static let reuseID = "FolderChipCell"
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(label)
        contentView.layer.cornerRadius = 14
        contentView.layer.masksToBounds = true
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            label.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(chip: FolderChip, isSelected: Bool) {
        label.text = chip.title
        contentView.backgroundColor = isSelected ? .systemPurple : .systemGray5
        label.textColor = isSelected ? .white : .label
    }
}

// MARK: - Sticker Cell

class StickerCell: UICollectionViewCell {
    static let reuseID = "StickerCell"
    private var stickerView: MSStickerView?

    func configure(with sticker: MSSticker?) {
        stickerView?.removeFromSuperview()
        guard let sticker else { return }
        let sv = MSStickerView(frame: contentView.bounds, sticker: sticker)
        sv.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        sv.startAnimating()
        contentView.addSubview(sv)
        stickerView = sv
    }
}
