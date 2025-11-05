import SwiftUI

struct ScheduleView: View {
    @StateObject private var viewModel = ScheduleViewModel()
    @State private var showingTimeEditor = false
    @State private var editingSlotIndex: Int?
    
    var body: some View {
        NavigationView {
            List {
                if let todaySelection = viewModel.todaySelection {
                    scheduleOverviewSection(for: todaySelection)
                }
                
                if !viewModel.timeSlots.isEmpty {
                    visualTimelineSection
                }
                
                timesSlotsSection
                
                notificationStatusSection
            }
            .navigationTitle("Schedule")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
            }
            .refreshable {
                viewModel.loadTodaySchedule()
                await viewModel.loadPendingNotifications()
            }
            .sheet(isPresented: $showingTimeEditor) {
                if let index = editingSlotIndex {
                    TimeSlotEditor(
                        timeSlot: viewModel.timeSlots[index],
                        onSave: { newTime, newLabel in
                            viewModel.updateTimeSlot(at: index, with: newTime)
                            if newLabel != viewModel.timeSlots[index].label {
                                viewModel.updateTimeSlotLabel(at: index, with: newLabel)
                            }
                            showingTimeEditor = false
                            editingSlotIndex = nil
                        },
                        onCancel: {
                            showingTimeEditor = false
                            editingSlotIndex = nil
                        }
                    )
                }
            }
        }
    }
    
    private var visualTimelineSection: some View {
        Section {
            VisualTimelineView(timeSlots: viewModel.timeSlots)
                .padding(.vertical, 8)
        } header: {
            Text("Today's Schedule")
        } footer: {
            Text("Visual timeline of your reading reminders")
        }
    }
    
    private func scheduleOverviewSection(for selection: DailySelection) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.blue)
                    Text("Today's Reading Plan")
                        .font(.headline)
                }
                
                if selection.selectedTopics.isEmpty {
                    Text("No topics selected for today")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Selected Topics:")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 8) {
                            ForEach(selection.selectedTopics, id: \.id) { topic in
                                HStack(spacing: 4) {
                                    Image(systemName: topic.icon)
                                        .font(.caption2)
                                    Text(topic.name)
                                        .font(.caption)
                                        .lineLimit(1)
                                }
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
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    private var timesSlotsSection: some View {
        Section {
            ForEach(Array(viewModel.timeSlots.enumerated()), id: \.element.id) { index, slot in
                TimeSlotRow(
                    slot: slot,
                    notificationDetails: viewModel.getNotificationDetails(for: slot),
                    onEdit: {
                        editingSlotIndex = index
                        showingTimeEditor = true
                    }
                )
            }
            .onDelete { indexSet in
                for index in indexSet {
                    viewModel.removeTimeSlot(at: index)
                }
            }
            .onMove { source, destination in
                viewModel.reorderTimeSlots(from: source, to: destination)
            }
            
            Button {
                viewModel.addTimeSlot()
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.blue)
                    Text("Add Time Slot")
                        .foregroundColor(.blue)
                }
            }
        } header: {
            Text("Reading Times")
        } footer: {
            Text("Tap a time slot to edit it. Swipe to delete or use Edit mode to reorder.")
                .font(.caption)
        }
    }
    
    private var notificationStatusSection: some View {
        Section {
            if viewModel.hasScheduledNotifications {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "bell.badge.fill")
                            .foregroundColor(.green)
                        Text("Active Notifications")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    
                    if let nextTime = viewModel.nextNotificationTime {
                        Text("Next: \(nextTime, formatter: timeFormatter)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Text("\(viewModel.pendingNotifications.count) notifications scheduled")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Button("Cancel All Notifications") {
                    viewModel.cancelAllNotifications()
                }
                .foregroundColor(.red)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "bell.slash")
                            .foregroundColor(.gray)
                        Text("No Active Notifications")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    
                    Text("Go to Today tab to schedule reading reminders")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        } header: {
            Text("Notification Status")
        }
    }
    
    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }
}

struct VisualTimelineView: View {
    let timeSlots: [TimeSlot]
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 20) {
                ForEach(Array(timeSlots.enumerated()), id: \.element.id) { index, slot in
                    TimelinePointView(
                        slot: slot,
                        isFirst: index == 0,
                        isLast: index == timeSlots.count - 1
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
}

struct TimelinePointView: View {
    let slot: TimeSlot
    let isFirst: Bool
    let isLast: Bool
    
    private var currentTime: Date {
        Date()
    }
    
    private var slotTime: Date {
        let calendar = Calendar.current
        return calendar.date(from: slot.time) ?? Date()
    }
    
    private var isPast: Bool {
        let calendar = Calendar.current
        let now = calendar.dateComponents([.hour, .minute], from: currentTime)
        let slotComponents = slot.time
        
        let nowMinutes = (now.hour ?? 0) * 60 + (now.minute ?? 0)
        let slotMinutes = (slotComponents.hour ?? 0) * 60 + (slotComponents.minute ?? 0)
        
        return nowMinutes > slotMinutes
    }
    
    private var isUpcoming: Bool {
        let calendar = Calendar.current
        let now = calendar.dateComponents([.hour, .minute], from: currentTime)
        let slotComponents = slot.time
        
        let nowMinutes = (now.hour ?? 0) * 60 + (now.minute ?? 0)
        let slotMinutes = (slotComponents.hour ?? 0) * 60 + (slotComponents.minute ?? 0)
        
        return slotMinutes > nowMinutes && slotMinutes - nowMinutes <= 60 // Within next hour
    }
    
    var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 4) {
                Text(slot.displayTime)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(isPast ? .secondary : .primary)
                
                Circle()
                    .fill(getCircleColor())
                    .frame(width: 16, height: 16)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 2)
                    )
                    .scaleEffect(isUpcoming ? 1.2 : 1.0)
                    .animation(.easeInOut(duration: 0.3), value: isUpcoming)
                
                Text(slot.label)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(width: 60)
            }
            
            if !slot.assignedTopics.isEmpty {
                VStack(spacing: 2) {
                    ForEach(slot.assignedTopics.prefix(2), id: \.id) { topic in
                        Text(topic.name)
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundColor(topic.category.color)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(topic.category.color.opacity(0.1))
                            )
                    }
                    
                    if slot.assignedTopics.count > 2 {
                        Text("+\(slot.assignedTopics.count - 2) more")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .frame(width: 80)
    }
    
    private func getCircleColor() -> Color {
        if isPast {
            return .green
        } else if isUpcoming {
            return .orange
        } else {
            return .blue
        }
    }
}

struct TimeSlotRow: View {
    let slot: TimeSlot
    let notificationDetails: String?
    let onEdit: () -> Void
    
    var body: some View {
        Button(action: onEdit) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(slot.label)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Text(slot.displayTime)
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    if let details = notificationDetails {
                        Text(details)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    if !slot.assignedTopics.isEmpty {
                        Text("\(slot.assignedTopics.count) topics")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 2) {
                            ForEach(slot.assignedTopics.prefix(3), id: \.id) { topic in
                                Image(systemName: topic.icon)
                                    .font(.caption2)
                                    .foregroundColor(.blue)
                            }
                            
                            if slot.assignedTopics.count > 3 {
                                Text("+\(slot.assignedTopics.count - 3)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct TimeSlotEditor: View {
    let timeSlot: TimeSlot
    let onSave: (DateComponents, String) -> Void
    let onCancel: () -> Void
    
    @State private var selectedTime: Date
    @State private var label: String
    
    init(timeSlot: TimeSlot, onSave: @escaping (DateComponents, String) -> Void, onCancel: @escaping () -> Void) {
        self.timeSlot = timeSlot
        self.onSave = onSave
        self.onCancel = onCancel
        
        let calendar = Calendar.current
        let date = calendar.date(from: timeSlot.time) ?? Date()
        self._selectedTime = State(initialValue: date)
        self._label = State(initialValue: timeSlot.label)
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Label")
                        .font(.headline)
                    
                    TextField("e.g., Morning Read", text: $label)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Time")
                        .font(.headline)
                    
                    DatePicker(
                        "Reading Time",
                        selection: $selectedTime,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(WheelDatePickerStyle())
                    .labelsHidden()
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Edit Time Slot")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        let calendar = Calendar.current
                        let components = calendar.dateComponents([.hour, .minute], from: selectedTime)
                        onSave(components, label)
                    }
                    .disabled(label.isEmpty)
                }
            }
        }
    }
}

#Preview {
    ScheduleView()
}