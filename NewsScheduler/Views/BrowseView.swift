//
//  BrowseView.swift
//  NewsScheduler
//
//  View for browsing all articles with filtering options
//

import SwiftUI

struct BrowseView: View {
    @StateObject private var backendService = BackendService()

    @State private var articles: [Article] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedArticle: Article?
    @State private var showArticleDetail = false

    // Filters
    @State private var selectedTopic: String?
    @State private var selectedSource: String?
    @State private var searchText = ""
    @State private var showFilters = false
    @State private var searchTask: Task<Void, Never>?

    private let topics = ["Technology", "Business", "Science", "Health", "Sports", "Entertainment", "Politics", "World"]

    var body: some View {
        NavigationView {
            ZStack {
                if isLoading && articles.isEmpty {
                    // Loading state
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Loading articles...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                } else if let errorMessage = errorMessage, articles.isEmpty {
                    // Error state
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 50))
                            .foregroundColor(.orange)

                        Text("Unable to load articles")
                            .font(.headline)

                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        Button(action: loadArticles) {
                            Label("Retry", systemImage: "arrow.clockwise")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else if articles.isEmpty {
                    // Empty state
                    VStack(spacing: 16) {
                        Image(systemName: "tray")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)

                        Text("No articles found")
                            .font(.headline)

                        if selectedTopic != nil || selectedSource != nil || !searchText.isEmpty {
                            Text("Try adjusting your filters")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            Button("Clear Filters") {
                                clearFilters()
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding()
                } else {
                    // Article list
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            // Active filters display
                            if selectedTopic != nil || selectedSource != nil || !searchText.isEmpty {
                                ActiveFiltersView(
                                    topic: selectedTopic,
                                    source: selectedSource,
                                    search: searchText,
                                    onClear: clearFilters
                                )
                                .padding(.horizontal)
                            }

                            ForEach(articles) { article in
                                Button(action: {
                                    selectedArticle = article
                                    showArticleDetail = true
                                }) {
                                    ArticleRow(article: article, showScore: false)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding()
                    }
                    .refreshable {
                        await refreshArticles()
                    }
                }
            }
            .navigationTitle("Browse")
            .searchable(text: $searchText, prompt: "Search articles")
            .onChange(of: searchText) { _ in
                // Debounce search - only trigger after user stops typing
                searchTask?.cancel()
                searchTask = Task {
                    try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                    if !Task.isCancelled {
                        loadArticles()
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        // Filter button
                        Button(action: { showFilters.toggle() }) {
                            Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                                .foregroundColor(hasActiveFilters ? .blue : .primary)
                        }

                        if isLoading {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                }
            }
            .sheet(isPresented: $showFilters) {
                FilterSheet(
                    selectedTopic: $selectedTopic,
                    selectedSource: $selectedSource,
                    topics: topics,
                    onApply: loadArticles
                )
            }
            .sheet(isPresented: $showArticleDetail) {
                if let article = selectedArticle {
                    ArticleDetailSheet(article: article)
                }
            }
            .task {
                await initialLoad()
            }
        }
    }

    // MARK: - Computed Properties

    private var hasActiveFilters: Bool {
        selectedTopic != nil || selectedSource != nil || !searchText.isEmpty
    }

    // MARK: - Data Loading

    private func initialLoad() async {
        await loadArticlesAsync()
    }

    private func loadArticles() {
        Task {
            await loadArticlesAsync()
        }
    }

    private func loadArticlesAsync() async {
        isLoading = true
        errorMessage = nil

        do {
            let fetchedArticles = try await backendService.browseArticles(
                topic: selectedTopic?.lowercased(),
                source: selectedSource,
                search: searchText.isEmpty ? nil : searchText,
                limit: 100
            )
            await MainActor.run {
                self.articles = fetchedArticles
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    private func refreshArticles() async {
        await loadArticlesAsync()
    }

    private func clearFilters() {
        selectedTopic = nil
        selectedSource = nil
        searchText = ""
        loadArticles()
    }
}

// MARK: - Active Filters View

struct ActiveFiltersView: View {
    let topic: String?
    let source: String?
    let search: String
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Active Filters")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)

                Spacer()

                Button("Clear All", action: onClear)
                    .font(.caption)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if let topic = topic {
                        FilterBadge(text: "Topic: \(topic.capitalized)", systemImage: "tag")
                    }
                    if let source = source {
                        FilterBadge(text: "Source: \(source)", systemImage: "building.2")
                    }
                    if !search.isEmpty {
                        FilterBadge(text: "Search: \(search)", systemImage: "magnifyingglass")
                    }
                }
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct FilterBadge: View {
    let text: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.caption2)
            Text(text)
                .font(.caption)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.blue.opacity(0.1))
        .foregroundColor(.blue)
        .cornerRadius(8)
    }
}

// MARK: - Filter Sheet

struct FilterSheet: View {
    @Environment(\.dismiss) var dismiss

    @Binding var selectedTopic: String?
    @Binding var selectedSource: String?

    let topics: [String]
    let onApply: () -> Void

    @State private var tempTopic: String?
    @State private var tempSource: String = ""

    var body: some View {
        NavigationView {
            Form {
                Section("Topic") {
                    Picker("Select Topic", selection: $tempTopic) {
                        Text("All Topics").tag(nil as String?)
                        ForEach(topics, id: \.self) { topic in
                            Text(topic).tag(topic as String?)
                        }
                    }
                    .pickerStyle(.inline)
                }

                Section("Source") {
                    TextField("Source name (optional)", text: $tempSource)
                        .textInputAutocapitalization(.words)
                }

                Section {
                    Button("Apply Filters") {
                        selectedTopic = tempTopic
                        selectedSource = tempSource.isEmpty ? nil : tempSource
                        onApply()
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.borderedProminent)

                    Button("Clear Filters") {
                        tempTopic = nil
                        tempSource = ""
                        selectedTopic = nil
                        selectedSource = nil
                        onApply()
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                tempTopic = selectedTopic
                tempSource = selectedSource ?? ""
            }
        }
    }
}

// MARK: - Previews

struct BrowseView_Previews: PreviewProvider {
    static var previews: some View {
        BrowseView()
    }
}
