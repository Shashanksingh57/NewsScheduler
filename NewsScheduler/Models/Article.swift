//
//  Article.swift
//  NewsScheduler
//
//  Article model from backend API
//

import Foundation

struct Article: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let summary: String?
    let url: String
    let source: String
    let author: String?
    let publishedAt: String
    let imageUrl: String?
    let topics: [String]
    let keywords: [String]
    let score: Double?

    // Coding keys to match backend API response
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case summary
        case url
        case source
        case author
        case publishedAt = "published_at"
        case imageUrl = "image_url"
        case topics
        case keywords
        case score
    }

    // Computed property for formatted date
    var formattedDate: Date? {
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: publishedAt)
    }

    // Computed property for relative time
    var relativeTime: String {
        guard let date = formattedDate else { return "Recently" }

        let now = Date()
        let components = Calendar.current.dateComponents([.minute, .hour, .day], from: date, to: now)

        if let days = components.day, days > 0 {
            return days == 1 ? "1 day ago" : "\(days) days ago"
        } else if let hours = components.hour, hours > 0 {
            return hours == 1 ? "1 hour ago" : "\(hours) hours ago"
        } else if let minutes = components.minute, minutes > 0 {
            return minutes == 1 ? "1 minute ago" : "\(minutes) minutes ago"
        } else {
            return "Just now"
        }
    }

    // Get primary topic for display
    var primaryTopic: String {
        topics.first?.capitalized ?? "News"
    }

    // Get display summary (truncated if needed)
    var displaySummary: String {
        guard let summary = summary else { return "" }
        let maxLength = 150
        if summary.count > maxLength {
            return String(summary.prefix(maxLength)) + "..."
        }
        return summary
    }
}

// Response wrapper from API
struct ArticlesResponse: Codable {
    let success: Bool
    let count: Int
    let articles: [Article]
    let filters: FilterInfo?

    struct FilterInfo: Codable {
        let topic: String?
        let source: String?
        let search: String?
    }
}

// Mock data for previews
extension Article {
    static let mockArticle = Article(
        id: "mock-123",
        title: "Apple Announces New AI Features for iPhone",
        summary: "Apple has unveiled groundbreaking artificial intelligence capabilities that will transform how users interact with their devices, including advanced image recognition and natural language processing.",
        url: "https://example.com/article",
        source: "TechCrunch",
        author: "Jane Doe",
        publishedAt: ISO8601DateFormatter().string(from: Date().addingTimeInterval(-3600)),
        imageUrl: nil,
        topics: ["technology", "business"],
        keywords: ["apple", "ai", "iphone", "artificial intelligence"],
        score: 0.85
    )

    static let mockArticles: [Article] = [
        mockArticle,
        Article(
            id: "mock-124",
            title: "Tesla Unveils New Electric Vehicle Model",
            summary: "Tesla's latest electric vehicle promises longer range and faster charging capabilities.",
            url: "https://example.com/article2",
            source: "The Verge",
            author: "John Smith",
            publishedAt: ISO8601DateFormatter().string(from: Date().addingTimeInterval(-7200)),
            imageUrl: nil,
            topics: ["technology", "business"],
            keywords: ["tesla", "electric", "vehicle", "ev"],
            score: 0.72
        ),
        Article(
            id: "mock-125",
            title: "Scientists Discover New Treatment for Cancer",
            summary: "Researchers have made a breakthrough in cancer treatment using innovative gene therapy techniques.",
            url: "https://example.com/article3",
            source: "Scientific American",
            author: "Dr. Sarah Johnson",
            publishedAt: ISO8601DateFormatter().string(from: Date().addingTimeInterval(-14400)),
            imageUrl: nil,
            topics: ["science", "health"],
            keywords: ["cancer", "treatment", "gene therapy", "research"],
            score: 0.68
        )
    ]
}
