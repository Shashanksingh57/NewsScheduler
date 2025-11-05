import SwiftUI

struct TodayView: View {
    @StateObject private var viewModel = TodayViewModel()
    @EnvironmentObject var notificationManager: NotificationManager
    @State private var showingQuickPresets = false
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 32) {
                    headerSection
                    
                    if !notificationManager.hasPermission {
                        permissionPrompt
                    }
                    
                    selectionSummary
                    
                    TopicSelectionGrid(viewModel: viewModel)
                        .padding(.horizontal, horizontalSizeClass == .regular ? 32 : 16)
                    
                    if !viewModel.selectedTopics.isEmpty {
                        quickPresetsSection
                    }
                    
                    scheduleButton
                }
                .padding(.vertical, 16)
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                print("🎬 TodayView appeared - Topics: \(viewModel.availableTopics.count)")
            }
            .refreshable {
                viewModel.loadTopics()
                viewModel.loadTodaySelection()
            }
            .alert("✅ All Set!", isPresented: $viewModel.showingScheduleSuccess) {
                Button("Perfect!") {
                    viewModel.showingScheduleSuccess = false
                }
            } message: {
                Text("Your \(viewModel.selectedTopics.count) topics are scheduled. You'll get notifications throughout the day that open directly in Apple News+.")
            }
            .alert("Scheduling Failed", isPresented: .constant(viewModel.schedulingResult != nil && viewModel.schedulingResult != .success)) {
                Button("OK") {
                    viewModel.schedulingResult = nil
                }
                
                if case .permissionDenied = viewModel.schedulingResult {
                    Button("Settings") {
                        notificationManager.openNotificationSettings()
                        viewModel.schedulingResult = nil
                    }
                }
            } message: {
                if case .failed(let message) = viewModel.schedulingResult {
                    Text(message)
                } else if case .permissionDenied = viewModel.schedulingResult {
                    Text("Please enable notifications in Settings to receive reading reminders.")
                }
            }
            .sheet(isPresented: $viewModel.showingPresetSelection) {
                NotificationPresetView(
                    selectedPreset: $viewModel.selectedPreset,
                    customTimeSlots: $viewModel.customTimeSlots,
                    selectedTopics: viewModel.selectedTopicsList,
                    onConfirm: {
                        viewModel.showingPresetSelection = false
                        Task {
                            await viewModel.scheduleMyDay()
                        }
                    },
                    onCancel: {
                        viewModel.showingPresetSelection = false
                    }
                )
            }
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Text(currentDateString)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
            
            Text(timeBasedGreeting)
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
    
    private var permissionPrompt: some View {
        VStack(spacing: 12) {
            Image(systemName: "bell.badge")
                .font(.largeTitle)
                .foregroundColor(.orange)
            
            Text("Enable Notifications")
                .font(.headline)
            
            Text("To receive reading reminders throughout the day, please allow notifications.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Enable Notifications") {
                Task {
                    await notificationManager.requestPermission()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .padding(.horizontal)
    }
    
    private var selectionSummary: some View {
        VStack(spacing: 16) {
            if !viewModel.selectedTopics.isEmpty {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Selected Topics")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        Text("\(viewModel.selectedTopics.count) topic\(viewModel.selectedTopics.count == 1 ? "" : "s") selected")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Button("Clear All") {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            viewModel.clearSelection()
                        }
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.blue)
                }
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.selectedTopicsList) { topic in
                            TopicPill(topic: topic) {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    viewModel.toggleTopicSelection(topic)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
        .padding(.horizontal, 16)
    }
    
    private var quickPresetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Quick Presets")
                    .font(.headline)
                
                Spacer()
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(QuickPreset.all, id: \.name) { preset in
                        QuickPresetCard(preset: preset) {
                            viewModel.selectQuickPreset(preset)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.horizontal)
    }
    
    private var scheduleButton: some View {
        VStack(spacing: 16) {
            if viewModel.selectedTopics.isEmpty {
                emptyStatePrompt
            } else {
                Button {
                    viewModel.startSchedulingFlow()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "bell.badge.fill")
                            .font(.title3)
                        
                        Text("Schedule My Day")
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(viewModel.canSchedule ? Color.blue : Color.gray)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(!viewModel.canSchedule)
                .shadow(color: .blue.opacity(0.3), radius: viewModel.canSchedule ? 8 : 0, x: 0, y: 4)
                
                Text("You'll receive 4 reminders throughout the day")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 16)
    }
    
    private var emptyStatePrompt: some View {
        VStack(spacing: 16) {
            Image(systemName: "arrow.up")
                .font(.largeTitle)
                .foregroundColor(.blue)
                .opacity(0.6)
            
            Text("Select topics above to get started")
                .font(.headline)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 24)
    }
    
    private var currentDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: Date())
    }
    
    private var timeBasedGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        
        switch hour {
        case 5..<12:
            return "Good morning!"
        case 12..<17:
            return "Good afternoon!"
        case 17..<21:
            return "Good evening!"
        default:
            return "Good evening!"
        }
    }
}

struct TopicPill: View {
    let topic: Topic
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: topic.icon)
                .font(.caption)
                .fontWeight(.medium)
            
            Text(topic.name)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(topic.category.color.opacity(0.15))
                .overlay(
                    Capsule()
                        .stroke(topic.category.color.opacity(0.3), lineWidth: 1)
                )
        )
        .foregroundColor(topic.category.color)
    }
}

struct QuickPresetCard: View {
    let preset: QuickPreset
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 8) {
                Text(preset.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(preset.topics, id: \.id) { topic in
                        HStack(spacing: 4) {
                            Image(systemName: topic.icon)
                                .font(.caption2)
                            Text(topic.name)
                                .font(.caption)
                        }
                        .foregroundColor(.secondary)
                    }
                }
            }
            .frame(width: 140)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemBackground))
                    .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    TodayView()
        .environmentObject(NotificationManager.shared)
}