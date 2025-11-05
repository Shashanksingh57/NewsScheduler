import Foundation
import Combine

@MainActor
class BackendService: ObservableObject {
    @Published var isConnected: Bool = false
    @Published var lastError: String?
    
    private let backendURLKey = "backendURL"
    private var backendURL: String {
        UserDefaults.standard.string(forKey: backendURLKey) ?? ""
    }
    
    init() {
        // Check connection status on initialization if URL is set
        if !backendURL.isEmpty {
            Task {
                await testConnection()
            }
        }
    }
    
    func getBackendURL() -> String {
        return backendURL
    }
    
    func updateBackendURL(_ url: String) {
        UserDefaults.standard.set(url, forKey: backendURLKey)
        lastError = nil
        isConnected = false
    }
    
    func testConnection() async {
        guard let url = URL(string: backendURL), !backendURL.isEmpty else {
            lastError = "Invalid URL"
            isConnected = false
            return
        }
        
        // Ensure URL has a scheme
        guard url.scheme != nil else {
            lastError = "URL must include http:// or https://"
            isConnected = false
            return
        }
        
        do {
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 5.0
            
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 200 {
                    isConnected = true
                    lastError = nil
                } else {
                    isConnected = false
                    lastError = "Server returned status code \(httpResponse.statusCode)"
                }
            } else {
                isConnected = false
                lastError = "Invalid response from server"
            }
        } catch let error as URLError {
            isConnected = false
            switch error.code {
            case .cannotFindHost:
                lastError = "Cannot find server at this address"
            case .cannotConnectToHost:
                lastError = "Cannot connect to server"
            case .timedOut:
                lastError = "Connection timed out"
            case .networkConnectionLost:
                lastError = "Network connection lost"
            default:
                lastError = "Connection error: \(error.localizedDescription)"
            }
        } catch {
            isConnected = false
            lastError = "Unexpected error: \(error.localizedDescription)"
        }
    }
    
    // MARK: - API Methods
    
    /// Fetch article recommendations from the backend server
    func fetchRecommendations(for topics: [String]) async throws -> [String] {
        guard let url = URL(string: backendURL + "/recommendations"), !backendURL.isEmpty else {
            throw BackendError.invalidURL
        }
        
        guard isConnected else {
            throw BackendError.notConnected
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10.0
        
        let body = ["topics": topics]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw BackendError.serverError(statusCode: httpResponse.statusCode)
        }
        
        let recommendations = try JSONDecoder().decode(RecommendationsResponse.self, from: data)
        return recommendations.articles
    }
    
    /// Submit reading history to the backend server
    func submitReadingHistory(_ item: ReadingHistoryItem) async throws {
        guard let url = URL(string: backendURL + "/reading-history"), !backendURL.isEmpty else {
            throw BackendError.invalidURL
        }
        
        guard isConnected else {
            throw BackendError.notConnected
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10.0
        
        request.httpBody = try JSONEncoder().encode(item)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 || httpResponse.statusCode == 201 else {
            throw BackendError.serverError(statusCode: httpResponse.statusCode)
        }
    }
    
    /// Fetch recommended articles from the backend server
    func fetchRecommendedArticles(for topics: [String]) async throws -> [Article] {
        guard let url = URL(string: backendURL + "/recommendations"), !backendURL.isEmpty else {
            throw BackendError.invalidURL
        }
        
        guard isConnected else {
            throw BackendError.notConnected
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10.0
        
        let body = ["topics": topics]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw BackendError.serverError(statusCode: httpResponse.statusCode)
        }
        
        let articlesResponse = try JSONDecoder().decode(ArticlesResponse.self, from: data)
        return articlesResponse.articles
    }
    
    /// Browse articles with optional filters
    func browseArticles(topic: String? = nil, source: String? = nil, search: String? = nil) async throws -> [Article] {
        var urlString = backendURL + "/articles"
        
        // Build query parameters
        var queryItems: [String] = []
        if let topic = topic, !topic.isEmpty {
            queryItems.append("topic=\(topic)")
        }
        if let source = source, !source.isEmpty {
            queryItems.append("source=\(source)")
        }
        if let search = search, !search.isEmpty {
            // URL encode the search query
            if let encodedSearch = search.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
                queryItems.append("search=\(encodedSearch)")
            }
        }
        
        if !queryItems.isEmpty {
            urlString += "?" + queryItems.joined(separator: "&")
        }
        
        guard let url = URL(string: urlString), !backendURL.isEmpty else {
            throw BackendError.invalidURL
        }
        
        guard isConnected else {
            throw BackendError.notConnected
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 10.0
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw BackendError.serverError(statusCode: httpResponse.statusCode)
        }
        
        let articlesResponse = try JSONDecoder().decode(ArticlesResponse.self, from: data)
        return articlesResponse.articles
    }
}

// MARK: - Supporting Types

enum BackendError: LocalizedError {
    case invalidURL
    case notConnected
    case invalidResponse
    case serverError(statusCode: Int)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid backend URL"
        case .notConnected:
            return "Not connected to backend server"
        case .invalidResponse:
            return "Invalid response from server"
        case .serverError(let statusCode):
            return "Server error: \(statusCode)"
        }
    }
}

struct RecommendationsResponse: Codable {
    let articles: [String]
}
