import SwiftUI

struct TopicSelectionGrid: View {
    @ObservedObject var viewModel: TodayViewModel
    @State private var showingCustomTopicSheet = false
    @State private var customTopicName = ""
    @State private var customTopicQuery = ""
    
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    
    var columns: [GridItem] {
        // iPad gets 3-4 columns, iPhone gets 2 columns
        let columnCount = horizontalSizeClass == .regular ? 3 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: columnCount)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            headerSection
            
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(viewModel.availableTopics) { topic in
                    TopicCard(
                        topic: topic,
                        isSelected: viewModel.isTopicSelected(topic),
                        onTap: { 
                            withAnimation(.easeInOut(duration: 0.2)) {
                                viewModel.toggleTopicSelection(topic)
                            }
                        },
                        onDelete: topic.isCustom ? { viewModel.removeCustomTopic(topic) } : nil
                    )
                }
                
                AddCustomTopicCard {
                    showingCustomTopicSheet = true
                }
            }
        }
        .sheet(isPresented: $showingCustomTopicSheet) {
            CustomTopicSheet(
                topicName: $customTopicName,
                topicQuery: $customTopicQuery,
                onSave: {
                    if !customTopicName.isEmpty && !customTopicQuery.isEmpty {
                        viewModel.addCustomTopic(name: customTopicName, searchQuery: customTopicQuery)
                        customTopicName = ""
                        customTopicQuery = ""
                        showingCustomTopicSheet = false
                    }
                },
                onCancel: {
                    customTopicName = ""
                    customTopicQuery = ""
                    showingCustomTopicSheet = false
                }
            )
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("What topics interest you?")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("Select as many as you want")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
}

struct TopicCard: View {
    let topic: Topic
    let isSelected: Bool
    let onTap: () -> Void
    let onDelete: (() -> Void)?
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    ZStack {
                        Circle()
                            .fill(topic.category.color.opacity(isSelected ? 1.0 : 0.2))
                            .frame(width: 44, height: 44)
                        
                        Image(systemName: topic.icon)
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(isSelected ? .white : topic.category.color)
                    }
                    
                    Spacer()
                    
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(topic.category.color)
                            .scaleEffect(isSelected ? 1.0 : 0.8)
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(topic.name)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    
                    Text(topic.category.subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                }
                
                Spacer()
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? topic.category.color.opacity(0.1) : Color(.systemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? topic.category.color : Color(.systemGray5), lineWidth: isSelected ? 2 : 1)
                    )
            )
            .scaleEffect(isSelected ? 1.02 : 1.0)
            .shadow(color: .black.opacity(isSelected ? 0.1 : 0.05), radius: isSelected ? 4 : 2, x: 0, y: isSelected ? 2 : 1)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            if let onDelete = onDelete {
                Button("Delete", role: .destructive) {
                    onDelete()
                }
            }
        }
    }
}

struct AddCustomTopicCard: View {
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .center, spacing: 12) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(width: 44, height: 44)
                        
                        Image(systemName: "plus")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.gray)
                    }
                    
                    VStack(spacing: 4) {
                        Text("Add Custom")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.gray)
                        
                        Text("Create your own topic")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                
                Spacer()
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.gray.opacity(0.3), style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [6, 6]))
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct CustomTopicSheet: View {
    @Binding var topicName: String
    @Binding var topicQuery: String
    let onSave: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Topic Name")
                        .font(.headline)
                    
                    TextField("e.g., Climate Change", text: $topicName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Search Query")
                        .font(.headline)
                    
                    TextField("e.g., climate change global warming", text: $topicQuery)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    Text("This will search Apple News+ for articles matching your query.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Add Custom Topic")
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
                        onSave()
                    }
                    .disabled(topicName.isEmpty || topicQuery.isEmpty)
                }
            }
        }
    }
}

#Preview {
    TopicSelectionGrid(viewModel: TodayViewModel())
}