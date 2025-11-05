import Foundation
import SwiftUI

enum TopicCategory: String, CaseIterable, Codable {
    case technology = "Technology"
    case business = "Business"
    case politics = "Politics"
    case science = "Science"
    case sports = "Sports"
    case entertainment = "Entertainment"
    case health = "Health"
    case travel = "Travel"
    case food = "Food"
    case arts = "Arts"
    
    var color: Color {
        switch self {
        case .technology:
            return .blue
        case .business:
            return .green
        case .politics:
            return .purple
        case .science:
            return .cyan
        case .sports:
            return .red
        case .entertainment:
            return .pink
        case .health:
            return .mint
        case .travel:
            return .orange
        case .food:
            return .yellow
        case .arts:
            return .indigo
        }
    }
    
    var subtitle: String {
        switch self {
        case .technology:
            return "Tech news & innovation"
        case .business:
            return "Markets & economy"
        case .politics:
            return "Government & policy"
        case .science:
            return "Research & discoveries"
        case .sports:
            return "Games & athletics"
        case .entertainment:
            return "Movies, TV & culture"
        case .health:
            return "Wellness & medical"
        case .travel:
            return "Places & adventures"
        case .food:
            return "Cooking & dining"
        case .arts:
            return "Culture & creativity"
        }
    }
}

struct Topic: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let icon: String
    let urlScheme: String
    let isCustom: Bool
    let priority: Int
    let category: TopicCategory
    
    init(name: String, icon: String, urlScheme: String, priority: Int = 3, category: TopicCategory, isCustom: Bool = false) {
        self.id = UUID()
        self.name = name
        self.icon = icon
        self.urlScheme = urlScheme
        self.isCustom = isCustom
        self.priority = priority
        self.category = category
    }
}

extension Topic {
    static let predefinedTopics: [Topic] = [
        Topic(name: "Technology", icon: "laptopcomputer", urlScheme: "applenews://topic/technology", priority: 4, category: .technology),
        Topic(name: "Business", icon: "chart.line.uptrend.xyaxis", urlScheme: "applenews://topic/business", priority: 5, category: .business),
        Topic(name: "Politics", icon: "building.columns", urlScheme: "applenews://topic/politics", priority: 3, category: .politics),
        Topic(name: "Science", icon: "atom", urlScheme: "applenews://topic/science", priority: 3, category: .science),
        Topic(name: "Sports", icon: "sportscourt", urlScheme: "applenews://topic/sports", priority: 2, category: .sports),
        Topic(name: "Entertainment", icon: "tv", urlScheme: "applenews://topic/entertainment", priority: 2, category: .entertainment),
        Topic(name: "Health", icon: "heart.fill", urlScheme: "applenews://topic/health", priority: 4, category: .health),
        Topic(name: "Travel", icon: "airplane", urlScheme: "applenews://topic/travel", priority: 2, category: .travel),
        Topic(name: "Food", icon: "fork.knife", urlScheme: "applenews://topic/food", priority: 2, category: .food),
        Topic(name: "Arts", icon: "paintbrush.fill", urlScheme: "applenews://topic/arts", priority: 3, category: .arts)
    ]
    
    static func createCustomTopic(name: String, searchQuery: String) -> Topic {
        let encodedQuery = searchQuery.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? searchQuery
        let urlScheme = "applenews://search?q=\(encodedQuery)"
        
        return Topic(
            name: name,
            icon: "magnifyingglass",
            urlScheme: urlScheme,
            priority: 3,
            category: .technology,
            isCustom: true
        )
    }
}