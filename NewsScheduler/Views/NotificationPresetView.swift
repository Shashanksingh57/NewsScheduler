import SwiftUI

struct NotificationPresetView: View {
    @Binding var selectedPreset: NotificationPreset
    @Binding var customTimeSlots: [DateComponents]
    let selectedTopics: [Topic]
    let onConfirm: () -> Void
    let onCancel: () -> Void
    
    @State private var showingCustomEditor = false
    @State private var showingConfirmation = false
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    
    var body: some View {
        NavigationView {
            ScrollView {
                if horizontalSizeClass == .regular {
                    // iPad: Two column layout
                    HStack(alignment: .top, spacing: 32) {
                        VStack(spacing: 24) {
                            headerSection
                            
                            VStack(spacing: 12) {
                                ForEach(NotificationPreset.allCases.filter { $0 != .custom }, id: \.self) { preset in
                                    PresetOptionCard(
                                        preset: preset,
                                        isSelected: selectedPreset == preset,
                                        onTap: { selectedPreset = preset }
                                    )
                                }
                                
                                CustomPresetCard(
                                    isSelected: selectedPreset == .custom,
                                    timeSlots: customTimeSlots,
                                    onTap: { 
                                        selectedPreset = .custom
                                        showingCustomEditor = true
                                    }
                                )
                            }
                        }
                        .frame(maxWidth: .infinity)
                        
                        VStack(spacing: 24) {
                            if selectedPreset != .custom || !customTimeSlots.isEmpty {
                                schedulePreview
                            }
                            
                            continueButton
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 24)
                } else {
                    // iPhone: Single column layout
                    VStack(spacing: 24) {
                        headerSection
                        
                        VStack(spacing: 12) {
                            ForEach(NotificationPreset.allCases.filter { $0 != .custom }, id: \.self) { preset in
                                PresetOptionCard(
                                    preset: preset,
                                    isSelected: selectedPreset == preset,
                                    onTap: { selectedPreset = preset }
                                )
                            }
                            
                            CustomPresetCard(
                                isSelected: selectedPreset == .custom,
                                timeSlots: customTimeSlots,
                                onTap: { 
                                    selectedPreset = .custom
                                    showingCustomEditor = true
                                }
                            )
                        }
                        .padding(.horizontal, 16)
                        
                        if selectedPreset != .custom || !customTimeSlots.isEmpty {
                            schedulePreview
                        }
                        
                        continueButton
                    }
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("Choose Your Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
            }
        }
        .sheet(isPresented: $showingCustomEditor) {
            CustomTimeSlotEditor(
                timeSlots: $customTimeSlots,
                onSave: {
                    showingCustomEditor = false
                },
                onCancel: {
                    if customTimeSlots.isEmpty {
                        selectedPreset = .standard
                    }
                    showingCustomEditor = false
                }
            )
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Text("When would you like to read?")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
            
            Text("Choose a preset or create your own schedule")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 16)
    }
    
    private var schedulePreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your Schedule")
                .font(.headline)
                .fontWeight(.semibold)
            
            ScheduleTimelineView(timeSlots: effectiveTimeSlots)
        }
        .padding(.horizontal, 16)
    }
    
    private var continueButton: some View {
        Button {
            showingConfirmation = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                
                Text("Continue")
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.blue)
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal, 16)
        .disabled(selectedPreset == .custom && customTimeSlots.isEmpty)
        .sheet(isPresented: $showingConfirmation) {
            ScheduleConfirmationView(
                selectedTopics: selectedTopics,
                selectedPreset: selectedPreset,
                customTimeSlots: customTimeSlots,
                onConfirm: {
                    showingConfirmation = false
                    onConfirm()
                },
                onEdit: {
                    showingConfirmation = false
                },
                onCancel: {
                    showingConfirmation = false
                    onCancel()
                }
            )
        }
    }
    
    private var effectiveTimeSlots: [DateComponents] {
        if selectedPreset == .custom {
            return customTimeSlots
        } else {
            return selectedPreset.timeSlots
        }
    }
}

struct PresetOptionCard: View {
    let preset: NotificationPreset
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(preset.emoji)
                            .font(.title2)
                        
                        Text(preset.rawValue)
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                    }
                    
                    Text(preset.description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                    
                    HStack(spacing: 8) {
                        ForEach(Array(preset.timeSlots.enumerated()), id: \.offset) { _, timeSlot in
                            Text(formatTime(timeSlot))
                                .font(.caption)
                                .fontWeight(.medium)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color.blue.opacity(0.1))
                                )
                                .foregroundColor(.blue)
                        }
                    }
                }
                
                Spacer()
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .blue : .secondary)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.blue.opacity(0.1) : Color(.systemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.blue : Color(.systemGray5), lineWidth: isSelected ? 2 : 1)
                    )
            )
            .scaleEffect(isSelected ? 1.02 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isSelected)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func formatTime(_ components: DateComponents) -> String {
        let calendar = Calendar.current
        let date = calendar.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

struct CustomPresetCard: View {
    let isSelected: Bool
    let timeSlots: [DateComponents]
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("⚙️")
                            .font(.title2)
                        
                        Text("Custom")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                    }
                    
                    Text(timeSlots.isEmpty ? "Create your own schedule" : "Your custom schedule")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                    
                    if !timeSlots.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(Array(timeSlots.enumerated()), id: \.offset) { _, timeSlot in
                                Text(formatTime(timeSlot))
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule()
                                            .fill(Color.orange.opacity(0.1))
                                    )
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                }
                
                Spacer()
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .orange : .secondary)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.orange.opacity(0.1) : Color(.systemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.orange : Color(.systemGray5), lineWidth: isSelected ? 2 : 1)
                    )
            )
            .scaleEffect(isSelected ? 1.02 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isSelected)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func formatTime(_ components: DateComponents) -> String {
        let calendar = Calendar.current
        let date = calendar.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

struct ScheduleTimelineView: View {
    let timeSlots: [DateComponents]
    
    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(timeSlots.enumerated()), id: \.offset) { index, timeSlot in
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 8, height: 8)
                    
                    Text(formatTime(timeSlot))
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Text(timeLabel(for: index))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }
    
    private func formatTime(_ components: DateComponents) -> String {
        let calendar = Calendar.current
        let date = calendar.date(from: components) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
    
    private func timeLabel(for index: Int) -> String {
        switch index {
        case 0:
            return "Reading #1"
        case 1:
            return "Reading #2"
        case 2:
            return "Reading #3"
        case 3:
            return "Reading #4"
        default:
            return "Reading #\(index + 1)"
        }
    }
}

struct CustomTimeSlotEditor: View {
    @Binding var timeSlots: [DateComponents]
    let onSave: () -> Void
    let onCancel: () -> Void
    
    @State private var editingSlots: [DateComponents] = []
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    ForEach(Array(editingSlots.enumerated()), id: \.offset) { index, slot in
                        DatePicker(
                            "Reading #\(index + 1)",
                            selection: Binding(
                                get: {
                                    let calendar = Calendar.current
                                    return calendar.date(from: slot) ?? Date()
                                },
                                set: { newDate in
                                    let calendar = Calendar.current
                                    let components = calendar.dateComponents([.hour, .minute], from: newDate)
                                    editingSlots[index] = components
                                }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                    }
                    .onDelete { indexSet in
                        editingSlots.remove(atOffsets: indexSet)
                    }
                    
                    if editingSlots.count < 6 {
                        Button {
                            editingSlots.append(DateComponents(hour: 9, minute: 0))
                        } label: {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundColor(.blue)
                                Text("Add Time Slot")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                } header: {
                    Text("Notification Times")
                } footer: {
                    Text("You can have up to 6 reading reminders per day. Tap Edit to reorder or delete.")
                }
            }
            .navigationTitle("Custom Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        timeSlots = editingSlots.sorted { 
                            let hour1 = $0.hour ?? 0
                            let minute1 = $0.minute ?? 0
                            let hour2 = $1.hour ?? 0
                            let minute2 = $1.minute ?? 0
                            return hour1 * 60 + minute1 < hour2 * 60 + minute2
                        }
                        onSave()
                    }
                    .disabled(editingSlots.isEmpty)
                }
            }
        }
        .onAppear {
            editingSlots = timeSlots.isEmpty ? [
                DateComponents(hour: 9, minute: 0),
                DateComponents(hour: 12, minute: 0),
                DateComponents(hour: 15, minute: 0),
                DateComponents(hour: 18, minute: 0)
            ] : timeSlots
        }
    }
}

#Preview {
    NotificationPresetView(
        selectedPreset: .constant(.standard),
        customTimeSlots: .constant([]),
        onContinue: {},
        onCancel: {}
    )
}