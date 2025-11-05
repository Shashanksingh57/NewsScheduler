import SwiftUI

struct ScheduleConfirmationView: View {
    let selectedTopics: [Topic]
    let selectedPreset: NotificationPreset
    let customTimeSlots: [DateComponents]
    let onConfirm: () -> Void
    let onEdit: () -> Void
    let onCancel: () -> Void
    
    @State private var isScheduling = false
    
    var effectiveTimeSlots: [DateComponents] {
        if selectedPreset == .custom {
            return customTimeSlots
        } else {
            return selectedPreset.timeSlots
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 32) {
                    headerSection
                    
                    topicsSection
                    
                    scheduleSection
                    
                    confirmButton
                }
                .padding(.vertical, 16)
            }
            .navigationTitle("Confirm Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Edit") {
                        onEdit()
                    }
                    .foregroundColor(.blue)
                }
            }
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
            
            VStack(spacing: 8) {
                Text("You're all set!")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("Here's your reading schedule for today")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 16)
    }
    
    private var topicsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "newspaper.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                
                Text("Selected Topics")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(selectedTopics.count) topic\(selectedTopics.count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 8) {
                ForEach(selectedTopics) { topic in
                    HStack(spacing: 8) {
                        Image(systemName: topic.icon)
                            .font(.caption)
                            .foregroundColor(topic.category.color)
                        
                        Text(topic.name)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                        
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(topic.category.color.opacity(0.1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(topic.category.color.opacity(0.3), lineWidth: 1)
                            )
                    )
                }
            }
        }
        .padding(.horizontal, 16)
    }
    
    private var scheduleSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "clock.fill")
                    .font(.title2)
                    .foregroundColor(.orange)
                
                Text("Notification Schedule")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if selectedPreset != .custom {
                    Text(selectedPreset.rawValue)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            VStack(spacing: 12) {
                ForEach(Array(effectiveTimeSlots.enumerated()), id: \.offset) { index, timeSlot in
                    HStack(spacing: 16) {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 12, height: 12)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(formatTime(timeSlot))
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                            
                            Text(getNotificationTitle(for: index))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Text("📱")
                            .font(.title2)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.systemGray6))
                    )
                }
            }
        }
        .padding(.horizontal, 16)
    }
    
    private var confirmButton: some View {
        VStack(spacing: 16) {
            Button {
                isScheduling = true
                onConfirm()
            } label: {
                HStack(spacing: 12) {
                    if isScheduling {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.9)
                    } else {
                        Image(systemName: "bell.badge.fill")
                            .font(.title3)
                    }
                    
                    Text(isScheduling ? "Scheduling..." : "Confirm & Schedule")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.blue)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(isScheduling)
            .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
            
            VStack(spacing: 8) {
                Text("You'll receive \(effectiveTimeSlots.count) notifications today")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Text("Tap any notification to open Apple News+ with your topics")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 16)
    }
    
    private func formatTime(_ components: DateComponents) -> String {
        let calendar = Calendar.current
        let date = calendar.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
    
    private func getNotificationTitle(for index: Int) -> String {
        let hour = effectiveTimeSlots[index].hour ?? 0
        
        switch hour {
        case 5..<10:
            return "Good morning! Time to catch up on news"
        case 10..<14:
            return "Midday news break"
        case 14..<18:
            return "Afternoon reading time"
        case 18..<22:
            return "Evening news digest"
        default:
            return "Late night reading"
        }
    }
}

#Preview {
    ScheduleConfirmationView(
        selectedTopics: Topic.predefinedTopics.prefix(3).map { $0 },
        selectedPreset: .standard,
        customTimeSlots: [],
        onConfirm: {},
        onEdit: {},
        onCancel: {}
    )
}