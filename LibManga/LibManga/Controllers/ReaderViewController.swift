import UIKit

class ReaderViewController: UIViewController {
    @IBOutlet private weak var pageImageView: UIImageView!
    @IBOutlet private weak var readerScrollView: UIScrollView!
    @IBOutlet private weak var imageHeightConstraint: NSLayoutConstraint!
    @IBOutlet private weak var pageCounterButton: UIButton!
    var manga: Manga?
    var chapters: [Chapter] = []
    var currentChapterIndex: Int = 0
    var currentPage: Int = 1
    private var pageURLs: [URL] = []
    private let api = MangaAPI()
    private var imageTask: Task<Void, Never>?
    private var chapterTask: Task<Void, Never>?
    override func viewDidLoad() {
        super.viewDidLoad()
        readerScrollView.showsVerticalScrollIndicator = false
        readerScrollView.showsHorizontalScrollIndicator = false
        readerScrollView.backgroundColor = .black
        readerScrollView.isDirectionalLockEnabled = true
        pageImageView.contentMode = .scaleAspectFit
        view.gestureRecognizers?.forEach { gesture in
            if let swipe = gesture as? UISwipeGestureRecognizer {
                swipe.delegate = self
            }
        }
        loadChapter()
    }
    private func updateImageHeight() {
        guard let image = pageImageView.image else {
            return
        }
        let scrollWidth = readerScrollView.bounds.width
        guard scrollWidth > 0, image.size.width > 0 else {return}
        let aspectRatio = image.size.height / image.size.width
        let calculatedHeight = scrollWidth * aspectRatio
        if imageHeightConstraint.constant != calculatedHeight {
            imageHeightConstraint.constant = calculatedHeight
        }
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateImageHeight()
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        if #available(iOS 26.0, *) {
            let gesture = navigationController?
                .interactiveContentPopGestureRecognizer

            previousPopGestureState = gesture?.isEnabled
            gesture?.isEnabled = false
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)

        if #available(iOS 26.0, *),
           let previousState = previousPopGestureState {

            navigationController?
                .interactiveContentPopGestureRecognizer?
                .isEnabled = previousState
        }
    }
    private func loadChapter() {
        guard chapters.indices.contains(currentChapterIndex) else {
            return
        }
        let chapter = chapters[currentChapterIndex]
        chapterTask?.cancel()
        imageTask?.cancel()
        pageURLs.removeAll()
        pageImageView.image = nil
        pageCounterButton.isEnabled = false
        if let number = chapter.attributes.chapter {
            navigationItem.title = "Chapter \(number)"
        } else {
            navigationItem.title = chapter.attributes.title ?? "Chapter"
        }
        chapterTask = Task {
            do {
                let response = try await api.fetchChapterPages(
                    chapterID: chapter.id
                )
                guard !Task.isCancelled else { return }
                let dataSaverURLs = response.dataSaverURLs
                if !dataSaverURLs.isEmpty {
                    pageURLs = dataSaverURLs
                } else {
                    pageURLs = response.pageURLs
                }
                guard !pageURLs.isEmpty else {
                    pageCounterButton.setTitle("No pages", for: .normal)
                    return
                }
                currentPage = min(max(currentPage, 1), pageURLs.count)
                pageCounterButton.isEnabled = true
                showPage()
            } catch {
                guard !Task.isCancelled else { return }
                print("Chapter loading error:", error)
                pageCounterButton.setTitle(
                    "Loading failed",
                    for: .normal
                )
            }
        }
    }
    private func showPage() {
        let index = currentPage - 1
        guard pageURLs.indices.contains(index) else {return}
        imageTask?.cancel()
        let url = pageURLs[index]
        pageImageView.image = nil
        readerScrollView.setContentOffset(
            CGPoint(
                x: 0,
                y: -readerScrollView.adjustedContentInset.top
            ),
            animated: false
        )
        pageCounterButton.setTitle(
            "\(currentPage) / \(pageURLs.count)",
            for: .normal
        )
        imageTask = Task { [weak self] in
            do {
                let image = try await ImageLoader.shared.loadImage(
                    url: url
                )
                guard !Task.isCancelled, let self = self else {
                    return
                }
                self.pageImageView.image = image
                self.saveReadingProgress()
                self.updateImageHeight()
                self.view.layoutIfNeeded()
                self.readerScrollView.setContentOffset(
                    CGPoint(
                        x: 0,
                        y: -self.readerScrollView.adjustedContentInset.top
                    ),
                    animated: false
                )
            } catch {
                guard !Task.isCancelled else { return }
                print("Page loading error:", error)
            }
        }
    }
    private func saveReadingProgress() {
        guard let manga = manga else { return }
        guard chapters.indices.contains(currentChapterIndex) else {return}
        guard !pageURLs.isEmpty,currentPage >= 1,currentPage <= pageURLs.count else {
            return
        }
        let chapter = chapters[currentChapterIndex]
        let progress = ReadingProgress(
            mangaID: manga.id,
            title: manga.displayTitle,
            coverURL: manga.coverURL,
            chapterID: chapter.id,
            chapterNumber: chapter.attributes.chapter,
            currentPage: currentPage,
            totalPages: pageURLs.count,
            lastReadDate: Date()
        )
        ReadingProgressManager.shared.saveProgress(progress)
    }
    @IBAction private func nextPage(_ sender: UISwipeGestureRecognizer) {
            guard currentPage < pageURLs.count else { return }
            currentPage += 1
            showPage()
    }
    private var previousPopGestureState: Bool?
    @IBAction private func previousPage(_ sender: UISwipeGestureRecognizer) {
            guard currentPage > 1 else { return }
            currentPage -= 1
            showPage()
    }
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        super.prepare(for: segue, sender: sender)
        guard segue.identifier == "showJumpToPage" else {
            return
        }
        guard let destination = segue.destination
                as? JumpToPageViewController else {
            return
        }
        destination.pageCount = pageURLs.count
        destination.currentPage = currentPage
        destination.chapterTitle = navigationItem.title ?? "Chapter"
        destination.delegate = self
    }
}
extension ReaderViewController: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        return gestureRecognizer is UISwipeGestureRecognizer
            && otherGestureRecognizer === readerScrollView.panGestureRecognizer
    }
}
extension ReaderViewController: JumpToPageDelegate {
    func jumpToPage(didSelectPage page: Int) {
        guard page >= 1, page <= pageURLs.count else {
            return
        }
        currentPage = page
        showPage()
    }
}
