import Foundation

struct MangaAPI {
    private let baseURL = "https://api.mangadex.org"
    private func performRequest<T: Decodable>(
        endpoint: String,
        queryItems: [URLQueryItem] = []
    ) async throws -> T {
        guard var components = URLComponents(
            string: baseURL + endpoint
        ) else {
            throw URLError(.badURL)
        }
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        guard let url = components.url else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.setValue(
            "LibManga/1.0 (iOS)",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )
        let (data, response) = try await URLSession.shared.data(
            for: request
        )
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw APIError.httpError(httpResponse.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
    func fetchManga(
        limit: Int = 20,
        offset: Int = 0,
        search: String = "",
        language: String = "en"
    ) async throws -> MangaResponse {
        var queryItems = [
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset)),
            URLQueryItem(name: "includes[]", value: "cover_art"),
            URLQueryItem(name: "includes[]", value: "author"),
            URLQueryItem(name: "includes[]", value: "artist"),
            URLQueryItem(
                name: "availableTranslatedLanguage[]",
                value: language
            ),
            URLQueryItem(
                name: "hasAvailableChapters",
                value: "true"
            ),
            URLQueryItem(
                name: "contentRating[]",
                value: "safe"
            )
        ]
        let title = search.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if title.isEmpty {
            queryItems.append(
                URLQueryItem(
                    name: "order[latestUploadedChapter]",
                    value: "desc"
                )
            )
        } else {
            queryItems.append(
                URLQueryItem(name: "title", value: title)
            )
            queryItems.append(
                URLQueryItem(
                    name: "order[relevance]",
                    value: "desc"
                )
            )
        }
        return try await performRequest(
            endpoint: "/manga",
            queryItems: queryItems
        )
    }
    func fetchLibraryManga(
        mangaID: String
    ) async throws -> Manga {

        let queryItems = [
            URLQueryItem(name: "includes[]", value: "cover_art"),
            URLQueryItem(name: "includes[]", value: "author"),
            URLQueryItem(name: "includes[]", value: "artist")
        ]

        let response: LibraryMangaResponse = try await performRequest(
            endpoint: "/manga/\(mangaID)",
            queryItems: queryItems
        )

        return response.data
    }
    func fetchChapters(
        mangaID: String,
        language: String = "en",
        limit: Int = 100,
        offset: Int = 0
    ) async throws -> ChapterResponse {

        let queryItems = [
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset)),
            URLQueryItem(
                name: "translatedLanguage[]",
                value: language
            ),
            URLQueryItem(
                name: "includes[]",
                value: "scanlation_group"
            ),
            URLQueryItem(name: "order[volume]", value: "asc"),
            URLQueryItem(name: "order[chapter]", value: "asc"),
            URLQueryItem(name: "includeExternalUrl", value: "0"),
            URLQueryItem(name: "includeEmptyPages", value: "0"),
            URLQueryItem(name: "includeFutureUpdates", value: "0"),
            URLQueryItem(name: "includeUnavailable", value: "0")
        ]

        return try await performRequest(
            endpoint: "/manga/\(mangaID)/feed",
            queryItems: queryItems
        )
    }
    func fetchChapterPages(
        chapterID: String
    ) async throws -> ChapterPagesResponse {

        return try await performRequest(
            endpoint: "/at-home/server/\(chapterID)"
        )
    }
}
