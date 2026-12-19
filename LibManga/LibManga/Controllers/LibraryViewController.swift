import UIKit

final class LibraryViewController: UIViewController {
    @IBOutlet private weak var libraryTableView: UITableView!
    private let api = MangaAPI()
    private let manager = ReadingProgressManager.shared
    private var history: [ReadingProgress] = []
    private var resumeTask: Task<Void, Never>?
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.title = "My Library"
        libraryTableView.delegate = self
        libraryTableView.dataSource = self
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadHistory()
    }
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        resumeTask?.cancel()
        resumeTask = nil
        libraryTableView.isUserInteractionEnabled = true
        navigationItem.prompt = nil
    }
    private func loadHistory() {
        history = manager.getAllProgress()
        navigationItem.prompt = history.isEmpty
            ? "No reading history yet"
            : nil

        libraryTableView.reloadData()
    }
    private func resumeReading(_ progress: ReadingProgress) {
        guard resumeTask == nil else { return }
        libraryTableView.isUserInteractionEnabled = false
        navigationItem.prompt = "Loading chapter..."
        resumeTask = Task { [weak self] in
            guard let self else { return }
            defer {
                if !Task.isCancelled {
                    self.resumeTask = nil
                    self.libraryTableView.isUserInteractionEnabled = true
                    self.navigationItem.prompt = nil
                }
            }

            do {
                let manga = try await self.api.fetchLibraryManga(
                    mangaID: progress.mangaID
                )
                try Task.checkCancellation()
                var chapters: [Chapter] = []
                var offset = 0
                while offset < 10_000 {
                    try Task.checkCancellation()
                    let response = try await self.api.fetchChapters(
                        mangaID: manga.id,
                        language: "en",
                        limit: min(100, 10_000 - offset),
                        offset: offset
                    )
                    try Task.checkCancellation()
                    guard !response.data.isEmpty else {
                        break
                    }

                    chapters.append(contentsOf: response.data)

                    if let index = chapters.firstIndex(
                        where: { $0.id == progress.chapterID }
                    ) {

                        let readerData = LibraryReaderData(
                            manga: manga,
                            chapters: chapters,
                            chapterIndex: index,
                            currentPage: max(1, progress.currentPage)
                        )

                        self.performSegue(
                            withIdentifier: "showLibraryReader",
                            sender: readerData
                        )

                        return
                    }

                    offset += response.data.count

                    if offset >= response.total {
                        break
                    }

                    try await Task.sleep(
                        nanoseconds: 250_000_000
                    )
                }

                self.showError(
                    message: "The saved chapter is unavailable."
                )

            } catch {
                guard !Task.isCancelled else { return }

                self.showError(
                    message: error.localizedDescription
                )
            }
        }
    }

    private func showError(message: String) {

        let alert = UIAlertController(
            title: "Unable to resume reading",
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "OK",
                style: .default
            )
        )

        present(alert, animated: true)
    }
    override func prepare(
        for segue: UIStoryboardSegue,
        sender: Any?
    ) {

        guard segue.identifier == "showLibraryReader",
              let reader = segue.destination as? ReaderViewController,
              let data = sender as? LibraryReaderData
        else {
            return
        }

        reader.manga = data.manga
        reader.chapters = data.chapters
        reader.currentChapterIndex = data.chapterIndex
        reader.currentPage = data.currentPage
    }
}

extension LibraryViewController: UITableViewDataSource {

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {
        return history.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: "LibraryCell",
            for: indexPath
        ) as? LibraryTableViewCell else {
            return UITableViewCell()
        }

        let progress = history[indexPath.row]

        cell.configure(with: progress)

        return cell
    }
    func tableView(
        _ tableView: UITableView,
        commit editingStyle: UITableViewCell.EditingStyle,
        forRowAt indexPath: IndexPath
    ) {

        guard editingStyle == .delete else { return }

        let progress = history[indexPath.row]

        manager.removeProgress(
            mangaID: progress.mangaID
        )

        history.remove(at: indexPath.row)

        tableView.deleteRows(
            at: [indexPath],
            with: .automatic
        )

        if history.isEmpty {
            navigationItem.prompt = "No reading history yet"
        }
    }

    func tableView(
        _ tableView: UITableView,
        titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath
    ) -> String? {
        return "Remove"
    }
}
extension LibraryViewController: UITableViewDelegate {

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {

        tableView.deselectRow(
            at: indexPath,
            animated: true
        )

        guard history.indices.contains(indexPath.row) else {
            return
        }

        let progress = history[indexPath.row]

        resumeReading(progress)
    }
}
