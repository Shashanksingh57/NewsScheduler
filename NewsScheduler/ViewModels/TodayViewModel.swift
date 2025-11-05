import Foundation
import Combine

@MainActor
class TodayViewModel: ObservableObject {
    @Published var availableTopics: [Topic] = []
    @Published var selectedTopics: Set<UUID> = []
    @Published var isScheduling = false
    @Published var schedulingResult: SchedulingResult?
    @Published var showingScheduleSuccess = false
    @Published var showingPresetSelection = false
    @Published var selectedPreset: NotificationPreset = .standard
    @Published var customTimeSlots: [DateComponents] = []
    
    private let persistenceManager = PersistenceManager.shared
    private let notificationService = NotificationService.shared
    
    enum SchedulingResult: Equatable {
        case success
        case failed(String)
        case permissionDenied
    }
    
    init() {
        loadTopics()
        loadTodaySelection()
        loadPreferences()
        print("✅ TodayViewModel initialized with \(availableTopics.count) topics")
    }
    
    func loadTopics() {
        availableTopics = persistenceManager.getAllTopics()
        print("📚 Loaded \(availableTopics.count) topics")
    }
    
    func loadTodaySelection() {
        if let todaySelection = persistenceManager.getTodaySelection() {
            selectedTopics = Set(todaySelection.selectedTopics.map { $0.id })
        } else {
            selectedTopics = []
        }
    }
    
    func toggleTopicSelection(_ topic: Topic) {
        if selectedTopics.contains(topic.id) {
            selectedTopics.remove(topic.id)
        } else {
            selectedTopics.insert(topic.id)
        }
    }
    
    func isTopicSelected(_ topic: Topic) -> Bool {
        selectedTopics.contains(topic.id)
    }
    
    var selectedTopicsList: [Topic] {
        availableTopics.filter { selectedTopics.contains($0.id) }
    }
    
    var canSchedule: Bool {
        !selectedTopics.isEmpty && !isScheduling
    }
    
    func loadPreferences() {
        let preferences = persistenceManager.loadPreferences()
        selectedPreset = preferences.selectedPreset
        customTimeSlots = preferences.customTimeSlots
    }
    
    func savePreferences() {
        var preferences = persistenceManager.loadPreferences()
        preferences.selectedPreset = selectedPreset
        preferences.customTimeSlots = customTimeSlots
        persistenceManager.savePreferences(preferences)
    }
    
    func startSchedulingFlow() {
        showingPresetSelection = true
    }
    
    func scheduleMyDay() async {
        guard canSchedule else { return }
        
        isScheduling = true
        defer { isScheduling = false }
        
        savePreferences()
        
        let preferences = persistenceManager.loadPreferences()
        let effectiveTimeSlots = preferences.effectiveTimeSlots
        let timeSlots = effectiveTimeSlots.map { timeComponent in
            TimeSlot(time: timeComponent, label: getLabelForTime(timeComponent))
        }
        
        let today = Date()
        
        let dailySelection = DailySelection(
            date: today,
            selectedTopics: selectedTopicsList,
            timeSlots: timeSlots
        )
        
        let success = await notificationService.scheduleDailyNotifications(
            for: dailySelection,
            preferences: preferences
        )
        
        if success {
            persistenceManager.saveDailySelection(dailySelection)
            schedulingResult = .success
            showingScheduleSuccess = true
        } else {
            if notificationService.authorizationStatus == .denied {
                schedulingResult = .permissionDenied
            } else {
                schedulingResult = .failed("Failed to schedule notifications. Please try again.")
            }
        }
    }
    
    private func getLabelForTime(_ timeComponent: DateComponents) -> String {
        let hour = timeComponent.hour ?? 0
        
        switch hour {
        case 5..<10:
            return "Morning Read"
        case 10..<14:
            return "Midday Read"
        case 14..<18:
            return "Afternoon Read"
        case 18..<22:
            return "Evening Read"
        default:
            return "Night Read"
        }
    }
    
    func clearSelection() {
        selectedTopics.removeAll()
    }
    
    func selectQuickPreset(_ preset: QuickPreset) {
        selectedTopics = Set(preset.topics.map { $0.id })
    }
    
    func addCustomTopic(name: String, searchQuery: String) {
        let customTopic = Topic.createCustomTopic(name: name, searchQuery: searchQuery)
        persistenceManager.addCustomTopic(customTopic)
        loadTopics()
    }
    
    func removeCustomTopic(_ topic: Topic) {
        guard topic.isCustom else { return }
        persistenceManager.removeCustomTopic(withId: topic.id)
        selectedTopics.remove(topic.id)
        loadTopics()
    }
}

struct QuickPreset {
    let name: String
    let topics: [Topic]
    
    static let weekdayMix = QuickPreset(
        name: "Weekday Mix",
        topics: [
            Topic.predefinedTopics.first { $0.name == "Business" }!,
            Topic.predefinedTopics.first { $0.name == "Technology" }!,
            Topic.predefinedTopics.first { $0.name == "Politics" }!
        ]
    )
    
    static let weekendReading = QuickPreset(
        name: "Weekend Reading",
        topics: [
            Topic.predefinedTopics.first { $0.name == "Entertainment" }!,
            Topic.predefinedTopics.first { $0.name == "Travel" }!,
            Topic.predefinedTopics.first { $0.name == "Food" }!,
            Topic.predefinedTopics.first { $0.name == "Arts" }!
        ]
    )
    
    static let quickUpdate = QuickPreset(
        name: "Quick Update",
        topics: [
            Topic.predefinedTopics.first { $0.name == "Business" }!,
            Topic.predefinedTopics.first { $0.name == "Technology" }!
        ]
    )
    
    static let all: [QuickPreset] = [weekdayMix, weekendReading, quickUpdate]
}