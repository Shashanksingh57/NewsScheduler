import Foundation

struct DailySelection: Identifiable, Codable {
    let id: UUID
    let date: Date
    let selectedTopics: [Topic]
    let timeSlots: [TimeSlot]
    let isActive: Bool
    
    init(date: Date, selectedTopics: [Topic], timeSlots: [TimeSlot], isActive: Bool = true) {
        self.id = UUID()
        self.date = date
        self.selectedTopics = selectedTopics
        self.timeSlots = timeSlots
        self.isActive = isActive
    }
}

struct TimeSlot: Identifiable, Codable, Hashable {
    let id: UUID
    let time: DateComponents
    let label: String
    let assignedTopics: [Topic]
    let notificationID: String
    
    init(time: DateComponents, label: String, assignedTopics: [Topic] = [], notificationID: String = "") {
        self.id = UUID()
        self.time = time
        self.label = label
        self.assignedTopics = assignedTopics
        self.notificationID = notificationID.isEmpty ? "news-reminder-\(UUID().uuidString)" : notificationID
    }
    
    var displayTime: String {
        let hour = time.hour ?? 0
        let minute = time.minute ?? 0
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        
        let calendar = Calendar.current
        let date = calendar.date(from: DateComponents(hour: hour, minute: minute)) ?? Date()
        return formatter.string(from: date)
    }
}

extension TimeSlot {
    static let defaultTimeSlots: [TimeSlot] = [
        TimeSlot(time: DateComponents(hour: 9, minute: 0), label: "Morning Read"),
        TimeSlot(time: DateComponents(hour: 12, minute: 0), label: "Lunch Read"),
        TimeSlot(time: DateComponents(hour: 15, minute: 0), label: "Afternoon Break"),
        TimeSlot(time: DateComponents(hour: 18, minute: 0), label: "Evening Read")
    ]
}