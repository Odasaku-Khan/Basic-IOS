import UIKit

class MangaCollectionViewCell: UICollectionViewCell {
    @IBOutlet private weak var coverImageView: UIImageView!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var titleLabel: UILabel!
    private var imageTask: Task<Void,Never>?
    
    func configure(manga:Manga) {
        imageTask?.cancel()
        imageTask = nil
        titleLabel.text = manga.displayTitle
        let status = manga.attributes.status.capitalized
        if let year = manga.attributes.year {
            statusLabel.text = "\(status) · (\(year))"
        }else{
            statusLabel.text = status
        }
        coverImageView.image = nil
        guard let url = manga.coverURL else {return}
        imageTask = Task { [weak self ] in
            do {
                let image = try await ImageLoader.shared.loadImage(url: url)
                guard !Task.isCancelled else {return }
                self?.coverImageView.image = image
            }catch {
                if !Task.isCancelled{
                    print("Image loading error:", error)
                }
            }
        }
    }
    override func prepareForReuse() {
        super.prepareForReuse()
        imageTask?.cancel()
        imageTask = nil
        coverImageView.image = nil
        titleLabel.text = nil
        statusLabel.text = nil

    }
}
