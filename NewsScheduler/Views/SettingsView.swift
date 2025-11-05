import SwiftUI

struct SettingsView: View {
    @StateObject private var notificationManager = NotificationManager.shared
    @StateObject private var backendService = BackendService()
    @State private var preferences = PersistenceManager.shared.loadPreferences()
    @State private var showingAbout = false
    @State private var backendURL: String = ""
    @State private var isTesting = false

    var body: some View {
        NavigationView {
            List {
                backendSection
                notificationSection
                schedulePreferencesSection
                doNotDisturbSection
                aboutSection
            }
            .navigationTitle("Settings")
            .onAppear {
                notificationManager.checkPermissionStatus()
                preferences = PersistenceManager.shared.loadPreferences()
                backendURL = backendService.getBackendURL()
            }
            .onChange(of: preferences) { newPreferences in
                PersistenceManager.shared.savePreferences(newPreferences)
            }
            .sheet(isPresented: $showingAbout) {
                AboutView()
            }
        }
    }

    // MARK: - Backend Section

    private var backendSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Backend Server")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Text(backendService.isConnected ? "Connected" : "Not connected")
                        .font(.caption)
                        .foregroundColor(backendService.isConnected ? .green : .secondary)
                }

                Spacer()

                Circle()
                    .fill(backendService.isConnected ? Color.green : Color.gray)
                    .frame(width: 12, height: 12)
            }

            TextField("Backend URL", text: $backendURL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .onChange(of: backendURL) { newValue in
                    backendService.updateBackendURL(newValue)
                }

            Button(action: testConnection) {
                HStack {
                    if isTesting {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Testing...")
                    } else {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                        Text("Test Connection")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .disabled(isTesting || backendURL.isEmpty)

            if let error = backendService.lastError {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        } header: {
            Text("Recommendations Backend")
        } footer: {
            Text("Enter the URL of your Mac Mini backend server (e.g., http://192.168.1.100:5001). The backend provides personalized article recommendations.")
        }
    }

    private func testConnection() {
        Task {
            isTesting = true
            await backendService.testConnection()
            isTesting = false
        }
    }

    // MARK: - Notification Section

    private var notificationSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notifications")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text(notificationStatusText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                notificationStatusIcon
            }
            
            if notificationManager.permissionStatus == .denied {
                Button("Open Settings") {
                    notificationManager.openNotificationSettings()
                }
                .foregroundColor(.blue)
            } else if notificationManager.permissionStatus == .notDetermined {
                Button("Enable Notifications") {
                    Task {
                        await notificationManager.requestPermission()
                    }
                }
                .foregroundColor(.blue)
            }
            
            Toggle("Sound", isOn: $preferences.soundEnabled)
                .disabled(!notificationManager.hasPermission)
        } header: {
            Text("Notifications")
        } footer: {
            Text("Notifications are required to receive reading reminders throughout the day.")
        }
    }
    
    private var schedulePreferencesSection: some View {
        Section {
            Toggle("Skip Weekends", isOn: $preferences.skipWeekends)
            
            Toggle("Repeat Last Selection", isOn: $preferences.repeatLastSelection)
        } header: {
            Text("Schedule Preferences")
        } footer: {
            Text("Skip weekends will not schedule notifications on Saturday and Sunday. Repeat last selection will automatically select the same topics as yesterday.")
        }
    }
    
    private var doNotDisturbSection: some View {
        Section {
            if preferences.doNotDisturbStart != nil && preferences.doNotDisturbEnd != nil {
                HStack {
                    Text("Do Not Disturb")
                    Spacer()
                    Text("\(timeString(from: preferences.doNotDisturbStart!)) - \(timeString(from: preferences.doNotDisturbEnd!))")
                        .foregroundColor(.secondary)
                }
                
                Button("Edit Do Not Disturb") {
                    // This would open a time picker sheet
                }
                .foregroundColor(.blue)
                
                Button("Disable Do Not Disturb") {
                    preferences.doNotDisturbStart = nil
                    preferences.doNotDisturbEnd = nil
                }
                .foregroundColor(.red)
            } else {
                Button("Set Do Not Disturb Hours") {
                    preferences.doNotDisturbStart = DateComponents(hour: 21, minute: 0)
                    preferences.doNotDisturbEnd = DateComponents(hour: 7, minute: 0)
                }
                .foregroundColor(.blue)
            }
        } header: {
            Text("Do Not Disturb")
        } footer: {
            Text("Notifications will not be sent during Do Not Disturb hours.")
        }
    }
    
    private var aboutSection: some View {
        Section {
            Button("About News Scheduler") {
                showingAbout = true
            }
            
            HStack {
                Text("Version")
                Spacer()
                Text("1.0")
                    .foregroundColor(.secondary)
            }
            
            Link("Privacy Policy", destination: URL(string: "https://example.com/privacy")!)
                .foregroundColor(.blue)
            
            Link("Support", destination: URL(string: "mailto:support@newsscheduler.app")!)
                .foregroundColor(.blue)
        } header: {
            Text("About")
        }
    }
    
    private var notificationStatusText: String {
        switch notificationManager.permissionStatus {
        case .authorized:
            return "Enabled"
        case .denied:
            return "Disabled - Tap to enable in Settings"
        case .notDetermined:
            return "Not configured - Tap to enable"
        case .provisional:
            return "Provisional"
        case .ephemeral:
            return "Ephemeral"
        @unknown default:
            return "Unknown"
        }
    }
    
    private var notificationStatusIcon: some View {
        Group {
            switch notificationManager.permissionStatus {
            case .authorized:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            case .denied:
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red)
            case .notDetermined:
                Image(systemName: "questionmark.circle.fill")
                    .foregroundColor(.orange)
            default:
                Image(systemName: "bell")
                    .foregroundColor(.gray)
            }
        }
    }
    
    private func timeString(from components: DateComponents) -> String {
        let calendar = Calendar.current
        let date = calendar.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(spacing: 16) {
                        Image(systemName: "newspaper.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        Text("News Scheduler")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Smart reading reminders for Apple News+")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                    
                    VStack(alignment: .leading, spacing: 16) {
                        Text("How it works:")
                            .font(.headline)
                        
                        FeatureRow(
                            icon: "list.bullet",
                            title: "Select Topics",
                            description: "Choose from predefined topics or create custom ones"
                        )
                        
                        FeatureRow(
                            icon: "clock",
                            title: "Schedule Reminders",
                            description: "Get notifications throughout the day at your preferred times"
                        )
                        
                        FeatureRow(
                            icon: "arrow.up.right.square",
                            title: "Direct to Apple News+",
                            description: "Tap notifications to open directly to your selected topics"
                        )
                        
                        FeatureRow(
                            icon: "lock.fill",
                            title: "Privacy First",
                            description: "All data stays on your device. No tracking or analytics."
                        )
                    }
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(NotificationManager.shared)
}