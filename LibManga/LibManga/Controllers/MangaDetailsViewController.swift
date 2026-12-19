import UIKit
import Foundation

class MangaDetailsViewController: UIViewController {
    @IBOutlet private weak var coverImageView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var authorLabel: UILabel!
    @IBOutlet private weak var progressBarView: UIProgressView!
    @IBOutlet private weak var progressLabel: UILabel!
    @IBOutlet private weak var readButton: UIButton!
    @IBOutlet private weak var synopsisLabel: UILabel!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var genresLabel: UILabel!
    @IBOutlet private weak var langiageLabel: UILabel!
    @IBOutlet private weak var chaptersLabel: UILabel!
    @IBOutlet private weak var chaptersTableView: UITableView!
    private let api = MangaAPI()
    private var chapters: [Chapter] = []
    private var isLoadingChapters = false
    private var moreChapters = true
    var manga: Manga?
    private var savedProgress: ReadingProgress?
    private var pendingResume: ReadingProgress?
    override func viewDidLoad() {
        super.viewDidLoad()
        guard let manga = manga else {
            print("No manga received")
            return
        }
        chaptersTableView.dataSource = self
        chaptersTableView.delegate = self
        readButton.isEnabled = false
        configureUI(manga: manga)
        loadChapters()
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateReadingProgress()
        readButton.isEnabled = !chapters.isEmpty
    }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        pendingResume = nil
    }
    private func updateReadingProgress() {
        guard let manga = manga else { return }
        savedProgress = ReadingProgressManager.shared.getProgress(
            mangaID: manga.id
        )
        if let progress = savedProgress {
            progressBarView.progress = progress.progress
            let percentage = Int((progress.progress * 100).rounded())
            progressLabel.text = "\(percentage)%"
            readButton.setTitle("Continue", for: .normal)
        } else {
            progressBarView.progress = 0
            progressLabel.text = "0%"
            readButton.setTitle("Read", for: .normal)
        }
    }
    private func configureUI(manga: Manga) {
        navigationItem.title = manga.displayTitle
        titleLabel.text = manga.displayTitle
        authorLabel.text = manga.authorNames
        synopsisLabel.text = manga.displayDescription
        genresLabel.text = manga.genreNames
        langiageLabel.text = manga.displayLanguage
        let status = manga.attributes.status.capitalized
        if let year = manga.attributes.year {
            statusLabel.text = "\(status) · \(year)"
        } else {
            statusLabel.text = status
        }
        coverImageView.image = nil
        guard let url = manga.coverURL else { return }
        Task { [weak self] in
            do {
                let image = try await ImageLoader.shared.loadImage(
                    url: url
                )
                self?.coverImageView.image = image
            } catch {
                print("Cover loading error:", error)
            }
        }
    }
    private func loadChapters() {
        guard let manga = manga else { return }
        guard !isLoadingChapters, moreChapters else {
            return
        }
        isLoadingChapters = true
        Task {
            defer {
                isLoadingChapters = false
                if pendingResume != nil {
                    resumeIfPossible()
                }
            }
            do {
                let response = try await api.fetchChapters(
                    mangaID: manga.id,
                    language: "en",
                    limit: 100,
                    offset: chapters.count
                )
                chapters.append(contentsOf: response.data)
                moreChapters = chapters.count < response.total && !response.data.isEmpty
                chaptersLabel.text = "Chapters (\(response.total))"
                if chapters.isEmpty {
                    readButton.isEnabled = false
                    chaptersLabel.text = "No English chapters available"
                } else {
                    readButton.isEnabled = pendingResume == nil
                }
                chaptersTableView.reloadData()
            } catch {
                print("Chapter loading error:", error)
                pendingResume = nil
                readButton.isEnabled = !chapters.isEmpty
                if chapters.isEmpty {
                    chaptersLabel.text = "Failed to load chapters"
                }
            }
        }
    }
    private func resumeIfPossible() {
        guard let progress = pendingResume else { return }
        if let index = chapters.firstIndex(where: {
            $0.id == progress.chapterID
        }) {
            pendingResume = nil
            readButton.isEnabled = true
            performSegue(
                withIdentifier: "showReader",
                sender: index
            )
        } else if moreChapters {
            readButton.isEnabled = false
            loadChapters()
        } else {
            pendingResume = nil
            readButton.isEnabled = !chapters.isEmpty
            let alert = UIAlertController(
                title: "Chapter unavailable",
                message: "Your saved chapter is no longer available. Please select another chapter.",
                preferredStyle: .alert
            )
            alert.addAction(
                UIAlertAction(title: "OK", style: .default)
            )
            present(alert, animated: true)
        }
    }
    @IBAction private func readButtonTapped(_ sender: UIButton) {
        guard !chapters.isEmpty else { return }
            guard let progress = savedProgress else {
                performSegue(
                    withIdentifier: "showReader",
                    sender: 0
                )
                return
            }
            pendingResume = progress
            resumeIfPossible()
    }
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        super.prepare(for: segue, sender: sender)
        guard segue.identifier == "showReader" else {
            return
        }
        guard let destination = segue.destination
                as? ReaderViewController else {
            return
        }
        guard let selectedIndex = sender as? Int else {
            return
        }
        guard chapters.indices.contains(selectedIndex) else {
            return
        }
        destination.manga = manga
        destination.chapters = chapters
        destination.currentChapterIndex = selectedIndex
        let selectedChapter = chapters[selectedIndex]
        if let progress = savedProgress,
           progress.chapterID == selectedChapter.id {
            destination.currentPage = progress.currentPage
        } else {
            destination.currentPage = 1
        }
    }
}

extension MangaDetailsViewController: UITableViewDataSource,UITableViewDelegate {
    func tableView(_ tableView: UITableView,numberOfRowsInSection section: Int) -> Int {
        return chapters.count
    }
    func tableView(_ tableView: UITableView,cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: "ChapterCell",
            for: indexPath
        )
        let chapter = chapters[indexPath.row]
        let number = chapter.attributes.chapter
        let title = chapter.attributes.title
        let pages = chapter.attributes.pages
        var content = UIListContentConfiguration.subtitleCell()
        let chapterName = number.map { "Chapter \($0)" } ?? "Chapter"

        if let title = title, !title.isEmpty {
            content.text = "\(chapterName) — \(title)"
        } else {
            content.text = chapterName
        }
        content.secondaryText = "\(chapter.groupNames) · \(pages) pages"
        content.textProperties.font = .systemFont(
            ofSize: 16,
            weight: .semibold
        )
        content.secondaryTextProperties.color = .secondaryLabel
        cell.contentConfiguration = content
        return cell
    }

    func tableView(_ tableView: UITableView,willDisplay cell: UITableViewCell,forRowAt indexPath: IndexPath) {
        if indexPath.row >= chapters.count - 5 {
            loadChapters()
        }
    }
    func tableView(_ tableView: UITableView,didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let selectedIndex = indexPath.row
        performSegue(
            withIdentifier: "showReader",
            sender: selectedIndex
        )
    }
    
}
