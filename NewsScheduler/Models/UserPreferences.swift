import Foundation

enum NotificationPreset: String, CaseIterable, Codable {
    case standard = "Standard"
    case earlyBird = "Early Bird" 
    case nightOwl = "Night Owl"
    case workday = "Workday"
    case custom = "Custom"
    
    var timeSlots: [DateComponents] {
        switch self {
        case .standard:
            return [
                DateComponents(hour: 9, minute: 0),   // Morning
                DateComponents(hour: 12, minute: 0),  // Lunch
                DateComponents(hour: 15, minute: 0),  // Afternoon
                DateComponents(hour: 18, minute: 0)   // Evening
            ]
        case .earlyBird:
            return [
                DateComponents(hour: 7, minute: 0),   // Early Morning
                DateComponents(hour: 10, minute: 0),  // Mid Morning
                DateComponents(hour: 13, minute: 0),  // Lunch
                DateComponents(hour: 17, minute: 0)   // Evening
            ]
        case .nightOwl:
            return [
                DateComponents(hour: 11, minute: 0),  // Late Morning
                DateComponents(hour: 15, minute: 0),  // Afternoon
                DateComponents(hour: 19, minute: 0),  // Evening
                DateComponents(hour: 22, minute: 0)   // Night
            ]
        case .workday:
            return [
                DateComponents(hour: 8, minute: 30),  // Commute
                DateComponents(hour: 12, minute: 30), // Lunch Break
                DateComponents(hour: 17, minute: 30)  // Commute Home
            ]
        case .custom:
            return []
        }
    }
    
    var description: String {
        switch self {
        case .standard:
            return "Perfect balance throughout the day"
        case .earlyBird:
            return "For early risers who like morning updates"
        case .nightOwl:
            return "Later schedule for night people"
        case .workday:
            return "Optimized for busy work schedules"
        case .custom:
            return "Create your own schedule"
        }
    }
    
    var emoji: String {
        switch self {
        case .standard:
            return "🌅"
        case .earlyBird:
            return "🐦"
        case .nightOwl:
            return "🦉"
        case .workday:
            return "💼"
        case .custom:
            return "⚙️"
        }
    }
}

struct UserPreferences: Codable, Equatable {
    var selectedPreset: NotificationPreset
    var customTimeSlots: [DateComponents]
    var skipWeekends: Bool
    var doNotDisturbStart: DateComponents?
    var doNotDisturbEnd: DateComponents?
    var soundEnabled: Bool
    var repeatLastSelection: Bool
    var topicPriorities: [String: Int]
    
    var effectiveTimeSlots: [DateComponents] {
        if selectedPreset == .custom {
            return customTimeSlots.isEmpty ? NotificationPreset.standard.timeSlots : customTimeSlots
        } else {
            return selectedPreset.timeSlots
        }
    }
    
    init() {
        self.selectedPreset = .standard
        self.customTimeSlots = []
        self.skipWeekends = false
        self.doNotDisturbStart = DateComponents(hour: 21, minute: 0)
        self.doNotDisturbEnd = DateComponents(hour: 7, minute: 0)
        self.soundEnabled = true
        self.repeatLastSelection = false
        self.topicPriorities = [:]
    }
    
    func isInDoNotDisturbPeriod(for date: Date) -> Bool {
        guard let startComponents = doNotDisturbStart,
              let endComponents = doNotDisturbEnd else { return false }
        
        let calendar = Calendar.current
        let currentComponents = calendar.dateComponents([.hour, .minute], from: date)
        
        let currentMinutes = (currentComponents.hour ?? 0) * 60 + (currentComponents.minute ?? 0)
        let startMinutes = (startComponents.hour ?? 0) * 60 + (startComponents.minute ?? 0)
        let endMinutes = (endComponents.hour ?? 0) * 60 + (endComponents.minute ?? 0)
        
        if startMinutes < endMinutes {
            return currentMinutes >= startMinutes && currentMinutes <= endMinutes
        } else {
            return currentMinutes >= startMinutes || currentMinutes <= endMinutes
        }
    }
    
    func shouldSkip(date: Date) -> Bool {
        if !skipWeekends { return false }
        
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: date)
        return weekday == 1 || weekday == 7
    }
}