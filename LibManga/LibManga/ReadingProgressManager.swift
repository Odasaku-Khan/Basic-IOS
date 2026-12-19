import Foundation

@MainActor
final class ReadingProgressManager {
    static let shared = ReadingProgressManager()
    private let defaults = UserDefaults.standard
    private let storageKey = "readingHistory"
    private init() {}
    func getAllProgress() -> [ReadingProgress] {
        return loadHistory() ?? []
    }
    func saveProgress(_ progress: ReadingProgress) {
        guard var history = loadHistory() else {
            return
        }
        history.removeAll { item in
            item.mangaID == progress.mangaID
        }
        history.append(progress)
        saveHistory(history)
    }
    func getProgress(mangaID: String) -> ReadingProgress? {
        let history = getAllProgress()
        return history.first { item in
            item.mangaID == mangaID
        }
    }
    func removeProgress(mangaID: String) {
        guard var history = loadHistory() else {
            return
        }
        history.removeAll { item in
            item.mangaID == mangaID
        }
        saveHistory(history)
    }
    private func loadHistory() -> [ReadingProgress]? {
        guard let storedValue = defaults.object(forKey: storageKey) else {
            return []
        }
        guard let data = storedValue as? Data else {
            print("Invalid reading history data type")
            return nil
        }
        do {
            let history = try JSONDecoder().decode(
                [ReadingProgress].self,
                from: data
            )
            return history.sorted { first, second in
                first.lastReadDate > second.lastReadDate
            }
        } catch {
            print("Reading history decoding error:", error)
            return nil
        }
    }
    private func saveHistory(_ history: [ReadingProgress]) {
        do {
            let data = try JSONEncoder().encode(history)
            defaults.set(data, forKey: storageKey)
        } catch {
            print("Reading history encoding error:", error)
        }
    }
}
