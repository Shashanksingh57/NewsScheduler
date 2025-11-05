//
//  ArticleRow.swift
//  NewsScheduler
//
//  Reusable article row component for displaying articles in lists
//

import SwiftUI

struct ArticleRow: View {
    let article: Article
    let showScore: Bool

    init(article: Article, showScore: Bool = false) {
        self.article = article
        self.showScore = showScore
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header: Source and Time
            HStack {
                Text(article.source)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(4)

                Text(article.relativeTime)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                // Optional recommendation score
                if showScore, let score = article.score {
                    Text("\(Int(score * 100))%")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                }
            }

            // Article Title
            Text(article.title)
                .font(.headline)
                .lineLimit(3)
                .foregroundColor(.primary)

            // Summary
            if !article.displaySummary.isEmpty {
                Text(article.displaySummary)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            // Topics
            if !article.topics.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(article.topics, id: \.self) { topic in
                            TopicTag(topic: topic)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(uiColor: .systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Topic Tag Component

struct TopicTag: View {
    let topic: String

    var body: some View {
        Text(topic.capitalized)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundColor(topicColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(topicColor.opacity(0.15))
            .cornerRadius(8)
    }

    private var topicColor: Color {
        switch topic.lowercased() {
        case "technology":
            return .blue
        case "business":
            return .green
        case "science":
            return .purple
        case "health":
            return .pink
        case "sports":
            return .orange
        case "entertainment":
            return .red
        case "politics":
            return .indigo
        case "world":
            return .teal
        default:
            return .gray
        }
    }
}

// MARK: - Previews

struct ArticleRow_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 16) {
            // Without score
            ArticleRow(article: Article.mockArticle, showScore: false)

            // With score
            ArticleRow(article: Article.mockArticle, showScore: true)

            // Multiple topics
            ArticleRow(
                article: Article(
                    id: "preview-2",
                    title: "Breaking: Major Development in Climate Science",
                    summary: "Scientists discover new method for carbon capture.",
                    url: "https://example.com",
                    source: "Nature",
                    author: "Dr. Smith",
                    publishedAt: ISO8601DateFormatter().string(from: Date()),
                    imageUrl: nil,
                    topics: ["science", "world", "technology"],
                    keywords: ["climate", "science"],
                    score: 0.92
                ),
                showScore: true
            )
        }
        .padding()
        .background(Color(uiColor: .systemGroupedBackground))
        .previewLayout(.sizeThatFits)
    }
}
