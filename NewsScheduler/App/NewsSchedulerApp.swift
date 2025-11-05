import SwiftUI
import UserNotifications

@main
struct NewsSchedulerApp: App {
    @StateObject private var notificationManager = NotificationManager.shared
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(notificationManager)
                .onAppear {
                    setupNotifications()
                }
        }
    }
    
    private func setupNotifications() {
        UNUserNotificationCenter.current().delegate = notificationManager
        notificationManager.checkPermissionStatus()
    }
}

struct ContentView: View {
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ForYouView()
                .tabItem {
                    Image(systemName: "star.circle.fill")
                    Text("For You")
                }
                .tag(0)

            BrowseView()
                .tabItem {
                    Image(systemName: "square.grid.2x2")
                    Text("Browse")
                }
                .tag(1)

            TodayView()
                .tabItem {
                    Image(systemName: "newspaper")
                    Text("Today")
                }
                .tag(2)

            ScheduleView()
                .tabItem {
                    Image(systemName: "clock")
                    Text("Schedule")
                }
                .tag(3)

            SettingsView()
                .tabItem {
                    Image(systemName: "gear")
                    Text("Settings")
                }
                .tag(4)
        }
        .accentColor(.blue)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            notificationManager.checkPermissionStatus()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(NotificationManager.shared)
}