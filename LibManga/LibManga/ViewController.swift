import UIKit

class ViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        let api = MangaAPI()

        Task {
            do {

                // MARK: - Fetch manga

                let mangaResponse = try await api.fetchManga()

                guard let manga = mangaResponse.data.first else {
                    print("No manga found")
                    return
                }

                print("===== MANGA =====")
                print("Title:", manga.displayTitle)
                print("Authors:", manga.authorNames)
                print("Manga ID:", manga.id)

                // MARK: - Fetch chapters

                let chapterResponse = try await api.fetchChapters(
                    mangaID: manga.id
                )

                print("===== CHAPTERS =====")
                print("Total chapters:", chapterResponse.total)
                print("Received chapters:", chapterResponse.data.count)

                guard let chapter = chapterResponse.data.first else {
                    print("No available chapters")
                    return
                }

                print("Chapter ID:", chapter.id)
                print("Chapter:", chapter.attributes.chapter ?? "Unknown")
                print("Title:", chapter.attributes.title ?? "Untitled")
                print("Translation group:", chapter.groupNames)
                print("Pages:", chapter.attributes.pages)

                // MARK: - Fetch chapter pages

                let pagesResponse = try await api.fetchChapterPages(
                    chapterID: chapter.id
                )

                let pageURLs = pagesResponse.pageURLs
                let dataSaverURLs = pagesResponse.dataSaverURLs

                print("===== CHAPTER PAGES =====")
                print("Original pages:", pageURLs.count)
                print("Data saver pages:", dataSaverURLs.count)

                guard let firstPageURL = dataSaverURLs.first else {
                    print("No data saver pages available")
                    return
                }

                print("First page URL:", firstPageURL.absoluteString)

                // MARK: - Download first page

                let image = try await ImageLoader.shared.loadImage(
                    url: firstPageURL
                )

                print("===== IMAGE =====")
                print("Width:", image.size.width)
                print("Height:", image.size.height)

                print("===== READING FLOW SUCCESSFUL =====")

            } catch {
                print("Error:", error)
            }
        }
    }
}
