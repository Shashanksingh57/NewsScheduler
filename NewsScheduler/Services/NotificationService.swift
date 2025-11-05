import Foundation
import UserNotifications

class NotificationService: ObservableObject {
    static let shared = NotificationService()
    
    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined
    
    private init() {
        checkAuthorizationStatus()
    }
    
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            )
            
            await MainActor.run {
                self.authorizationStatus = granted ? .authorized : .denied
            }
            
            return granted
        } catch {
            print("Failed to request notification authorization: \(error)")
            return false
        }
    }
    
    func checkAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorizationStatus = settings.authorizationStatus
            }
        }
    }
    
    func scheduleNotification(
        id: String,
        title: String,
        body: String,
        date: Date,
        topics: [Topic]
    ) async -> Bool {
        
        guard authorizationStatus == .authorized else {
            return await requestAuthorization()
        }
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = UNNotificationSound.default
        
        let urlString = DeepLinkBuilder.shared.buildURL(for: topics)?.absoluteString ?? "applenews://"
        content.userInfo = [
            "url": urlString,
            "topics": topics.map { $0.name },
            "topicIds": topics.map { $0.id.uuidString }
        ]
        
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        
        do {
            try await UNUserNotificationCenter.current().add(request)
            return true
        } catch {
            print("Failed to schedule notification: \(error)")
            return false
        }
    }
    
    func cancelNotification(withId id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
    
    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
    
    func getPendingNotifications() async -> [UNNotificationRequest] {
        return await UNUserNotificationCenter.current().pendingNotificationRequests()
    }
    
    func scheduleDailyNotifications(
        for selection: DailySelection,
        preferences: UserPreferences
    ) async -> Bool {
        
        guard !selection.selectedTopics.isEmpty else { return false }
        
        let date = selection.date
        guard !preferences.shouldSkip(date: date) else { return false }
        
        cancelAllPreviousNotifications()
        
        var allScheduled = true
        let distributedSlots = distributeTopics(
            topics: selection.selectedTopics,
            timeSlots: selection.timeSlots
        )
        
        for slot in distributedSlots {
            let notificationDate = createNotificationDate(for: slot.time, on: date)
            
            if preferences.isInDoNotDisturbPeriod(for: notificationDate) {
                continue
            }
            
            let title = getNotificationTitle(for: slot.label)
            let body = createNotificationBody(for: slot.assignedTopics)
            
            let success = await scheduleNotification(
                id: slot.notificationID,
                title: title,
                body: body,
                date: notificationDate,
                topics: slot.assignedTopics
            )
            
            if !success {
                allScheduled = false
            }
        }
        
        return allScheduled
    }
    
    private func cancelAllPreviousNotifications() {
        cancelAllNotifications()
    }
    
    private func distributeTopics(topics: [Topic], timeSlots: [TimeSlot]) -> [TimeSlot] {
        guard !topics.isEmpty && !timeSlots.isEmpty else { return timeSlots }
        
        var updatedSlots: [TimeSlot] = []
        let sortedTopics = topics.sorted { $0.priority > $1.priority }
        
        if topics.count <= timeSlots.count {
            for (index, topic) in sortedTopics.enumerated() {
                let slot = timeSlots[index]
                let updatedSlot = TimeSlot(
                    time: slot.time,
                    label: slot.label,
                    assignedTopics: [topic],
                    notificationID: slot.notificationID
                )
                updatedSlots.append(updatedSlot)
            }
            
            for index in topics.count..<timeSlots.count {
                updatedSlots.append(timeSlots[index])
            }
        } else {
            let topicsPerSlot = Int(ceil(Double(topics.count) / Double(timeSlots.count)))
            
            for (slotIndex, slot) in timeSlots.enumerated() {
                let startIndex = slotIndex * topicsPerSlot
                let endIndex = min(startIndex + topicsPerSlot, topics.count)
                
                if startIndex < topics.count {
                    let assignedTopics = Array(sortedTopics[startIndex..<endIndex])
                    let updatedSlot = TimeSlot(
                        time: slot.time,
                        label: slot.label,
                        assignedTopics: assignedTopics,
                        notificationID: slot.notificationID
                    )
                    updatedSlots.append(updatedSlot)
                } else {
                    updatedSlots.append(slot)
                }
            }
        }
        
        return updatedSlots
    }
    
    private func createNotificationDate(for timeComponents: DateComponents, on date: Date) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = timeComponents.hour
        components.minute = timeComponents.minute
        
        return calendar.date(from: components) ?? date
    }
    
    private func getNotificationTitle(for timeSlot: String) -> String {
        let emoji: String
        switch timeSlot.lowercased() {
        case let slot where slot.contains("morning"):
            emoji = "🌅"
        case let slot where slot.contains("lunch"):
            emoji = "🍽️"
        case let slot where slot.contains("afternoon"):
            emoji = "☀️"
        case let slot where slot.contains("evening"):
            emoji = "🌆"
        default:
            emoji = "📰"
        }
        
        return "\(emoji) \(timeSlot)"
    }
    
    private func createNotificationBody(for topics: [Topic]) -> String {
        guard !topics.isEmpty else { return "Time to catch up on the news!" }
        
        if topics.count == 1 {
            return topics.first!.name
        } else if topics.count == 2 {
            return "\(topics[0].name) & \(topics[1].name)"
        } else {
            let firstTwo = topics.prefix(2).map { $0.name }.joined(separator: ", ")
            return "\(firstTwo) & \(topics.count - 2) more"
        }
    }
}