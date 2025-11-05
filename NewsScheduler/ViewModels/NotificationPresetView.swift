import SwiftUI

struct NotificationPresetView: View {
    @Binding var selectedPreset: NotificationPreset
    @Binding var customTimeSlots: [DateComponents]
    let selectedTopics: [Topic]
    let onConfirm: () -> Void
    let onCancel: () -> Void
    
    @State private var showingCustomTimeEditor = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    headerSection
                    
                    presetCards
                    
                    if selectedPreset == .custom {
                        customTimeSlotsSection
                    }
                    
                    selectedTopicsSection
                }
                .padding()
            }
            .navigationTitle("Schedule Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Confirm") {
                        onConfirm()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canConfirm)
                }
            }
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Choose Your Schedule")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Select when you'd like to receive reading reminders throughout the day.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    private var presetCards: some View {
        VStack(spacing: 12) {
            ForEach(NotificationPreset.allCases, id: \.self) { preset in
                PresetCard(
                    preset: preset,
                    isSelected: selectedPreset == preset,
                    onSelect: { selectedPreset = preset }
                )
            }
        }
    }
    
    private var customTimeSlotsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Custom Times")
                .font(.headline)
            
            if customTimeSlots.isEmpty {
                Button(action: { showingCustomTimeEditor = true }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Time Slot")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue)
                    .cornerRadius(12)
                }
            } else {
                ForEach(Array(customTimeSlots.enumerated()), id: \.offset) { index, timeSlot in
                    HStack {
                        Text(timeString(from: timeSlot))
                            .font(.subheadline)
                        
                        Spacer()
                        
                        Button(action: {
                            customTimeSlots.remove(at: index)
                        }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)
                }
                
                Button(action: { showingCustomTimeEditor = true }) {
                    HStack {
                        Image(systemName: "plus.circle")
                        Text("Add Another Time")
                    }
                    .font(.subheadline)
                }
                .foregroundColor(.blue)
            }
        }
        .sheet(isPresented: $showingCustomTimeEditor) {
            CustomTimeSlotEditor { timeSlot in
                customTimeSlots.append(timeSlot)
                customTimeSlots.sort { lhs, rhs in
                    let lhsMinutes = (lhs.hour ?? 0) * 60 + (lhs.minute ?? 0)
                    let rhsMinutes = (rhs.hour ?? 0) * 60 + (rhs.minute ?? 0)
                    return lhsMinutes < rhsMinutes
                }
                showingCustomTimeEditor = false
            } onCancel: {
                showingCustomTimeEditor = false
            }
        }
    }
    
    private var selectedTopicsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Selected Topics (\(selectedTopics.count))")
                .font(.headline)
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 8) {
                ForEach(selectedTopics) { topic in
                    HStack(spacing: 6) {
                        Image(systemName: topic.icon)
                            .font(.caption)
                        Text(topic.name)
                            .font(.subheadline)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(topic.category.color.opacity(0.2))
                    .foregroundColor(topic.category.color)
                    .cornerRadius(16)
                }
            }
        }
    }
    
    private var canConfirm: Bool {
        if selectedPreset == .custom {
            return !customTimeSlots.isEmpty && !selectedTopics.isEmpty
        }
        return !selectedTopics.isEmpty
    }
    
    private func timeString(from components: DateComponents) -> String {
        let calendar = Calendar.current
        let date = calendar.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

struct PresetCard: View {
    let preset: NotificationPreset
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(preset.emoji)
                        .font(.title)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(preset.rawValue)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text(preset.description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.blue)
                    }
                }
                
                if preset != .custom {
                    HStack {
                        ForEach(preset.timeSlots, id: \.self) { timeSlot in
                            Text(timeString(from: timeSlot))
                                .font(.caption2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(6)
                        }
                    }
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.blue.opacity(0.1) : Color(.secondarySystemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func timeString(from components: DateComponents) -> String {
        let calendar = Calendar.current
        let date = calendar.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

struct CustomTimeSlotEditor: View {
    @State private var selectedDate = Date()
    let onSave: (DateComponents) -> Void
    let onCancel: () -> Void
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Select a time for your notification")
                    .font(.headline)
                    .padding()
                
                DatePicker("Time", selection: $selectedDate, displayedComponents: .hourAndMinute)
                    .datePickerStyle(WheelDatePickerStyle())
                    .labelsHidden()
                
                Spacer()
            }
            .navigationTitle("Add Time Slot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        let calendar = Calendar.current
                        let components = calendar.dateComponents([.hour, .minute], from: selectedDate)
                        onSave(components)
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

#Preview {
    NotificationPresetView(
        selectedPreset: .constant(.standard),
        customTimeSlots: .constant([]),
        selectedTopics: Topic.predefinedTopics.prefix(3).map { $0 },
        onConfirm: {},
        onCancel: {}
    )
}
