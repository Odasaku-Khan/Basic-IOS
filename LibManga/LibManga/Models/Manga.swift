import Foundation

struct MangaResponse: Codable {
    let data: [Manga]
    let limit: Int
    let offset: Int
    let total: Int
}
struct Manga: Codable {
    let id: String
    let attributes: MangaAttributes
    let relationships: [MangaRelationship]
    var displayTitle: String {
        if let title = attributes.title["en"] {
            return title
        }
        if let altTitles = attributes.altTitles.compactMap({dictionary in dictionary["en"]}).first {
            return altTitles
        }
        if let russianTitle = attributes.title["ru"] {
            return russianTitle
        }else{
            return attributes.title.values.first ?? "Unknown Title"
        }
    }
    var authorNames: String {
        let authors = relationships.filter{ relationship in
            relationship.type == "author"
        }
        let names = authors.compactMap{ author in
            author.attributes?.name
        }
        if names.isEmpty {
            return "Unknown Author"
        }
        let final = names.joined(separator: ", ")
        return final
    }
    var coverURL: URL? {
        let fileName = self.relationships.first(where: { $0.type == "cover_art" })?.attributes?.fileName
        guard let fileNameValid = fileName else { return nil }
        let finalUrl = "https://uploads.mangadex.org/covers/\(self.id)/\(fileNameValid).256.jpg"
        return URL(string: finalUrl)
    }
}
struct MangaAttributes: Codable {
    let title: [String:String]
    let description: [String:String]
    let status: String
    let year: Int?
    let lastChapter: String?
    let altTitles: [[String: String]]
    let originalLanguage: String
    let contentRating: String
    let tags: [MangaTag]
    let availableTranslatedLanguages: [String?]
    let latestUploadedChapter: String?
}
struct MangaRelationship: Codable {
    let type: String
    let id: String
    let attributes: RelationshipAttributes?
}
struct RelationshipAttributes: Codable {
    let name: String?
    let fileName: String?
}
struct MangaTag: Codable {
    let id: String
    let attributes: TagAttributes
}
struct TagAttributes: Codable {
    let name: [String:String]
    let group: String
}
extension Manga {
    var displayDescription: String {
        let descriptions = attributes.description.mapValues {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let english = descriptions["en"], !english.isEmpty {
            return english
        }
        if let russian = descriptions["ru"], !russian.isEmpty {
            return russian
        }
        return descriptions.values.first(where: { !$0.isEmpty })
            ?? "No description available"
    }
    var genreNames: String {
        let genres = attributes.tags.filter { tag in
            tag.attributes.group == "genre"
        }
        let names = genres.compactMap { genre in
            genre.attributes.name["en"]
        }.filter { !$0.isEmpty }
        if names.isEmpty {
            return "Unknown genre"
        }
        return names.joined(separator: ", ")
    }
    var displayLanguage: String {
        let locale = Locale(identifier: "en")
        return locale.localizedString(
            forLanguageCode: attributes.originalLanguage
        ) ?? attributes.originalLanguage.uppercased()
    }
}
