import Foundation
import UIKit

final class ImageLoader {
    static let shared = ImageLoader()
    private let cache = NSCache<NSURL, UIImage>()
    private init() {}
    func loadImage(url: URL) async throws -> UIImage {
        let cacheKey = url as NSURL
        if let cachedImage = cache.object(forKey: cacheKey) {
            return cachedImage
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.setValue(
            "LibManga/1.0 (iOS)",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue(
            "image/*",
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
        guard let image = UIImage(data: data) else {
            throw URLError(.cannotDecodeRawData)
        }
        
        cache.setObject(image, forKey: cacheKey)
        
        return image
    }
}
