//
//  ReadingHistoryItem.swift
//  NewsScheduler
//
//  Model for tracking articles read by the user
//

import Foundation

struct ReadingHistoryItem: Codable, Identifiable {
    let id: UUID
    let articleId: String?
    let articleTitle: String
    let articleUrl: String?
    let source: String?
    let timestamp: Date
    let liked: Bool
    let openedFromApp: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case articleId = "article_id"
        case articleTitle = "article_title"
        case articleUrl = "article_url"
        case source
        case timestamp
        case liked
        case openedFromApp = "opened_from_app"
    }

    init(
        id: UUID = UUID(),
        articleId: String? = nil,
        articleTitle: String,
        articleUrl: String? = nil,
        source: String? = nil,
        timestamp: Date = Date(),
        liked: Bool = false,
        openedFromApp: Bool = true
    ) {
        self.id = id
        self.articleId = articleId
        self.articleTitle = articleTitle
        self.articleUrl = articleUrl
        self.source = source
        self.timestamp = timestamp
        self.liked = liked
        self.openedFromApp = openedFromApp
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        articleId = try container.decodeIfPresent(String.self, forKey: .articleId)
        articleTitle = try container.decode(String.self, forKey: .articleTitle)
        articleUrl = try container.decodeIfPresent(String.self, forKey: .articleUrl)
        source = try container.decodeIfPresent(String.self, forKey: .source)
        liked = try container.decodeIfPresent(Bool.self, forKey: .liked) ?? false
        openedFromApp = try container.decodeIfPresent(Bool.self, forKey: .openedFromApp) ?? true

        // Handle timestamp - might come as string or date
        if let timestampString = try? container.decode(String.self, forKey: .timestamp) {
            let formatter = ISO8601DateFormatter()
            timestamp = formatter.date(from: timestampString) ?? Date()
        } else {
            timestamp = try container.decodeIfPresent(Date.self, forKey: .timestamp) ?? Date()
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encodeIfPresent(id, forKey: .id)
        try container.encodeIfPresent(articleId, forKey: .articleId)
        try container.encode(articleTitle, forKey: .articleTitle)
        try container.encodeIfPresent(articleUrl, forKey: .articleUrl)
        try container.encodeIfPresent(source, forKey: .source)

        // Encode timestamp as ISO8601 string
        let formatter = ISO8601DateFormatter()
        try container.encode(formatter.string(from: timestamp), forKey: .timestamp)

        try container.encode(liked, forKey: .liked)
        try container.encode(openedFromApp, forKey: .openedFromApp)
    }

    // Convert Article to ReadingHistoryItem
    static func from(article: Article, liked: Bool = false) -> ReadingHistoryItem {
        return ReadingHistoryItem(
            articleId: article.id,
            articleTitle: article.title,
            articleUrl: article.url,
            source: article.source,
            timestamp: Date(),
            liked: liked,
            openedFromApp: true
        )
    }
}
