import Foundation

struct ChapterResponse: Codable {
    let data: [Chapter]
    let limit: Int
    let offset: Int
    let total: Int
}

struct Chapter: Codable {
    let id: String
    let attributes: ChapterAttributes
    let relationships: [MangaRelationship]

    var groupNames: String {

        let groups = relationships.filter { relationship in
            relationship.type == "scanlation_group"
        }

        let names = groups.compactMap { group in
            group.attributes?.name
        }

        if names.isEmpty {
            return "Unknown Group"
        }

        return names.joined(separator: ", ")
    }
}

struct ChapterAttributes: Codable {
    let title: String?
    let volume: String?
    let chapter: String?
    let pages: Int
    let translatedLanguage: String
    let publishAt: String
    let externalUrl: String?
}
