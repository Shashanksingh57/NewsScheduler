import Foundation

class PersistenceManager: ObservableObject {
    static let shared = PersistenceManager()
    
    private let userDefaults = UserDefaults.standard
    
    private let preferencesKey = "user_preferences"
    private let dailySelectionsKey = "daily_selections"
    private let customTopicsKey = "custom_topics"
    
    private init() {}
    
    // MARK: - User Preferences
    
    func savePreferences(_ preferences: UserPreferences) {
        do {
            let data = try JSONEncoder().encode(preferences)
            userDefaults.set(data, forKey: preferencesKey)
        } catch {
            print("Failed to save preferences: \(error)")
        }
    }
    
    func loadPreferences() -> UserPreferences {
        guard let data = userDefaults.data(forKey: preferencesKey) else {
            return UserPreferences()
        }
        
        do {
            return try JSONDecoder().decode(UserPreferences.self, from: data)
        } catch {
            print("Failed to load preferences: \(error)")
            return UserPreferences()
        }
    }
    
    // MARK: - Daily Selections
    
    func saveDailySelection(_ selection: DailySelection) {
        var selections = loadDailySelections()
        
        if let index = selections.firstIndex(where: { 
            Calendar.current.isDate($0.date, inSameDayAs: selection.date)
        }) {
            selections[index] = selection
        } else {
            selections.append(selection)
        }
        
        // Keep only last 30 days
        let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        selections = selections.filter { $0.date >= thirtyDaysAgo }
        
        do {
            let data = try JSONEncoder().encode(selections)
            userDefaults.set(data, forKey: dailySelectionsKey)
        } catch {
            print("Failed to save daily selection: \(error)")
        }
    }
    
    func loadDailySelections() -> [DailySelection] {
        guard let data = userDefaults.data(forKey: dailySelectionsKey) else {
            return []
        }
        
        do {
            return try JSONDecoder().decode([DailySelection].self, from: data)
        } catch {
            print("Failed to load daily selections: \(error)")
            return []
        }
    }
    
    func getTodaySelection() -> DailySelection? {
        let today = Date()
        return loadDailySelections().first { 
            Calendar.current.isDate($0.date, inSameDayAs: today)
        }
    }
    
    func getLastSelection() -> DailySelection? {
        let selections = loadDailySelections().sorted { $0.date > $1.date }
        return selections.first
    }
    
    // MARK: - Custom Topics
    
    func saveCustomTopics(_ topics: [Topic]) {
        let customTopics = topics.filter { $0.isCustom }
        
        do {
            let data = try JSONEncoder().encode(customTopics)
            userDefaults.set(data, forKey: customTopicsKey)
        } catch {
            print("Failed to save custom topics: \(error)")
        }
    }
    
    func loadCustomTopics() -> [Topic] {
        guard let data = userDefaults.data(forKey: customTopicsKey) else {
            return []
        }
        
        do {
            return try JSONDecoder().decode([Topic].self, from: data)
        } catch {
            print("Failed to load custom topics: \(error)")
            return []
        }
    }
    
    func addCustomTopic(_ topic: Topic) {
        var customTopics = loadCustomTopics()
        customTopics.append(topic)
        saveCustomTopics(customTopics)
    }
    
    func removeCustomTopic(withId id: UUID) {
        var customTopics = loadCustomTopics()
        customTopics.removeAll { $0.id == id }
        saveCustomTopics(customTopics)
    }
    
    // MARK: - Utilities
    
    func clearAllData() {
        userDefaults.removeObject(forKey: preferencesKey)
        userDefaults.removeObject(forKey: dailySelectionsKey)
        userDefaults.removeObject(forKey: customTopicsKey)
    }
    
    func getAllTopics() -> [Topic] {
        var allTopics = Topic.predefinedTopics
        allTopics.append(contentsOf: loadCustomTopics())
        return allTopics
    }
}