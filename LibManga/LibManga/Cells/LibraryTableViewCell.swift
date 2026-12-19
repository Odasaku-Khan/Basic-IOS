import UIKit
import Foundation

final class LibraryTableViewCell: UITableViewCell {

    @IBOutlet private weak var card: UIView!
    @IBOutlet private weak var cover: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var chapterLabel: UILabel!
    @IBOutlet private weak var progressBar: UIProgressView!
    @IBOutlet private weak var dateLabel: UILabel!

    private var coverTask: Task<Void, Never>?

    override func awakeFromNib() {
        super.awakeFromNib()

        card.layer.cornerRadius = 16
        card.layer.cornerCurve = .continuous

        cover.layer.cornerRadius = 9
        cover.clipsToBounds = true
    }

    override func prepareForReuse() {
        super.prepareForReuse()

        coverTask?.cancel()
        coverTask = nil

        cover.image = nil
        nameLabel.text = nil
        chapterLabel.text = nil
        dateLabel.text = nil
        progressBar.progress = 0
    }

    // MARK: - Configuration

    func configure(with item: ReadingProgress) {

        nameLabel.text = item.title

        let chapterNumber = item.chapterNumber ?? "—"

        chapterLabel.text =
            "Ch. \(chapterNumber) · Page \(item.currentPage) of \(item.totalPages)"

        progressBar.progress = item.progress

        let percentage = Int(
            (item.progress * 100).rounded()
        )

        let date = DateFormatter.localizedString(
            from: item.lastReadDate,
            dateStyle: .medium,
            timeStyle: .none
        )

        dateLabel.text = "\(percentage)% · \(date)"

        loadCover(url: item.coverURL)
    }

    // MARK: - Cover Loading

    private func loadCover(url: URL?) {

        coverTask?.cancel()

        cover.contentMode = .center
        cover.image = UIImage(systemName: "book.closed")

        guard let url else { return }

        coverTask = Task { [weak self] in

            do {
                let image = try await ImageLoader.shared.loadImage(
                    url: url
                )

                guard !Task.isCancelled else { return }

                self?.cover.contentMode = .scaleAspectFill
                self?.cover.image = image

            } catch {
                guard !Task.isCancelled else { return }

                print("Library cover error:", error)
            }
        }
    }
}
