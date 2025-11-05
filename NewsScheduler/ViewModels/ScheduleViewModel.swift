import Foundation
import UserNotifications

@MainActor
class ScheduleViewModel: ObservableObject {
    @Published var timeSlots: [TimeSlot] = []
    @Published var todaySelection: DailySelection?
    @Published var pendingNotifications: [UNNotificationRequest] = []
    @Published var preferences: UserPreferences
    
    private let persistenceManager = PersistenceManager.shared
    private let notificationService = NotificationService.shared
    
    init() {
        self.preferences = persistenceManager.loadPreferences()
        loadTodaySchedule()
        loadTimeSlots()
        Task {
            await loadPendingNotifications()
        }
    }
    
    func loadTodaySchedule() {
        todaySelection = persistenceManager.getTodaySelection()
        if let selection = todaySelection {
            timeSlots = selection.timeSlots
        }
    }
    
    func loadTimeSlots() {
        if timeSlots.isEmpty {
            let effectiveTimeSlots = preferences.effectiveTimeSlots
            timeSlots = effectiveTimeSlots.map { timeComponent in
                TimeSlot(time: timeComponent, label: getLabelForTime(timeComponent))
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
    
    func loadPendingNotifications() async {
        pendingNotifications = await notificationService.getPendingNotifications()
    }
    
    func updateTimeSlot(at index: Int, with newTime: DateComponents) {
        guard index < timeSlots.count else { return }
        
        let oldSlot = timeSlots[index]
        let updatedSlot = TimeSlot(
            time: newTime,
            label: oldSlot.label,
            assignedTopics: oldSlot.assignedTopics,
            notificationID: oldSlot.notificationID
        )
        
        timeSlots[index] = updatedSlot
        
        if var selection = todaySelection {
            selection = DailySelection(
                date: selection.date,
                selectedTopics: selection.selectedTopics,
                timeSlots: timeSlots,
                isActive: selection.isActive
            )
            
            todaySelection = selection
            persistenceManager.saveDailySelection(selection)
            
            Task {
                await rescheduleNotifications()
            }
        }
    }
    
    func updateTimeSlotLabel(at index: Int, with newLabel: String) {
        guard index < timeSlots.count else { return }
        
        let oldSlot = timeSlots[index]
        let updatedSlot = TimeSlot(
            time: oldSlot.time,
            label: newLabel,
            assignedTopics: oldSlot.assignedTopics,
            notificationID: oldSlot.notificationID
        )
        
        timeSlots[index] = updatedSlot
        
        if var selection = todaySelection {
            selection = DailySelection(
                date: selection.date,
                selectedTopics: selection.selectedTopics,
                timeSlots: timeSlots,
                isActive: selection.isActive
            )
            
            todaySelection = selection
            persistenceManager.saveDailySelection(selection)
        }
    }
    
    func addTimeSlot() {
        let newTime = DateComponents(hour: 20, minute: 0)
        let newSlot = TimeSlot(time: newTime, label: "Custom Read")
        timeSlots.append(newSlot)
        updateStoredSchedule()
    }
    
    func removeTimeSlot(at index: Int) {
        guard index < timeSlots.count else { return }
        
        let removedSlot = timeSlots.remove(at: index)
        notificationService.cancelNotification(withId: removedSlot.notificationID)
        updateStoredSchedule()
    }
    
    func reorderTimeSlots(from source: IndexSet, to destination: Int) {
        timeSlots.move(fromOffsets: source, toOffset: destination)
        updateStoredSchedule()
    }
    
    private func updateStoredSchedule() {
        if var selection = todaySelection {
            selection = DailySelection(
                date: selection.date,
                selectedTopics: selection.selectedTopics,
                timeSlots: timeSlots,
                isActive: selection.isActive
            )
            
            todaySelection = selection
            persistenceManager.saveDailySelection(selection)
        }
    }
    
    func rescheduleNotifications() async {
        guard let selection = todaySelection else { return }
        
        let success = await notificationService.scheduleDailyNotifications(
            for: selection,
            preferences: preferences
        )
        
        if success {
            await loadPendingNotifications()
        }
    }
    
    func cancelAllNotifications() {
        notificationService.cancelAllNotifications()
        Task {
            await loadPendingNotifications()
        }
    }
    
    func getNotificationDetails(for slot: TimeSlot) -> String? {
        let notification = pendingNotifications.first { $0.identifier == slot.notificationID }
        
        if let trigger = notification?.trigger as? UNCalendarNotificationTrigger,
           let nextTriggerDate = trigger.nextTriggerDate() {
            let formatter = DateFormatter()
            formatter.dateStyle = .none
            formatter.timeStyle = .short
            return "Scheduled for \(formatter.string(from: nextTriggerDate))"
        }
        
        return nil
    }
    
    var hasScheduledNotifications: Bool {
        !pendingNotifications.isEmpty
    }
    
    var nextNotificationTime: Date? {
        pendingNotifications
            .compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }
            .min()
    }
}