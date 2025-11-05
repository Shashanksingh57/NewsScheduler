//
//  BackendService.swift
//  NewsScheduler
//
//  Service for communicating with the Mac Mini backend API
//

import Foundation

@MainActor
class BackendService: ObservableObject {
    // MARK: - Properties

    @Published var isConnected: Bool = false
    @Published var lastError: String?

    private var baseURL: URL? {
        guard let urlString = UserDefaults.standard.string(forKey: "backendURL") else {
            return URL(string: "http://localhost:5001")  // Default for testing
        }
        return URL(string: urlString)
    }

    // MARK: - API Methods

    /// Test connection to backend
    func testConnection() async -> Bool {
        guard let url = baseURL?.appendingPathComponent("/api/health") else {
            lastError = "Invalid backend URL"
            return false
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                lastError = "Server returned error status"
                isConnected = false
                return false
            }

            // Parse response to verify it's valid
            let decoder = JSONDecoder()
            _ = try decoder.decode(HealthResponse.self, from: data)

            isConnected = true
            lastError = nil
            return true
        } catch {
            lastError = error.localizedDescription
            isConnected = false
            return false
        }
    }

    /// Fetch recommended articles
    func fetchRecommendedArticles(limit: Int = 100) async throws -> [Article] {
        guard let url = baseURL?.appendingPathComponent("/api/articles/recommended") else {
            throw BackendError.invalidURL
        }

        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "limit", value: "\(limit)")]

        guard let finalURL = components.url else {
            throw BackendError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: finalURL)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendError.serverError
        }

        let decoder = JSONDecoder()
        let articlesResponse = try decoder.decode(ArticlesResponse.self, from: data)

        return articlesResponse.articles
    }

    /// Browse all articles with optional filtering
    func browseArticles(
        topic: String? = nil,
        source: String? = nil,
        search: String? = nil,
        limit: Int = 50
    ) async throws -> [Article] {
        guard let url = baseURL?.appendingPathComponent("/api/articles/browse") else {
            throw BackendError.invalidURL
        }

        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        var queryItems = [URLQueryItem(name: "limit", value: "\(limit)")]

        if let topic = topic {
            queryItems.append(URLQueryItem(name: "topic", value: topic))
        }
        if let source = source {
            queryItems.append(URLQueryItem(name: "source", value: source))
        }
        if let search = search {
            queryItems.append(URLQueryItem(name: "search", value: search))
        }

        components.queryItems = queryItems

        guard let finalURL = components.url else {
            throw BackendError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: finalURL)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendError.serverError
        }

        let decoder = JSONDecoder()
        let articlesResponse = try decoder.decode(ArticlesResponse.self, from: data)

        return articlesResponse.articles
    }

    /// Submit reading history to backend
    func submitReadingHistory(_ historyItem: ReadingHistoryItem) async throws {
        guard let url = baseURL?.appendingPathComponent("/api/reading-history") else {
            throw BackendError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let encoder = JSONEncoder()
        request.httpBody = try encoder.encode(historyItem)

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendError.serverError
        }
    }

    /// Get user statistics
    func fetchStatistics() async throws -> UserStatistics {
        guard let url = baseURL?.appendingPathComponent("/api/stats") else {
            throw BackendError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendError.serverError
        }

        let decoder = JSONDecoder()
        let statsResponse = try decoder.decode(StatisticsResponse.self, from: data)

        return statsResponse.userPreferences
    }

    /// Trigger manual article fetch (for testing)
    func triggerManualFetch() async throws {
        guard let url = baseURL?.appendingPathComponent("/api/fetch-now") else {
            throw BackendError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw BackendError.serverError
        }
    }

    // MARK: - Helper Methods

    func updateBackendURL(_ urlString: String) {
        UserDefaults.standard.set(urlString, forKey: "backendURL")
        isConnected = false
    }

    func getBackendURL() -> String {
        return UserDefaults.standard.string(forKey: "backendURL") ?? "http://localhost:5001"
    }
}

// MARK: - Response Models

struct HealthResponse: Codable {
    let status: String
    let timestamp: String
    let database: DatabaseStats?
    let schedulerRunning: Bool?

    enum CodingKeys: String, CodingKey {
        case status
        case timestamp
        case database
        case schedulerRunning = "scheduler_running"
    }

    struct DatabaseStats: Codable {
        let totalArticles: Int?
        let totalReads: Int?
        let latestArticleDate: String?
        let uniqueSources: Int?

        enum CodingKeys: String, CodingKey {
            case totalArticles = "total_articles"
            case totalReads = "total_reads"
            case latestArticleDate = "latest_article_date"
            case uniqueSources = "unique_sources"
        }
    }
}

struct StatisticsResponse: Codable {
    let success: Bool
    let database: DatabaseInfo?
    let userPreferences: UserStatistics

    enum CodingKeys: String, CodingKey {
        case success
        case database
        case userPreferences = "user_preferences"
    }

    struct DatabaseInfo: Codable {
        let totalArticles: Int
        let totalReads: Int

        enum CodingKeys: String, CodingKey {
            case totalArticles = "total_articles"
            case totalReads = "total_reads"
        }
    }
}

struct UserStatistics: Codable {
    let favoriteSources: [String: Int]
    let likedCount: Int
    let totalReads: Int
    let readingByHour: [String: Int]?

    enum CodingKeys: String, CodingKey {
        case favoriteSources = "favorite_sources"
        case likedCount = "liked_count"
        case totalReads = "total_reads"
        case readingByHour = "reading_by_hour"
    }
}

// MARK: - Errors

enum BackendError: LocalizedError {
    case invalidURL
    case serverError
    case decodingError
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid backend URL configuration"
        case .serverError:
            return "Server returned an error"
        case .decodingError:
            return "Failed to decode server response"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}
