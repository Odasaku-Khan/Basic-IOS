import Foundation

struct ChapterPagesResponse: Codable {

    let baseUrl: URL
    let chapter: ChapterPageData

    var pageURLs: [URL] {
        chapter.data.map { fileName in
            baseUrl
                .appendingPathComponent("data")
                .appendingPathComponent(chapter.hash)
                .appendingPathComponent(fileName)
        }
    }

    var dataSaverURLs: [URL] {
        chapter.dataSaver.map { fileName in
            baseUrl
                .appendingPathComponent("data-saver")
                .appendingPathComponent(chapter.hash)
                .appendingPathComponent(fileName)
        }
    }
}

struct ChapterPageData: Codable {
    let hash: String
    let data: [String]
    let dataSaver: [String]
}
