import Foundation
import UserNotifications
import UIKit

@MainActor
class NotificationManager: NSObject, ObservableObject {
    static let shared: NotificationManager = {
        return NotificationManager()
    }()
    
    @Published var hasPermission = false
    @Published var permissionStatus: UNAuthorizationStatus = .notDetermined
    
    private let notificationService = NotificationService.shared
    private let deepLinkBuilder = DeepLinkBuilder.shared
    
    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        checkPermissionStatus()
    }
    
    func checkPermissionStatus() {
        Task {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            self.permissionStatus = settings.authorizationStatus
            self.hasPermission = settings.authorizationStatus == .authorized
        }
    }
    
    func requestPermission() async -> Bool {
        let granted = await notificationService.requestAuthorization()
        self.hasPermission = granted
        self.permissionStatus = granted ? .authorized : .denied
        return granted
    }
    
    func openNotificationSettings() {
        guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else { return }
        
        if UIApplication.shared.canOpenURL(settingsUrl) {
            UIApplication.shared.open(settingsUrl)
        }
    }
    
    func handleNotificationResponse(_ response: UNNotificationResponse) {
        let userInfo = response.notification.request.content.userInfo
        
        guard let urlString = userInfo["url"] as? String,
              let url = URL(string: urlString) else {
            deepLinkBuilder.openAppleNews(with: [])
            return
        }
        
        if let topicNames = userInfo["topics"] as? [String] {
            print("Opening notification for topics: \(topicNames.joined(separator: ", "))")
        }
        
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else {
            deepLinkBuilder.openAppleNews(with: [])
        }
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        handleNotificationResponse(response)
        completionHandler()
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}