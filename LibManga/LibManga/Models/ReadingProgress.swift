import Foundation

struct ReadingProgress: Codable {
    let mangaID: String
    let title: String
    let coverURL: URL?
    let chapterID: String
    let chapterNumber: String?
    let currentPage: Int
    let totalPages: Int
    let lastReadDate: Date
    var progress: Float {
        guard totalPages > 0 else {
            return 0
        }
        return min(max(Float(currentPage) / Float(totalPages), 0), 1)
    }
}
